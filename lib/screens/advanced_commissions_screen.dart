import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:myapp/screens/report_detail_screens.dart';
import 'package:myapp/theme/star_theme.dart';

class CommissionRateItem {
  final String service;
  final double rate;

  const CommissionRateItem({required this.service, required this.rate});

  factory CommissionRateItem.fromMap(Map<String, dynamic> map) {
    final s = (map['service'] ?? map['name'] ?? '').toString().trim();
    final rawRate = map['rate'];
    final r = rawRate is num
        ? rawRate.toDouble()
        : (double.tryParse('$rawRate') ?? 0.0);
    return CommissionRateItem(service: s, rate: r);
  }
}

class _DailyServiceRow {
  final String service;
  final double rate;
  double collection;
  double commission;

  _DailyServiceRow({
    required this.service,
    required this.rate,
  })  : collection = 0,
        commission = 0;
}

class _DailyGroup {
  final String dayKey;
  final DateTime date;
  final List<_DailyServiceRow> services;
  final double totalCollection;
  final double totalCommission;

  const _DailyGroup({
    required this.dayKey,
    required this.date,
    required this.services,
    required this.totalCollection,
    required this.totalCommission,
  });
}

class AdvancedCommissionsScreen extends StatefulWidget {
  final Map<String, dynamic> profile;
  final List<Map<String, dynamic>>? transactions;
  final int initialTab;

  const AdvancedCommissionsScreen({
    super.key,
    required this.profile,
    this.transactions,
    this.initialTab = 0,
  });

  @override
  State<AdvancedCommissionsScreen> createState() =>
      _AdvancedCommissionsScreenState();
}

class _AdvancedCommissionsScreenState extends State<AdvancedCommissionsScreen> {
  static List<CommissionRateItem>? _cachedRates;

  late int _activeTab;
  late final PageController _pageController;
  late DateTime _fromDate;
  late DateTime _toDate;
  List<CommissionRateItem> _rates = _cachedRates ?? const [];
  List<Map<String, dynamic>> _txs = const [];
  List<Map<String, dynamic>> _monthlyDocList = const [];
  bool _loadingRates = false;
  bool _loadingTxs = false;
  String? _expandedDayKey;
  String? _expandedMonthKey;

  @override
  void initState() {
    super.initState();
    _activeTab = widget.initialTab.clamp(0, 2);
    _pageController = PageController(initialPage: _activeTab);
    final now = DateTime.now();
    _toDate = DateTime(now.year, now.month, now.day);
    _fromDate = _toDate.subtract(const Duration(days: 30));
    _txs = widget.transactions ?? const [];
    _listenRates();
    _loadMonthlyDocIfNeeded();
    if (widget.transactions == null) {
      _loadTransactionsOnce();
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _listenRates() {
    if (_cachedRates == null) {
      _loadingRates = true;
    }
    FirebaseFirestore.instance
        .collection('settings')
        .doc('advanced_commissions')
        .snapshots()
        .listen((doc) {
      final raw = doc.data()?['rates'];
      final parsed = raw is List
          ? raw
              .whereType<Map>()
              .map((e) =>
                  CommissionRateItem.fromMap(Map<String, dynamic>.from(e)))
              .where((e) => e.service.isNotEmpty)
              .toList()
          : <CommissionRateItem>[];
      _cachedRates = parsed;
      if (mounted) {
        setState(() {
          _rates = parsed;
          _loadingRates = false;
        });
      }
    }, onError: (_) {
      if (mounted) setState(() => _loadingRates = false);
    });
  }

  Future<void> _loadMonthlyDocIfNeeded() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('commissions')
          .doc('monthly')
          .get();
      final raw = doc.data()?['list'];
      if (raw is List) {
        final parsed = raw
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        if (mounted) setState(() => _monthlyDocList = parsed);
      }
    } catch (_) {}
  }

  Future<void> _loadTransactionsOnce() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    if (mounted) setState(() => _loadingTxs = true);
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('transactions')
          .doc('history')
          .get();
      final rawList = doc.data()?['list'];
      if (rawList is List) {
        final parsed = rawList
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        if (mounted) setState(() => _txs = parsed);
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingTxs = false);
    }
  }

  CommissionRateItem? _matchRateForTx(Map<String, dynamic> tx) {
    final text =
        '${tx['t'] ?? ''} ${tx['transactionType'] ?? ''} ${tx['op'] ?? ''} ${tx['net'] ?? ''} ${tx['cat'] ?? ''} ${tx['note'] ?? ''} ${tx['networkName'] ?? ''}'
            .toLowerCase();

    // 1. مطابقة مباشرة لاسم الخدمة
    for (final item in _rates) {
      if (text.contains(item.service.toLowerCase())) {
        return item;
      }
    }

    // 2. كروت الشبكات (أي عملية شراء كرت واي فاي / شبكة)
    final hasCard = '${tx['cardNumber'] ?? ''}'.trim().isNotEmpty ||
        '${tx['networkName'] ?? ''}'.trim().isNotEmpty;
    if (hasCard ||
        text.contains('كرت') ||
        text.contains('كروت') ||
        text.contains('شبك') ||
        text.contains('وايرلس') ||
        text.contains('واي فاي') ||
        text.contains('wifi')) {
      for (final item in _rates) {
        final s = item.service.toLowerCase();
        if (s.contains('شبك') || s.contains('كرت') || s.contains('كروت')) {
          return item;
        }
      }
    }

    // 3. مطابقة بالكلمات المفتاحية (الأولوية لشبكة يمن موبايل قبل فحص كلمة فورجي داخل اسم الباقة)
    final netOp =
        '${tx['net'] ?? ''} ${tx['op'] ?? ''} ${tx['operatorName'] ?? ''}'
            .toLowerCase();
    String? keyword;
    if (netOp.contains('يمن فورجي') ||
        netOp.contains('يمن 4g') ||
        text.contains('يمن فورجي') ||
        text.contains('يمن 4g')) {
      keyword = 'فورجي';
    } else if (text.contains('موبايل') || text.contains('yemen')) {
      if (text.contains('فوري')) {
        keyword = 'فوري';
      } else if (text.contains('باقة') ||
          text.contains('باقات') ||
          '${tx['cat'] ?? ''}'.trim().isNotEmpty) {
        keyword = 'باقات يمن موبايل';
      } else {
        keyword = 'يمن موبايل';
      }
    } else if (text.contains('فورجي') || text.contains('4g')) {
      keyword = 'فورجي';
    } else if (text.contains('سبأ') || text.contains('سبا')) {
      keyword = 'سبأفون';
    } else if (text.contains('يو') || text.contains('you')) {
      keyword = 'يو';
    } else if (text.contains('واي') || text.contains('why')) {
      keyword = 'واي';
    } else if (text.contains('عدن') || text.contains('aden')) {
      keyword = 'عدن نت';
    } else if (text.contains('انترنت') || text.contains('adsl')) {
      keyword = 'الإنترنت';
    } else if (text.contains('ثابت') || text.contains('هاتف')) {
      keyword = 'الثابت';
    } else if (text.contains('ببجي') || text.contains('pubg')) {
      keyword = 'ببجي';
    } else if (text.contains('فري فاير') || text.contains('freefire')) {
      keyword = 'فري فاير';
    }

    if (keyword != null) {
      for (final item in _rates) {
        if (item.service.toLowerCase().contains(keyword.toLowerCase())) {
          return item;
        }
      }
      if (text.contains('موبايل') || text.contains('yemen')) {
        for (final item in _rates) {
          if (item.service.toLowerCase().contains('موبايل')) {
            return item;
          }
        }
      }
    }
    return null;
  }

  List<_DailyGroup> _computeDailyGroups() {
    final now = DateTime.now();
    final start = DateTime(_fromDate.year, _fromDate.month, _fromDate.day);
    final end =
        DateTime(_toDate.year, _toDate.month, _toDate.day, 23, 59, 59, 999);
    final activatedAt = parseTxDate(widget.profile['agentActivatedAt']);

    final Map<String, Map<String, _DailyServiceRow>> grouped = {};
    final Map<String, DateTime> dayDates = {};

    for (final tx in _txs) {
      if (!isTxCompleted(tx) || isTxCredit(tx)) continue;
      final txText =
          '${tx['t'] ?? ''} ${tx['transactionType'] ?? ''} ${tx['op'] ?? ''} ${tx['net'] ?? ''} ${tx['cat'] ?? ''} ${tx['note'] ?? ''} ${tx['service'] ?? ''}'
              .toLowerCase();
      if (txText.contains('بوابة الشمال') ||
          txText.contains('الشمال') ||
          txText.contains('yemen_north') ||
          txText.contains('yemen_mobile_north')) {
        continue;
      }
      final dt = parseTxDate(tx['d'] ?? tx['date'] ?? tx['createdAt']);
      if (dt == null || dt.isBefore(start) || dt.isAfter(end)) continue;
      if (activatedAt != null && dt.isBefore(activatedAt)) continue;

      // شرط الساعة 12:00 منتصف الليل (بداية اليوم التالي)
      final cutoff = DateTime(dt.year, dt.month, dt.day)
          .add(const Duration(days: 1));
      if (now.isBefore(cutoff)) continue;

      final matched = _matchRateForTx(tx);
      if (matched == null || matched.rate <= 0) continue;

      final amt = parseTxNum(tx['a'] ?? tx['amount']).abs();
      if (amt <= 0) continue;

      final dayKey = formatDateYmd(dt);
      dayDates.putIfAbsent(dayKey, () => DateTime(dt.year, dt.month, dt.day));
      final svcMap = grouped.putIfAbsent(dayKey, () => {});
      final row = svcMap.putIfAbsent(
        matched.service,
        () => _DailyServiceRow(service: matched.service, rate: matched.rate),
      );
      row.collection += amt;
      row.commission += amt * matched.rate;
    }

    final keys = grouped.keys.toList()..sort((a, b) => b.compareTo(a));
    return keys.map((k) {
      final services = grouped[k]!.values.toList();
      final totalCol =
          services.fold<double>(0, (s, r) => s + r.collection);
      final totalCom =
          services.fold<double>(0, (s, r) => s + r.commission);
      return _DailyGroup(
        dayKey: k,
        date: dayDates[k]!,
        services: services,
        totalCollection: totalCol,
        totalCommission: totalCom,
      );
    }).toList();
  }

  List<Map<String, dynamic>> _getApprovedMonthlyList() {
    final Map<String, Map<String, dynamic>> byMonth = {};

    // 1. من transactions/history (0 قراءات إضافية)
    for (final tx in _txs) {
      if ('${tx['cat'] ?? ''}'.contains('عمولة شهرية') ||
          (tx['month'] != null && '${tx['month']}'.trim().isNotEmpty)) {
        final m = '${tx['month'] ?? ''}'.trim();
        if (m.isNotEmpty) byMonth[m] = Map<String, dynamic>.from(tx);
      }
    }

    // 2. من users/{uid}/commissions/monthly
    for (final item in _monthlyDocList) {
      final m = '${item['month'] ?? ''}'.trim();
      if (m.isNotEmpty) byMonth[m] = Map<String, dynamic>.from(item);
    }

    // 3. احتياطي من حقل approvedMonthlyCommissions إن وجد
    final rawOld = widget.profile['approvedMonthlyCommissions'];
    if (rawOld is List) {
      for (final item in rawOld.whereType<Map>()) {
        final m = '${item['month'] ?? ''}'.trim();
        if (m.isNotEmpty && !byMonth.containsKey(m)) {
          byMonth[m] = Map<String, dynamic>.from(item);
        }
      }
    }

    final list = byMonth.values.toList();
    list.sort((a, b) => '${b['month'] ?? ''}'.compareTo('${a['month'] ?? ''}'));
    return list;
  }

  String _formatRate(double r) {
    final s = r.toStringAsFixed(4);
    return s.replaceFirst(RegExp(r'\.?0+$'), '');
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: const Color(0xFFF8FAFC),
          body: Column(
            children: [
              // الترويسة العلوية
              Container(
                width: double.infinity,
                padding: EdgeInsets.only(
                  top: MediaQuery.of(context).padding.top + 8,
                  bottom: 10,
                  left: 8,
                  right: 8,
                ),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [StarTheme.primaryBerry, StarTheme.primaryDark],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back_rounded,
                          color: Colors.white),
                    ),
                    Expanded(
                      child: Text(
                        'نظام العمولات المتقدم',
                        textAlign: TextAlign.center,
                        style: StarTheme.font(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),

              // شريط التبويبات الثلاثة (النسب | اليومية | الشهرية)
              Container(
                color: Colors.white,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        _buildTopTab(0, 'النسب', Icons.bar_chart_rounded),
                        _buildTopTab(1, 'اليومية', Icons.event_note_rounded),
                        _buildTopTab(2, 'الشهرية', Icons.grid_view_rounded),
                      ],
                    ),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        const double barWidth = 34.0;
                        final double tabWidth = constraints.maxWidth / 3;
                        return SizedBox(
                          height: 4,
                          width: constraints.maxWidth,
                          child: AnimatedBuilder(
                            animation: _pageController,
                            builder: (context, _) {
                              final double page = (_pageController.hasClients &&
                                      _pageController.position.haveDimensions)
                                  ? (_pageController.page ??
                                      _activeTab.toDouble())
                                  : _activeTab.toDouble();
                              final int floorIdx = page.floor().clamp(0, 2);
                              final int ceilIdx = page.ceil().clamp(0, 2);
                              final double t = (page - floorIdx).clamp(0.0, 1.0);
                              final double lead =
                                  Curves.easeOutCubic.transform(t);
                              final double trail =
                                  Curves.easeInCubic.transform(t);
                              final double span =
                                  (ceilIdx - floorIdx) * tabWidth;
                              final double trailCenter = floorIdx * tabWidth +
                                  tabWidth / 2 +
                                  trail * span;
                              final double leadCenter = floorIdx * tabWidth +
                                  tabWidth / 2 +
                                  lead * span;
                              final double start = trailCenter - barWidth / 2;
                              final double width =
                                  (leadCenter + barWidth / 2 - start)
                                      .clamp(barWidth, constraints.maxWidth);

                              return Stack(
                                children: [
                                  Positioned.directional(
                                    textDirection: TextDirection.rtl,
                                    start: start,
                                    bottom: 0,
                                    width: width,
                                    height: 3.5,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: StarTheme.primaryBerry,
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: Color(0xFFE2E8F0)),

              Expanded(
                child: PageView(
                  controller: _pageController,
                  onPageChanged: (idx) => setState(() => _activeTab = idx),
                  children: [
                    _buildRatesTab(),
                    _buildDailyTab(),
                    _buildMonthlyTab(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopTab(int index, String label, IconData icon) {
    final isSelected = _activeTab == index;
    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() => _activeTab = index);
          _pageController.animateToPage(
            index,
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
          );
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 20,
                color: isSelected
                    ? StarTheme.primaryBerry
                    : const Color(0xFF475569),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                style: StarTheme.font(
                  fontSize: 12.5,
                  fontWeight: isSelected ? FontWeight.w900 : FontWeight.w700,
                  color: isSelected
                      ? StarTheme.primaryBerry
                      : const Color(0xFF334155),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 1. تبويب النسب
  Widget _buildRatesTab() {
    if (_loadingRates && _rates.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: StarTheme.primaryBerry),
      );
    }

    return Padding(
      key: const ValueKey('tab_rates'),
      padding: const EdgeInsets.all(10),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFCBD5E1)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            Container(
              color: const Color(0xFFE8EEF5),
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Text(
                      'الخدمة',
                      textAlign: TextAlign.right,
                      style: StarTheme.font(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w900,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 1,
                    child: Text(
                      'النسبة',
                      textAlign: TextAlign.center,
                      style: StarTheme.font(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w900,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0xFFCBD5E1)),
            Expanded(
              child: ListView.separated(
                padding: EdgeInsets.zero,
                physics: const BouncingScrollPhysics(),
                itemCount: _rates.length,
                separatorBuilder: (_, __) =>
                    const Divider(height: 1, color: Color(0xFFE2E8F0)),
                itemBuilder: (context, idx) {
                  final item = _rates[idx];
                  return IntrinsicHeight(
                    child: Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: Container(
                            color: const Color(0xFFF1F5F9),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 11),
                            child: Text(
                              item.service,
                              textAlign: TextAlign.right,
                              style: StarTheme.font(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Colors.black87,
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 1,
                          child: Container(
                            color: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 11),
                            child: Text(
                              _formatRate(item.rate),
                              textAlign: TextAlign.center,
                              style: StarTheme.font(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: Colors.black87,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 2. تبويب اليومية
  Widget _buildDailyTab() {
    final groups = _computeDailyGroups();
    final totalCol =
        groups.fold<double>(0, (s, g) => s + g.totalCollection);
    final totalCom =
        groups.fold<double>(0, (s, g) => s + g.totalCommission);

    return Column(
      key: const ValueKey('tab_daily'),
      children: [
        // شريط تحديد الفترة
        Container(
          margin: const EdgeInsets.fromLTRB(12, 10, 12, 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: StarTheme.primaryBerry.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              InkWell(
                onTap: () async {
                  final picked = await showArabicWheelDatePicker(
                    context,
                    initialDate: _fromDate,
                  );
                  if (picked != null) setState(() => _fromDate = picked);
                },
                child: Row(
                  children: [
                    const Icon(Icons.calendar_month_outlined,
                        size: 18, color: StarTheme.primaryBerry),
                    const SizedBox(width: 4),
                    Text(
                      'من: ${formatDateYmd(_fromDate)}',
                      style: StarTheme.font(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              InkWell(
                onTap: () async {
                  final picked = await showArabicWheelDatePicker(
                    context,
                    initialDate: _toDate,
                  );
                  if (picked != null) setState(() => _toDate = picked);
                },
                child: Row(
                  children: [
                    const Icon(Icons.calendar_month_outlined,
                        size: 18, color: StarTheme.primaryBerry),
                    const SizedBox(width: 4),
                    Text(
                      'إلى: ${formatDateYmd(_toDate)}',
                      style: StarTheme.font(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        if (_loadingTxs)
          const Expanded(
            child: Center(
              child: CircularProgressIndicator(color: StarTheme.primaryBerry),
            ),
          )
        else if (groups.isEmpty)
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'لا توجد عمولات يومية محتسبة في هذه الفترة.\nتُحتسب عمولات كل يوم بعد الساعة 12:00 منتصف الليل.',
                  textAlign: TextAlign.center,
                  style: StarTheme.font(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: StarTheme.textMuted,
                    height: 1.6,
                  ),
                ),
              ),
            ),
          )
        else
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(10, 4, 10, 12),
              child: Column(
                children: [
                  // الرسم البياني اليومي بالأعمدة
                  Container(
                    height: 135,
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(6, 8, 6, 4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: CustomPaint(
                      painter: _DailyCommissionsBarPainter(
                        groups: groups.take(8).toList().reversed.toList(),
                        barColor: StarTheme.primaryBerry,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // جدول الأيام
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        _buildSummaryHeader(['اليوم', 'التحصيل', 'العمولة', 'تفاصيل']),
                        for (final g in groups) ...[
                          const Divider(height: 1, color: Color(0xFFE2E8F0)),
                          _buildSummaryRow(
                            col1: g.dayKey,
                            col2: formatMoneyClean(g.totalCollection),
                            col3: formatMoneyClean(g.totalCommission),
                            isExpanded: _expandedDayKey == g.dayKey,
                            onToggle: () => setState(() {
                              _expandedDayKey =
                                  _expandedDayKey == g.dayKey ? null : g.dayKey;
                            }),
                          ),
                          if (_expandedDayKey == g.dayKey)
                            _buildServiceBreakdownSubtable(
                              g.services
                                  .map((s) => {
                                        'service': s.service,
                                        'rate': s.rate,
                                        'collection': s.collection,
                                        'commission': s.commission,
                                      })
                                  .toList(),
                            ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

        _buildBottomTotalsBar(totalCol, totalCom),
      ],
    );
  }

  /// 3. تبويب الشهرية
  Widget _buildMonthlyTab() {
    final months = _getApprovedMonthlyList();
    final totalCol = months.fold<double>(
        0, (s, m) => s + parseTxNum(m['totalCollection'] ?? 0));
    final totalCom = months.fold<double>(
        0, (s, m) => s + parseTxNum(m['totalCommission'] ?? 0));

    return Column(
      key: const ValueKey('tab_monthly'),
      children: [
        if (months.isEmpty)
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'لا توجد عمولات شهرية معتمدة حتى الآن.\nتُضاف العمولات الفعلية هنا بعد اعتمادها نهاية الشهر.',
                  textAlign: TextAlign.center,
                  style: StarTheme.font(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: StarTheme.textMuted,
                    height: 1.6,
                  ),
                ),
              ),
            ),
          )
        else
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.all(10),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    _buildSummaryHeader(['الشهر', 'التحصيل', 'العمولة', 'تفاصيل']),
                    for (final m in months) ...[
                      const Divider(height: 1, color: Color(0xFFE2E8F0)),
                      _buildSummaryRow(
                        col1: '${m['month'] ?? ''}',
                        col2: formatMoneyClean(
                            parseTxNum(m['totalCollection'] ?? 0)),
                        col3: formatMoneyClean(
                            parseTxNum(m['totalCommission'] ?? 0)),
                        isExpanded: _expandedMonthKey == '${m['month']}',
                        onToggle: () => setState(() {
                          final key = '${m['month']}';
                          _expandedMonthKey =
                              _expandedMonthKey == key ? null : key;
                        }),
                      ),
                      if (_expandedMonthKey == '${m['month']}' &&
                          m['services'] is List)
                        _buildServiceBreakdownSubtable(
                          (m['services'] as List)
                              .whereType<Map>()
                              .map((e) => Map<String, dynamic>.from(e))
                              .toList(),
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ),

        _buildBottomTotalsBar(totalCol, totalCom),
      ],
    );
  }

  Widget _buildSummaryHeader(List<String> titles) {
    return Container(
      color: const Color(0xFFE8EEF5),
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      child: Row(
        children: [
          for (int i = 0; i < titles.length; i++)
            Expanded(
              flex: i == 0 ? 3 : 2,
              child: Text(
                titles[i],
                textAlign: TextAlign.center,
                style: StarTheme.font(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w900,
                  color: Colors.black87,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow({
    required String col1,
    required String col2,
    required String col3,
    required bool isExpanded,
    required VoidCallback onToggle,
  }) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              col1,
              textAlign: TextAlign.center,
              style: StarTheme.font(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Colors.black87,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              col2,
              textAlign: TextAlign.center,
              style: StarTheme.font(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Colors.black87,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              col3,
              textAlign: TextAlign.center,
              style: StarTheme.font(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: Colors.black87,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: InkWell(
              onTap: onToggle,
              child: Text(
                isExpanded ? 'إخفاء' : 'تفاصيل',
                textAlign: TextAlign.center,
                style: StarTheme.font(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF0284C7),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceBreakdownSubtable(List<Map<String, dynamic>> services) {
    if (services.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.fromLTRB(4, 2, 4, 6),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFF0284C7), width: 1.2),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        children: [
          Container(
            color: const Color(0xFFFEF9C3),
            padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
            child: Row(
              children: [
                _subHeaderCell('الخدمة', flex: 3),
                _subHeaderCell('النسبة', flex: 2),
                _subHeaderCell('التحصيل', flex: 2),
                _subHeaderCell('العمولة', flex: 2),
              ],
            ),
          ),
          for (final s in services) ...[
            const Divider(height: 1, color: Color(0xFFCBD5E1)),
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
              child: Row(
                children: [
                  _subBodyCell('${s['service'] ?? ''}', flex: 3),
                  _subBodyCell(
                    _formatRate(parseTxNum(s['rate'] ?? 0)),
                    flex: 2,
                  ),
                  _subBodyCell(
                    formatMoneyClean(parseTxNum(s['collection'] ?? 0)),
                    flex: 2,
                  ),
                  _subBodyCell(
                    formatMoneyClean(parseTxNum(s['commission'] ?? 0)),
                    flex: 2,
                    isBold: true,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _subHeaderCell(String text, {required int flex}) {
    return Expanded(
      flex: flex,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: StarTheme.font(
          fontSize: 11.5,
          fontWeight: FontWeight.w900,
          color: Colors.black87,
        ),
      ),
    );
  }

  Widget _subBodyCell(String text, {required int flex, bool isBold = false}) {
    return Expanded(
      flex: flex,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: StarTheme.font(
          fontSize: 11.5,
          fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
          color: Colors.black87,
        ),
      ),
    );
  }

  Widget _buildBottomTotalsBar(double totalCol, double totalCom) {
    return Container(
      width: double.infinity,
      margin: EdgeInsets.fromLTRB(
        10,
        4,
        10,
        MediaQuery.of(context).padding.bottom + 8,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFDE047),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Text(
            'اجمالي التحصيل: ${formatMoneyClean(totalCol)}',
            style: StarTheme.font(
              fontSize: 12.5,
              fontWeight: FontWeight.w900,
              color: Colors.black87,
            ),
          ),
          Text(
            'اجمالي العمولة: ${formatMoneyClean(totalCom)}',
            style: StarTheme.font(
              fontSize: 12.5,
              fontWeight: FontWeight.w900,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyCommissionsBarPainter extends CustomPainter {
  final List<_DailyGroup> groups;
  final Color barColor;

  const _DailyCommissionsBarPainter({
    required this.groups,
    required this.barColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (groups.isEmpty) return;

    const double leftPad = 28;
    const double rightPad = 8;
    const double topPad = 8;
    const double bottomPad = 20;

    final chartWidth = size.width - leftPad - rightPad;
    final chartHeight = size.height - topPad - bottomPad;
    if (chartWidth <= 0 || chartHeight <= 0) return;

    final maxVal = groups.fold<double>(
        0, (m, g) => g.totalCommission > m ? g.totalCommission : m);
    final effectiveMax = maxVal <= 0 ? 100.0 : maxVal * 1.15;

    final axisPaint = Paint()
      ..color = const Color(0xFF94A3B8)
      ..strokeWidth = 0.8;

    canvas.drawLine(
      Offset(leftPad, topPad),
      Offset(leftPad, topPad + chartHeight),
      axisPaint,
    );
    canvas.drawLine(
      Offset(leftPad, topPad + chartHeight),
      Offset(size.width - rightPad, topPad + chartHeight),
      axisPaint,
    );

    for (int i = 0; i <= 2; i++) {
      final ratio = i / 2;
      final y = topPad + chartHeight * (1 - ratio);
      final val = (effectiveMax * ratio).toStringAsFixed(0);
      final tp = TextPainter(
        text: TextSpan(
          text: val,
          style: const TextStyle(fontSize: 8, color: Colors.black54),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(leftPad - tp.width - 4, y - tp.height / 2));
    }

    final slotW = chartWidth / groups.length;
    final barW = math.min(26.0, slotW * 0.52);

    for (int i = 0; i < groups.length; i++) {
      final g = groups[i];
      final xCenter = leftPad + slotW * (i + 0.5);
      final h = (g.totalCommission / effectiveMax) * chartHeight;
      if (h > 0) {
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(
              xCenter - barW / 2,
              topPad + chartHeight - h,
              barW,
              h,
            ),
            topLeft: const Radius.circular(3),
            topRight: const Radius.circular(3),
          ),
          Paint()..color = barColor,
        );
      }

      if (i == 0 || i == groups.length - 1 || i % 2 == 0) {
        final tp = TextPainter(
          text: TextSpan(
            text: g.dayKey,
            style: const TextStyle(fontSize: 7.5, color: Colors.black54),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(
          canvas,
          Offset(xCenter - tp.width / 2, topPad + chartHeight + 4),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DailyCommissionsBarPainter oldDelegate) =>
      true;
}

import 'package:flutter/material.dart';
import 'package:myapp/services/auth_service.dart';
import 'package:myapp/services/cabinet_local_storage_service.dart';
import 'package:myapp/theme/star_theme.dart';
import 'package:myapp/utils/arabic_amount_words.dart';

/// نافذة مراجعة وتأكيد الطلب الموحدة لجميع خدمات التطبيق.
/// يمكن تخصيص المصطلحات (مثل: رقم الهاتف / رقم اللاعب / رقم الحساب) والألوان لكل خدمة.
class OrderReviewDialog extends StatefulWidget {
  final String serviceName;
  final String categoryName;
  final String targetValue;
  final String amount;
  final String rateDisplay;
  final double totalCost;
  final double? solfaAmount;
  final Color accentColor;

  // مصطلحات قابلة للتخصيص حسب الخدمة
  final String title;
  final String serviceHeader;
  final String categoryHeader;
  final String targetHeader;
  final String amountHeader;
  final String rateHeader;
  final String costHeader;

  final VoidCallback onConfirm;
  final VoidCallback? onSms;
  final bool showSmsButton;
  final bool smsEnabled;
  final bool compactMode;
  final bool showLastTransaction;
  final bool showPriceAlert;
  final VoidCallback onClose;

  const OrderReviewDialog({
    super.key,
    required this.serviceName,
    required this.categoryName,
    required this.targetValue,
    required this.amount,
    required this.rateDisplay,
    required this.totalCost,
    this.solfaAmount,
    this.accentColor = const Color(0xFFA91919),
    this.title = 'تأكيد الطلب',
    this.serviceHeader = 'الخدمة',
    this.categoryHeader = 'الصنف',
    this.targetHeader = 'رقم الهاتف',
    this.amountHeader = 'المبلغ',
    this.rateHeader = 'النسبة',
    this.costHeader = 'التكلفة',
    required this.onConfirm,
    this.onSms,
    this.showSmsButton = true,
    this.smsEnabled = true,
    this.compactMode = false,
    this.showLastTransaction = false,
    this.showPriceAlert = false,
    required this.onClose,
  });

  /// دالة موحدة لعرض النافذة بأنميشن انبثاق مرن وناعم من أي شاشة في التطبيق.
  static Future<void> show(
    BuildContext context, {
    required String serviceName,
    required String categoryName,
    required String targetValue,
    required String amount,
    required String rateDisplay,
    required double totalCost,
    double? solfaAmount,
    Color accentColor = const Color(0xFFA91919),
    String title = 'تأكيد الطلب',
    String serviceHeader = 'الخدمة',
    String categoryHeader = 'الصنف',
    String targetHeader = 'رقم الهاتف',
    String amountHeader = 'المبلغ',
    String rateHeader = 'النسبة',
    String costHeader = 'التكلفة',
    required VoidCallback onConfirm,
    VoidCallback? onSms,
    bool showSmsButton = true,
    bool smsEnabled = true,
    bool compactMode = false,
    bool showLastTransaction = false,
    bool showPriceAlert = false,
    VoidCallback? onClose,
  }) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'إغلاق',
      barrierColor: const Color(0x66000000),
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return OrderReviewDialog(
          serviceName: serviceName,
          categoryName: categoryName,
          targetValue: targetValue,
          amount: amount,
          rateDisplay: rateDisplay,
          totalCost: totalCost,
          solfaAmount: solfaAmount,
          accentColor: accentColor,
          title: title,
          serviceHeader: serviceHeader,
          categoryHeader: categoryHeader,
          targetHeader: targetHeader,
          amountHeader: amountHeader,
          rateHeader: rateHeader,
          costHeader: costHeader,
          showSmsButton: showSmsButton,
          smsEnabled: smsEnabled,
          compactMode: compactMode,
          showLastTransaction: showLastTransaction,
          showPriceAlert: showPriceAlert,
          onClose: () {
            Navigator.of(dialogContext).pop();
            onClose?.call();
          },
          onSms: !smsEnabled
              ? null
              : (onSms ??
                  () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'ميزة السداد عبر الرسائل ستتوفر قريباً.',
                          style: StarTheme.font(),
                          textAlign: TextAlign.center,
                        ),
                        backgroundColor: const Color(0xFF0284C7),
                      ),
                    );
                  }),
          onConfirm: () {
            Navigator.of(dialogContext).pop();
            onConfirm();
          },
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutBack,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.84, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  @override
  State<OrderReviewDialog> createState() => _OrderReviewDialogState();
}

class _OrderReviewDialogState extends State<OrderReviewDialog> {
  String _receivedAmountStr = '';
  Map<String, dynamic>? _lastTx;
  double? _priceAlertLimit;
  bool _showLastTxAlert = true;
  bool _loadedLastTx = false;

  @override
  void initState() {
    super.initState();
    if (!widget.compactMode &&
        (widget.showLastTransaction || widget.showPriceAlert)) {
      _loadCabinetAlerts();
    }
  }

  Future<void> _loadCabinetAlerts() async {
    try {
      final settings = await CabinetLocalStorageService.getSettings();
      Map<String, dynamic>? tx;
      if (widget.showLastTransaction && settings.lastTransaction) {
        tx = await AuthService.instance
            .getLastTransactionForTarget(widget.targetValue);
      }
      if (mounted) {
        setState(() {
          _lastTx = tx;
          if (widget.showPriceAlert &&
              settings.priceAlert &&
              settings.priceAlertLimit > 0) {
            _priceAlertLimit = settings.priceAlertLimit;
          }
          _loadedLastTx = true;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadedLastTx = true);
    }
  }

  void _showHideAlertDialog() {
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 20,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(
                    Icons.notifications_off_rounded,
                    color: Color(0xFFEF4444),
                    size: 32,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'هل تريد إخفاء هذا التنبيه؟',
                  textAlign: TextAlign.center,
                  style: StarTheme.font(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF3B82F6),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.visibility_off_outlined, size: 20),
                    label: Text(
                      'إخفاء هذه المرة فقط',
                      style: StarTheme.font(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    onPressed: () {
                      Navigator.pop(ctx);
                      setState(() => _showLastTxAlert = false);
                    },
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF334155),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.block_rounded, size: 20),
                    label: Text(
                      'إخفاء دائماً',
                      style: StarTheme.font(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    onPressed: () async {
                      Navigator.pop(ctx);
                      setState(() => _showLastTxAlert = false);
                      final s = await CabinetLocalStorageService.getSettings();
                      await CabinetLocalStorageService.saveSettings(
                        s.copyWith(lastTransaction: false),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'يمكنك تغيير هذا الخيار لاحقاً من إعدادات الكبينة.',
                  textAlign: TextAlign.center,
                  style: StarTheme.font(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF94A3B8),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatLastTxTime(DateTime date) {
    final now = DateTime.now();
    final isToday =
        now.year == date.year && now.month == date.month && now.day == date.day;
    final isYesterday = now.subtract(const Duration(days: 1)).day == date.day &&
        now.subtract(const Duration(days: 1)).month == date.month &&
        now.subtract(const Duration(days: 1)).year == date.year;

    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour < 12 ? 'ص' : 'م';

    if (isToday) {
      return 'اليوم الساعة $hour:$minute $period';
    } else if (isYesterday) {
      return 'أمس الساعة $hour:$minute $period';
    } else {
      return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')} $hour:$minute $period';
    }
  }

  Widget _buildLastTransactionCard() {
    if (!_loadedLastTx || !_showLastTxAlert || _lastTx == null) {
      return const SizedBox.shrink();
    }

    final amtVal =
        (double.tryParse('${_lastTx!['a'] ?? _lastTx!['amount'] ?? 0}') ?? 0)
            .abs();
    final amtFormatted = amtVal == amtVal.roundToDouble()
        ? amtVal.toStringAsFixed(0)
        : amtVal.toStringAsFixed(2);
    final targetPhone = widget.targetValue.trim();

    final rawDate = _lastTx!['d'] ?? _lastTx!['date'] ?? _lastTx!['createdAt'];
    DateTime txDate = DateTime.now();
    if (rawDate != null) {
      if (rawDate is DateTime) {
        txDate = rawDate;
      } else {
        txDate = DateTime.tryParse(rawDate.toString()) ?? DateTime.now();
      }
    }
    final timeStr = _formatLastTxTime(txDate);
    final readinessStr =
        (_lastTx!['readiness'] ?? _lastTx!['r'] ?? 'جاهز').toString();
    final isReady = readinessStr == 'جاهز';

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFCBD5E1), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            textDirection: TextDirection.rtl,
            children: [
              const Icon(
                Icons.notifications_active,
                color: Color(0xFFDC2626),
                size: 20,
              ),
              const SizedBox(width: 6),
              Text(
                'اخر عملية لهذا الرقم',
                style: StarTheme.font(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w900,
                  color: const Color(0xFF0F172A),
                ),
              ),
              const Spacer(),
              Text(
                timeStr,
                style: StarTheme.font(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF64748B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            textDirection: TextDirection.rtl,
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    'مبلغ $amtFormatted',
                    style: StarTheme.font(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFF334155),
                    ),
                  ),
                ),
              ),
              InkWell(
                onTap: _showHideAlertDialog,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
                  child: Text(
                    'إخفاء التنبيه',
                    style: StarTheme.font(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF64748B),
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            textDirection: TextDirection.rtl,
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: isReady
                      ? const Color(0xFFE8F5E9)
                      : const Color(0xFFFFF3E0),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isReady
                          ? Icons.check_circle_outline
                          : Icons.pending_outlined,
                      size: 11,
                      color: isReady
                          ? const Color(0xFF2E7D32)
                          : const Color(0xFFE65100),
                    ),
                    const SizedBox(width: 3),
                    Text(
                      readinessStr,
                      style: StarTheme.font(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: isReady
                            ? const Color(0xFF2E7D32)
                            : const Color(0xFFE65100),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                constraints: const BoxConstraints(maxWidth: 104),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F7FA),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  targetPhone,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textDirection: TextDirection.ltr,
                  style: StarTheme.font(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF00695C),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }


  void _onKeyTap(String key) {
    setState(() {
      if (key == 'x') {
        if (_receivedAmountStr.isNotEmpty) {
          _receivedAmountStr =
              _receivedAmountStr.substring(0, _receivedAmountStr.length - 1);
        }
      } else {
        if (_receivedAmountStr.length >= 7) return;
        if (_receivedAmountStr == '0') {
          _receivedAmountStr = key;
        } else {
          _receivedAmountStr += key;
        }
      }
    });
  }

  void _onClearAll() {
    setState(() => _receivedAmountStr = '');
  }

  @override
  Widget build(BuildContext context) {
    const titleOrange = Color(0xFFF59E0B);
    const sectionBlue = Color(0xFF0284C7);
    final totalCostFormatted =
        widget.totalCost == widget.totalCost.roundToDouble()
            ? widget.totalCost.toStringAsFixed(0)
            : widget.totalCost.toStringAsFixed(2);
    final solfaVal = widget.solfaAmount ?? 0.0;
    final priceAlertExceeded = widget.showPriceAlert &&
        _priceAlertLimit != null &&
        widget.totalCost > _priceAlertLimit!;
    final priceAlertLimitFormatted = _priceAlertLimit == null
        ? ''
        : _priceAlertLimit == _priceAlertLimit!.roundToDouble()
            ? _priceAlertLimit!.toStringAsFixed(0)
            : _priceAlertLimit!.toStringAsFixed(2);

    final receivedVal = double.tryParse(_receivedAmountStr) ?? 0.0;
    final profitVal = receivedVal - widget.totalCost;
    final profitFormatted = profitVal == profitVal.roundToDouble()
        ? profitVal.toStringAsFixed(0)
        : profitVal.toStringAsFixed(2);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 20,
                offset: Offset(0, 8),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  alignment: Alignment.topCenter,
                  children: [
                    if (!widget.compactMode)
                      Align(
                        alignment: Alignment.topLeft,
                        child: InkWell(
                          onTap: widget.onClose,
                          borderRadius: BorderRadius.circular(18),
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEE2E2),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: const Color(0xFFFCA5A5),
                                width: 1,
                              ),
                            ),
                            child: const Icon(
                              Icons.close,
                              color: Color(0xFFEF4444),
                              size: 18,
                            ),
                          ),
                        ),
                      ),
                    Column(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: titleOrange, width: 3),
                          ),
                          child: const Center(
                            child: Text(
                              'i',
                              style: TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w800,
                                color: titleOrange,
                                height: 1.0,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          widget.title,
                          style: StarTheme.font(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: titleOrange,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Divider(
                    height: 1, color: Color(0xFFFDE68A), thickness: 1),
                const SizedBox(height: 10),

                // تفاصيل الطلب
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    'تفاصيل الطلب',
                    style: StarTheme.font(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: sectionBlue,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                _buildInfoTable(
                  headers: [
                    widget.serviceHeader,
                    widget.categoryHeader,
                    widget.targetHeader,
                  ],
                  values: [
                    widget.serviceName,
                    widget.categoryName,
                    widget.targetValue,
                  ],
                  headerColor: widget.accentColor,
                ),
                const SizedBox(height: 12),

                // تفاصيل التكلفة
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    'تفاصيل التكلفة',
                    style: StarTheme.font(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: sectionBlue,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                _buildInfoTable(
                  headers: [
                    widget.amountHeader,
                    widget.rateHeader,
                    widget.costHeader,
                  ],
                  values: [
                    widget.amount,
                    widget.compactMode
                        ? '${widget.rateDisplay.replaceAll('%', '').trim()}%'
                        : '% ${widget.rateDisplay.replaceAll('%', '').trim()}',
                    totalCostFormatted,
                  ],
                  valueDirections: const [
                    TextDirection.ltr,
                    TextDirection.ltr,
                    TextDirection.ltr,
                  ],
                  headerColor: widget.accentColor,
                ),
                if (priceAlertExceeded) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF1F2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          color: Color(0xFFDC2626),
                          size: 18,
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            'تنبيه! المبلغ أكبر من $priceAlertLimitFormatted ر.ي',
                            textAlign: TextAlign.right,
                            style: StarTheme.font(
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              color: const Color(0xFFDC2626),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (solfaVal > 0) ...[
                  const SizedBox(height: 6),
                  Text(
                    'يشمل سداد سلفة بمبلغ ${solfaVal.toStringAsFixed(0)} ريال',
                    style: StarTheme.font(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFFD97706),
                    ),
                  ),
                ],
                const SizedBox(height: 10),

                if (!widget.compactMode) ...[
                  Text(
                    'اجمالي التكلفة : ${arabicYemeniRiyalAmountWords(widget.totalCost)}',
                    textAlign: TextAlign.center,
                    style: StarTheme.font(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (widget.showLastTransaction) _buildLastTransactionCard(),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 9),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE5E7EB),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'المبلغ المستلم',
                                style: StarTheme.font(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.black87,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 9),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                      color: const Color(0xFFCBD5E1),
                                      width: 0.8),
                                ),
                                child: Text(
                                  _receivedAmountStr.isEmpty
                                      ? '0'
                                      : '$_receivedAmountStr  صافي الأرباح / $profitFormatted',
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: StarTheme.font(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: _receivedAmountStr.isEmpty
                                        ? const Color(0xFF94A3B8)
                                        : (profitVal > 0
                                            ? const Color(0xFF16A34A)
                                            : (profitVal == 0
                                                ? Colors.black87
                                                : const Color(0xFFDC2626))),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: ['1', '2', '3', '4', '5', '6']
                              .map((k) => _buildKeypadButton(k))
                              .toList(),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: ['7', '8', '9', '0', 'x']
                              .map((k) => _buildKeypadButton(k))
                              .toList(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // أزرار الإجراء: موافق | عبر الرسائل | إغلاق
                Row(
                  children: [
                    Expanded(
                      child: _buildActionButton(
                        label: 'موافق',
                        icon: Icons.check_circle_outline,
                        color: const Color(0xFF5CB85C),
                        onTap: widget.onConfirm,
                      ),
                    ),
                    if (widget.showSmsButton) ...[
                      const SizedBox(width: 6),
                      Expanded(
                        child: _buildActionButton(
                          label: 'عبر الرسائل',
                          icon: Icons.mail_outline,
                          color: widget.smsEnabled
                              ? const Color(0xFF2589BD)
                              : const Color(0xFF94A3B8),
                          onTap: widget.smsEnabled
                              ? (widget.onSms ?? () {})
                              : () {},
                        ),
                      ),
                    ],
                    const SizedBox(width: 6),
                    Expanded(
                      child: _buildActionButton(
                        label: 'إغلاق',
                        icon: Icons.close,
                        color: const Color(0xFFDC2626),
                        onTap: widget.onClose,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKeypadButton(String key) {
    final isDelete = key == 'x';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(),
        elevation: 2,
        shadowColor: Colors.black26,
        child: InkWell(
          onTap: () => _onKeyTap(key),
          onLongPress: isDelete ? _onClearAll : null,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 39,
            height: 39,
            child: Center(
              child: Text(
                key,
                style: StarTheme.font(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: isDelete ? const Color(0xFFDC2626) : Colors.black87,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoTable({
    required List<String> headers,
    required List<String> values,
    required Color headerColor,
    List<TextDirection>? valueDirections,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(11),
        child: Column(
          children: [
            Container(
              color: const Color(0xFFF1F5F9),
              child: IntrinsicHeight(
                child: Row(
                  children: List.generate(headers.length, (i) {
                    return Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 8),
                        decoration: BoxDecoration(
                          border: i < headers.length - 1
                              ? const Border(
                                  left: BorderSide(
                                      color: Color(0xFFE2E8F0), width: 1),
                                )
                              : null,
                        ),
                        child: Text(
                          headers[i],
                          textAlign: TextAlign.center,
                          style: StarTheme.font(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: headerColor,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
            const Divider(height: 1, color: Color(0xFFE2E8F0)),
            IntrinsicHeight(
              child: Row(
                children: List.generate(values.length, (i) {
                  return Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 10),
                      decoration: BoxDecoration(
                        border: i < values.length - 1
                            ? const Border(
                                left: BorderSide(
                                    color: Color(0xFFE2E8F0), width: 1),
                              )
                            : null,
                      ),
                      child: Text(
                        values[i],
                        textDirection: valueDirections != null &&
                                i < valueDirections.length
                            ? valueDirections[i]
                            : null,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: StarTheme.font(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Row(
            textDirection: TextDirection.rtl,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  label,
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: StarTheme.font(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Icon(icon, color: Colors.white, size: 17),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:myapp/data/yemen_mobile_packages.dart';
import 'package:myapp/services/telecom_api_service.dart';
import 'package:myapp/theme/star_theme.dart';
import 'package:myapp/utils/app_error_dialog.dart';
import 'package:myapp/utils/distinctive_waiting_indicator.dart';

class YemenMobileTabView extends StatefulWidget {
  final String tabName;
  final String phoneNumber;
  final Color primaryColor;
  final TextEditingController amountController;
  final FocusNode amountFocusNode;
  final TextEditingController taxAmountController;
  final String? queryYmBalance;
  final String? queryYmMobileType;
  final String? queryYmSolfa;
  final bool hasQueriedYm;
  final bool isQueryingYm;
  final bool isLoadingOffers;
  final List<dynamic> liveOffers;
  final int animKey;
  final Widget? fouriWidget;
  final VoidCallback onQueryPressed;
  final void Function({
    required String serviceName,
    required String categoryName,
    required String phone,
    required double amount,
    String? serviceOverride,
    String? offerid,
    String? packageid,
    String? israsid,
    bool isPackage,
  }) onConfirmSheet;
  final void Function(String message) onShowError;
  final VoidCallback onUnfocus;

  const YemenMobileTabView({
    super.key,
    required this.tabName,
    required this.phoneNumber,
    required this.primaryColor,
    required this.amountController,
    required this.amountFocusNode,
    required this.taxAmountController,
    this.queryYmBalance,
    this.queryYmMobileType,
    this.queryYmSolfa,
    required this.hasQueriedYm,
    required this.isQueryingYm,
    required this.isLoadingOffers,
    required this.liveOffers,
    this.animKey = 0,
    this.fouriWidget,
    required this.onQueryPressed,
    required this.onConfirmSheet,
    required this.onShowError,
    required this.onUnfocus,
  });

  @override
  State<YemenMobileTabView> createState() => _YemenMobileTabViewState();
}

class _YemenMobileTabViewState extends State<YemenMobileTabView> {
  final Map<String, bool> _ymExpandedCategories = {'الكل': true};

  @override
  Widget build(BuildContext context) {
    switch (widget.tabName) {
      case 'رصيد':
        return _buildBalanceTab();
      case 'باقات':
        return _buildPackagesTab();
      case 'فوري':
        return widget.fouriWidget ?? const SizedBox.shrink();
      default:
        return _buildBalanceTab();
    }
  }

  Widget _buildBalanceTab() {
    final cleanPhone = widget.phoneNumber.replaceAll(RegExp(r'[^0-9]'), '');
    final bool isPhoneComplete = cleanPhone.length >= 9;
    final bool isQuerying = widget.isLoadingOffers || widget.isQueryingYm;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 24),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 550),
        curve: Curves.easeOutCubic,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 550),
          reverseDuration: const Duration(milliseconds: 320),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) {
            final slideAnim = Tween<Offset>(
              begin: const Offset(0.0, -0.25),
              end: Offset.zero,
            ).animate(CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            ));
            return ClipRect(
              child: FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: slideAnim,
                  child: child,
                ),
              ),
            );
          },
          child: isPhoneComplete
              ? KeyedSubtree(
                  key: const ValueKey('ym_balance_controls_visible'),
                  child: Column(
                    children: [
                      if ((widget.hasQueriedYm &&
                              widget.queryYmBalance != null) ||
                          isQuerying) ...[
                        _buildSummaryBar(isLoading: isQuerying),
                        const SizedBox(height: 14),
                      ],

                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black12,
                              blurRadius: 8,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Align(
                              alignment: Alignment.centerRight,
                              child: Text(
                                'ادخل المبلغ :',
                                style: StarTheme.font(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: Colors.black87,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Container(
                              height: 48,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF5F5F5),
                                border: Border(
                                    bottom: BorderSide(
                                        color: widget.primaryColor, width: 2)),
                              ),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              child: Row(
                                children: [
                                  Icon(Icons.monetization_on_outlined,
                                      color: widget.primaryColor, size: 22),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextField(
                                      controller: widget.amountController,
                                      focusNode: widget.amountFocusNode,
                                      keyboardType: TextInputType.number,
                                      textAlign: TextAlign.right,
                                      onEditingComplete: widget.onUnfocus,
                                      onSubmitted: (_) => widget.onUnfocus(),
                                      style: StarTheme.font(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black87,
                                      ),
                                      decoration: InputDecoration(
                                        border: InputBorder.none,
                                        hintText: 'المبلغ',
                                        hintStyle: StarTheme.font(
                                          fontSize: 14,
                                          color: Colors.grey[500],
                                        ),
                                        isDense: true,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  GestureDetector(
                                    onTap: () {
                                      if (widget.amountController.text.isNotEmpty) {
                                        setState(() {
                                          widget.amountController.clear();
                                        });
                                      }
                                    },
                                    child: const Icon(
                                      Icons.cancel,
                                      color: Color(0xFFD32F2F),
                                      size: 20,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),
                            Align(
                              alignment: Alignment.centerRight,
                              child: Text(
                                'صافي خصم الرصيد :',
                                style: StarTheme.font(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: Colors.black87,
                                  ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              height: 48,
                              decoration: const BoxDecoration(
                                color: Color(0xFFF5F5F5),
                                border: Border(
                                  bottom: BorderSide(
                                      color: Colors.black87, width: 1.5),
                                ),
                              ),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              child: Row(
                                children: [
                                  Icon(Icons.monetization_on_outlined,
                                      color: widget.primaryColor, size: 22),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextField(
                                      controller: widget.taxAmountController,
                                      readOnly: true,
                                      textAlign: TextAlign.right,
                                      style: StarTheme.font(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black87,
                                      ),
                                      decoration: InputDecoration(
                                        border: InputBorder.none,
                                        hintText: 'صافي المبلغ',
                                        hintStyle: StarTheme.font(
                                          fontSize: 14,
                                          color: Colors.grey[500],
                                        ),
                                        isDense: true,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 14),

                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 44,
                              child: FilledButton(
                                onPressed: () {
                                  widget.onUnfocus();
                                  final phone = widget.phoneNumber.trim();
                                  if (phone.isEmpty) {
                                    widget.onShowError(
                                        'يرجى إدخال رقم الهاتف أولاً.');
                                    return;
                                  }
                                  if (widget.amountController.text.isEmpty) {
                                    widget.onShowError(
                                        'يرجى إدخال المبلغ أولاً.');
                                    return;
                                  }
                                  final cleanAmount = widget
                                      .amountController.text
                                      .replaceAll(RegExp(r'[^0-9.]'), '');
                                  final numAmount =
                                      double.tryParse(cleanAmount) ?? 0.0;
                                  if (numAmount < 21) {
                                    widget.onShowError(
                                        'أقل مبلغ سداد مباشر ليمن موبايل هو 21 ريال.');
                                    return;
                                  }
                                  widget.onConfirmSheet(
                                    serviceName: 'يمن موبايل',
                                    categoryName: 'رصيد',
                                    phone: phone,
                                    amount: numAmount,
                                    israsid: '1',
                                  );
                                },
                                style: FilledButton.styleFrom(
                                  backgroundColor: widget.primaryColor,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                child: Text(
                                  'تسديد',
                                  style: StarTheme.font(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: SizedBox(
                              height: 44,
                              child: OutlinedButton(
                                onPressed: widget.onQueryPressed,
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(
                                      color: widget.primaryColor, width: 1.5),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                child: Text(
                                  'استعلام',
                                  style: StarTheme.font(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: widget.primaryColor,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                )
              : const SizedBox.shrink(
                  key: ValueKey('ym_balance_controls_hidden'),
                ),
        ),
      ),
    );
  }

  String _getYmDisplayType() {
    final type = widget.queryYmMobileType?.trim();
    final bool has4GOffer = widget.liveOffers.any((offer) {
      final name = offer.offerName.toLowerCase();
      final id = offer.offerId.toLowerCase();
      return name.contains('4g') ||
          name.contains('فورجي') ||
          name.contains('volte') ||
          name.contains('lte') ||
          id.contains('4g');
    });

    final bool is4G = has4GOffer ||
        (type != null &&
            (type.toLowerCase().contains('4g') ||
                type.contains('فورجي') ||
                type.toLowerCase().contains('lte') ||
                type.toLowerCase().contains('volte')));

    final gen = is4G ? '4G' : '3G';

    if (type == null || type.isEmpty) {
      return 'دفع مسبق | $gen';
    }

    if (type.contains('|')) {
      final parts = type.split('|');
      final base = parts.first.trim();
      return '$base | $gen';
    }

    var cleanType =
        type.replaceAll(RegExp(r'\b(3G|4G)\b', caseSensitive: false), '').trim();
    if (cleanType.isEmpty) cleanType = 'دفع مسبق';
    return '$cleanType | $gen';
  }

  String _getYmSolfaText() {
    final solfa = widget.queryYmSolfa?.trim();
    if (solfa != null && solfa.isNotEmpty && solfa != '0' && solfa != 'false') {
      return 'متسلف';
    }
    if (widget.hasQueriedYm) {
      return 'غير متسلف';
    }
    return '--';
  }

  Color _getYmSolfaColor() {
    final solfa = widget.queryYmSolfa?.trim();
    if (solfa != null && solfa.isNotEmpty && solfa != '0' && solfa != 'false') {
      return const Color(0xFFB71C1C);
    }
    if (widget.hasQueriedYm) {
      return const Color(0xFF16A34A);
    }
    return Colors.grey;
  }

  Widget _buildSummaryBar({required bool isLoading}) {
    const ymMaroon = Color(0xFFB20443);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 0.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            textDirection: TextDirection.rtl,
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    'رصيد الرقم',
                    style: StarTheme.font(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: ymMaroon,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Center(
                  child: Text(
                    'نوع الرقم',
                    style: StarTheme.font(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: ymMaroon,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'فحص السلفة',
                    style: StarTheme.font(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: ymMaroon,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 4),
            child: Divider(
              height: 1,
              thickness: 0.8,
              color: Color(0xFFECEFF1),
            ),
          ),
          if (isLoading)
            const SizedBox(
              height: 24,
              child: Center(
                child: DistinctiveWaitingIndicator(
                  color: ymMaroon,
                  size: 18,
                ),
              ),
            )
          else
            Row(
              textDirection: TextDirection.rtl,
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      widget.queryYmBalance != null &&
                              widget.queryYmBalance!.isNotEmpty
                          ? widget.queryYmBalance!
                          : '0',
                      style: StarTheme.font(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF007799),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      _getYmDisplayType(),
                      style: StarTheme.font(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF007799),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      _getYmSolfaText(),
                      style: StarTheme.font(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: _getYmSolfaColor(),
                      ),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildPackagesTab() {
    final bool isPostpaid = widget.queryYmMobileType == 'فوترة';
    final categories = isPostpaid
        ? getDynamicYmPostpaidCategories()
        : getDynamicYmPrepaidCategories();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSummaryBar(isLoading: widget.isLoadingOffers),
        const SizedBox(height: 8),
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 24),
            child: Column(
              children: [
                if (widget.isLoadingOffers) ...[
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black12,
                          blurRadius: 4,
                          offset: Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: widget.primaryColor,
                            borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(14)),
                          ),
                          child: Text(
                            'الاشتراكات الحالية',
                            textAlign: TextAlign.center,
                            style: StarTheme.font(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              vertical: 36, horizontal: 20),
                          child: Center(
                            child: DistinctiveWaitingIndicator(
                              color: widget.primaryColor,
                              size: 38,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else if (widget.liveOffers.isNotEmpty) ...[
                  Container(
                    margin: EdgeInsets.zero,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black12,
                          blurRadius: 4,
                          offset: Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: widget.primaryColor,
                            borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(14)),
                          ),
                          child: Text(
                            'الاشتراكات الحالية',
                            textAlign: TextAlign.center,
                            style: StarTheme.font(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            children:
                                _getYmCurrentSubscriptionsList().map((sub) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _buildYmSubscriptionItemCard(sub),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                ...categories.asMap().entries.map((entry) {
                  final catIndex = entry.key;
                  final cat = entry.value;

                  return TweenAnimationBuilder<double>(
                    key: ValueKey('ym_cat_item_${cat.id}_$catIndex'),
                    tween: Tween<double>(begin: 0.0, end: 1.0),
                    duration: Duration(milliseconds: 380 + (catIndex * 85)),
                    curve: Curves.easeOutCubic,
                    builder: (context, val, child) {
                      return Opacity(
                        opacity: val.clamp(0.0, 1.0),
                        child: Transform.translate(
                          offset: Offset(0, 18 * (1.0 - val)),
                          child: child,
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: _buildYmAccordionCategory(
                        title: cat.title,
                        imageAsset: cat.imageAsset,
                        packages: cat.offers
                            .map((o) =>
                                o.toMap(cat.badge, isPostpaid: isPostpaid))
                            .toList(),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _formatYmSubscriptionDate(String rawDate) {
    if (rawDate.trim().isEmpty) return '--';

    const arDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    const enDigits = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
    var clean = rawDate.trim();
    for (int i = 0; i < 10; i++) {
      clean = clean.replaceAll(arDigits[i], enDigits[i]);
    }

    String pad2(dynamic v) => v.toString().padLeft(2, '0');

    final digitsOnly = clean.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.length == 14) {
      final y = digitsOnly.substring(0, 4);
      final m = digitsOnly.substring(4, 6);
      final d = digitsOnly.substring(6, 8);
      final h = digitsOnly.substring(8, 10);
      final min = digitsOnly.substring(10, 12);
      final s = digitsOnly.substring(12, 14);
      return '$h:$min:$s    $y-$m-$d';
    }
    if (digitsOnly.length > 14) {
      final y = digitsOnly.substring(0, 4);
      final m = digitsOnly.substring(4, 6);
      final d = digitsOnly.substring(6, 8);
      final h = digitsOnly.substring(8, 10);
      final min = digitsOnly.substring(10, 12);
      final s = digitsOnly.substring(12, 14);
      return '$h:$min:$s    $y-$m-$d';
    }
    if (digitsOnly.length == 8) {
      final y = digitsOnly.substring(0, 4);
      final m = digitsOnly.substring(4, 6);
      final d = digitsOnly.substring(6, 8);
      return '00:00:00    $y-$m-$d';
    }
    final d14 =
        RegExp(r'(\d{4})(\d{2})(\d{2})(\d{2})(\d{2})(\d{2})').firstMatch(clean);
    if (d14 != null) {
      final y = d14.group(1)!;
      final m = d14.group(2)!;
      final d = d14.group(3)!;
      final h = d14.group(4)!;
      final min = d14.group(5)!;
      final s = d14.group(6)!;
      return '$h:$min:$s    $y-$m-$d';
    }

    final d8 = RegExp(r'^(\d{4})(\d{2})(\d{2})$').firstMatch(clean);
    if (d8 != null) {
      final y = d8.group(1)!;
      final m = d8.group(2)!;
      final d = d8.group(3)!;
      return '00:00:00    $y-$m-$d';
    }

    final ymdMatch = RegExp(
      r'(\d{4})[-/.](\d{1,2})[-/.](\d{1,2})(?:[T\s]+(\d{1,2}):(\d{1,2})(?::(\d{1,2}))?)?',
    ).firstMatch(clean);
    if (ymdMatch != null) {
      final y = ymdMatch.group(1)!;
      final m = pad2(ymdMatch.group(2)!);
      final d = pad2(ymdMatch.group(3)!);
      final h = pad2(ymdMatch.group(4) ?? '00');
      final min = pad2(ymdMatch.group(5) ?? '00');
      final s = pad2(ymdMatch.group(6) ?? '00');
      return '$h:$min:$s    $y-$m-$d';
    }

    final dmyMatch = RegExp(
      r'(\d{1,2})[-/.](\d{1,2})[-/.](\d{4})(?:[T\s]+(\d{1,2}):(\d{1,2})(?::(\d{1,2}))?)?',
    ).firstMatch(clean);
    if (dmyMatch != null) {
      final d = pad2(dmyMatch.group(1)!);
      final m = pad2(dmyMatch.group(2)!);
      final y = dmyMatch.group(3)!;
      final h = pad2(dmyMatch.group(4) ?? '00');
      final min = pad2(dmyMatch.group(5) ?? '00');
      final s = pad2(dmyMatch.group(6) ?? '00');
      return '$h:$min:$s    $y-$m-$d';
    }

    final dt = DateTime.tryParse(clean);
    if (dt != null) {
      final d = pad2(dt.day);
      final m = pad2(dt.month);
      final y = dt.year.toString();
      final h = pad2(dt.hour);
      final min = pad2(dt.minute);
      final s = pad2(dt.second);
      return '$h:$min:$s    $y-$m-$d';
    }

    final numParts =
        clean.split(RegExp(r'[^0-9]+')).where((s) => s.isNotEmpty).toList();
    if (numParts.length >= 3) {
      String y, m, d;
      if (numParts[0].length == 4) {
        y = numParts[0];
        m = pad2(numParts[1]);
        d = pad2(numParts[2]);
      } else if (numParts[2].length == 4) {
        d = pad2(numParts[0]);
        m = pad2(numParts[1]);
        y = numParts[2];
      } else {
        return clean;
      }
      final h = numParts.length > 3 ? pad2(numParts[3]) : '00';
      final min = numParts.length > 4 ? pad2(numParts[4]) : '00';
      final s = numParts.length > 5 ? pad2(numParts[5]) : '00';
      return '$h:$min:$s    $y-$m-$d';
    }

    return clean;
  }

  static final _kAlphaNumRegex = RegExp(r'[^a-z0-9]');
  static final _kWhitespaceRegex = RegExp(r'\s+');
  Map<String, dynamic>? _matchYmPackage(
      String rawOfferId, String rawOfferName) {
    final allCategories = [
      ...getDynamicYmPrepaidCategories(),
      ...getDynamicYmPostpaidCategories(),
    ];
    final cleanId =
        rawOfferId.trim().toLowerCase().replaceAll(_kAlphaNumRegex, '');
    final idWithoutA = (cleanId.startsWith('a') && cleanId.length > 1)
        ? cleanId.substring(1)
        : cleanId;
    final normName =
        rawOfferName.trim().replaceAll(_kWhitespaceRegex, ' ').toLowerCase();

    for (final cat in allCategories) {
      for (final offer in cat.offers) {
        final offType = offer.offertype
            .trim()
            .toLowerCase()
            .replaceAll(_kAlphaNumRegex, '');
        final offTypeWithoutA = (offType.startsWith('a') && offType.length > 1)
            ? offType.substring(1)
            : offType;
        final offId =
            offer.offerId.trim().toLowerCase().replaceAll(_kAlphaNumRegex, '');

        if (cleanId.isNotEmpty) {
          if (cleanId == offType ||
              cleanId == offId ||
              (idWithoutA.isNotEmpty && idWithoutA == offTypeWithoutA) ||
              (idWithoutA.isNotEmpty && idWithoutA == offType) ||
              (offTypeWithoutA.isNotEmpty && cleanId == offTypeWithoutA)) {
            return {
              'category': cat.title,
              'offer': offer,
            };
          }
        }

        if (normName.isNotEmpty) {
          final regName = offer.offerName
              .trim()
              .replaceAll(_kWhitespaceRegex, ' ')
              .toLowerCase();
          if (normName == regName) {
            return {
              'category': cat.title,
              'offer': offer,
            };
          }
        }
      }
    }
    return null;
  }

  List<Map<String, dynamic>> _getYmCurrentSubscriptionsList() {
    if (widget.liveOffers.isNotEmpty) {
      return widget.liveOffers
          .map((item) {
            if (item is Map<String, dynamic>) {
              return item;
            }
            if (item is TelecomOffer) {
              final matched = _matchYmPackage(item.offerId, item.offerName);
              if (matched != null) {
                final YmPackageOffer offer = matched['offer'] as YmPackageOffer;
                final String catTitle = matched['category'] as String;
                return {
                  'category': catTitle,
                  'title': offer.offerName,
                  'code': offer.offertype,
                  'price': offer.price,
                  'start': item.offerStartDate,
                  'end': item.offerEndDate,
                  'canRenew': true,
                };
              } else {
                return {
                  'category': '',
                  'title': item.offerName.isNotEmpty
                      ? item.offerName
                      : (item.offerId.isNotEmpty
                          ? 'باقة رقم ${item.offerId}'
                          : 'باقة غير مسجلة'),
                  'code': item.offerId,
                  'price': item.monthlyFee?.toInt() ?? 0,
                  'start': item.offerStartDate,
                  'end': item.offerEndDate,
                  'canRenew': false,
                };
              }
            }
            return <String, dynamic>{};
          })
          .where((m) => m.isNotEmpty)
          .toList();
    }
    return const [];
  }

  Widget _buildYmSubscriptionItemCard(Map<String, dynamic> sub) {
    final title = sub['title'] as String;
    final start = sub['start'] as String;
    final end = sub['end'] as String;
    final bool canRenew = sub['canRenew'] as bool? ?? false;
    final startFormatted = _formatYmSubscriptionDate(start);
    final endFormatted = _formatYmSubscriptionDate(end);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFED7AA)),
      ),
      child: Row(
        textDirection: TextDirection.rtl,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: StarTheme.font(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFF1E3A8A),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  textDirection: TextDirection.rtl,
                  children: [
                    SizedBox(
                      width: 52,
                      child: Text(
                        'الإشتراك',
                        style: StarTheme.font(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFF16A34A),
                        ),
                      ),
                    ),
                    Text(
                      ' : ',
                      style: StarTheme.font(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF16A34A),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        '\u200E$startFormatted',
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.right,
                        style: StarTheme.font(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF1E293B),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  textDirection: TextDirection.rtl,
                  children: [
                    SizedBox(
                      width: 52,
                      child: Text(
                        'الانــــتـهاء',
                        style: StarTheme.font(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFFDC2626),
                        ),
                      ),
                    ),
                    Text(
                      ' : ',
                      style: StarTheme.font(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFFDC2626),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        '\u200E$endFormatted',
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.right,
                        style: StarTheme.font(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF1E293B),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),

          InkWell(
            onTap: !canRenew
                ? null
                : () {
                    final price = (sub['price'] as num?)?.toDouble() ?? 0.0;
                    if (price <= 0) return;
                    widget.onUnfocus();
                    SystemChannels.textInput.invokeMethod('TextInput.hide');
                    final phone = widget.phoneNumber.trim();
                    if (phone.isEmpty) {
                      AppErrorDialog.show(context, 'يرجى إدخال رقم الهاتف أولاً.');
                      return;
                    }
                    widget.onConfirmSheet(
                      serviceName: 'يمن موبايل',
                      categoryName: title,
                      phone: phone,
                      amount: price,
                      offerid: sub['code'] as String?,
                      packageid: sub['code'] as String?,
                      isPackage: true,
                    );
                  },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: widget.primaryColor,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: widget.primaryColor.withValues(alpha: 0.3),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: canRenew
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.sync_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'تجديد',
                          style: StarTheme.font(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    )
                  : const Center(
                      child: Icon(
                        Icons.check_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildYmAccordionCategory({
    required String title,
    required String imageAsset,
    required List<Map<String, dynamic>> packages,
  }) {
    final isExpanded = _ymExpandedCategories[title] ?? false;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 2),
      decoration: BoxDecoration(
        color: widget.primaryColor,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () {
              setState(() {
                final wasOpen = _ymExpandedCategories[title] ?? false;
                _ymExpandedCategories.clear();
                if (!wasOpen) {
                  _ymExpandedCategories[title] = true;
                }
              });
            },
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              child: Row(
                textDirection: TextDirection.rtl,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black12,
                          blurRadius: 3,
                          offset: Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Center(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: (imageAsset.startsWith('http://') ||
                                imageAsset.startsWith('https://'))
                            ? Image.network(
                                imageAsset,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => Image.asset(
                                  'assets/images/mobel.png',
                                  fit: BoxFit.contain,
                                ),
                              )
                            : Image.asset(
                                imageAsset,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => Icon(
                                  Icons.grid_view_rounded,
                                  color: widget.primaryColor,
                                  size: 18,
                                ),
                              ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        style: StarTheme.font(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 34,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: AnimatedRotation(
                        turns: isExpanded ? 0.5 : 0.0,
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeInOutCubic,
                        child: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded)
            AnimatedSize(
              duration: const Duration(milliseconds: 480),
              curve: Curves.easeInOutCubic,
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius:
                      BorderRadius.vertical(bottom: Radius.circular(14)),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
                child: packages.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          child: Text(
                            'لا توجد باقات متاحة حالياً في هذا القسم',
                            style: StarTheme.font(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey[600],
                            ),
                          ),
                        ),
                      )
                    : Column(
                        children: packages.map((pkg) {
                          return _buildModernPackageCard(pkg, () {
                            widget.onUnfocus();
                            final phone = widget.phoneNumber.trim();
                            if (phone.isEmpty) {
                              widget
                                  .onShowError('يرجى إدخال رقم الهاتف أولاً.');
                              return;
                            }
                            widget.onConfirmSheet(
                              serviceName: 'يمن موبايل',
                              categoryName: pkg['title'] as String,
                              phone: phone,
                              amount: (pkg['price'] as num).toDouble(),
                              offerid: pkg['code'] as String?,
                              packageid: pkg['code'] as String?,
                              isPackage: true,
                            );
                          });
                        }).toList(),
                      ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildModernPackageCard(Map<String, dynamic> pkg, VoidCallback onTap) {
    final title = pkg['title'] as String;
    final subtitle = pkg['subtitle'] as String? ?? 'دفع مسبق - شريحة';
    final price = pkg['price'];
    final minutes = pkg['minutes'] as String? ?? '0 دقيقة';
    final sms = pkg['sms'] as String? ?? '0 رسالة';
    final data = pkg['data'] as String? ?? '0 ميجا';
    final validity = pkg['validity'] as String? ?? '';
    final networkGen = pkg['networkGen'] as String? ?? '3G';
    const ymMaroon = Color(0xFFB20443);
    const cardBgColor = Color(0xFFFEE1B9); // اللون البيج المطلوب fee1b9

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            color: cardBgColor,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Column(
            children: [
              Row(
                textDirection: TextDirection.rtl,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset(
                      'assets/images/mobel.png',
                      width: 50,
                      height: 50,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: ymMaroon,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.phone_android_rounded,
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: StarTheme.font(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: ymMaroon,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: StarTheme.font(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF222222),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),

                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                    decoration: BoxDecoration(
                      color: ymMaroon,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '$price',
                      style: StarTheme.font(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),

              const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Divider(
                  height: 1,
                  thickness: 0.8,
                  color: Color(0xFFE8CFA7),
                ),
              ),

              Row(
                textDirection: TextDirection.rtl,
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildPackageDetailCol(
                    iconWidget: const Icon(
                      Icons.phone_outlined,
                      color: ymMaroon,
                      size: 22,
                    ),
                    text: minutes,
                  ),
                  _buildPackageDetailCol(
                    iconWidget: const Icon(
                      Icons.mail_outline_rounded,
                      color: ymMaroon,
                      size: 22,
                    ),
                    text: sms,
                  ),
                  _buildPackageDetailCol(
                    iconWidget: Text(
                      networkGen.isNotEmpty ? networkGen : '3G',
                      style: StarTheme.font(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: ymMaroon,
                      ),
                    ),
                    text: data,
                  ),
                  _buildPackageDetailCol(
                    iconWidget: const Icon(
                      Icons.calendar_month_outlined,
                      color: ymMaroon,
                      size: 22,
                    ),
                    text: validity,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPackageDetailCol({
    required Widget iconWidget,
    required String text,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 24,
          child: Center(child: iconWidget),
        ),
        const SizedBox(height: 5),
        Text(
          text,
          style: StarTheme.font(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF222222),
          ),
        ),
      ],
    );
  }
}

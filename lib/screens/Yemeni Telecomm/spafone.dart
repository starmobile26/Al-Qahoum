import 'package:flutter/material.dart';
import 'package:myapp/data/sabafon_packages.dart';
import 'package:myapp/screens/Settings/fouri_popup_card.dart';
import 'package:myapp/theme/star_theme.dart';

class SpafoneTabView extends StatefulWidget {
  final String tabName;
  final String phoneNumber;
  final Color primaryColor;
  final TextEditingController amountController;
  final FocusNode amountFocusNode;
  final int fouriAnimKey;
  final void Function({
    required String serviceName,
    required String categoryName,
    required String phone,
    required double amount,
    String? serviceOverride,
    String? israsid,
    String? offerid,
    String? packageid,
    String? numParam,
    String? lineType,
    bool isPackage,
  }) onConfirmSheet;
  final void Function(String message) onShowError;
  final VoidCallback onUnfocus;

  const SpafoneTabView({
    super.key,
    required this.tabName,
    required this.phoneNumber,
    required this.primaryColor,
    required this.amountController,
    required this.amountFocusNode,
    this.fouriAnimKey = 0,
    required this.onConfirmSheet,
    required this.onShowError,
    required this.onUnfocus,
  });

  @override
  State<SpafoneTabView> createState() => _SpafoneTabViewState();
}

class _SpafoneTabViewState extends State<SpafoneTabView> {
  String _sabaSelectedLineType = 'prepaid'; // 'prepaid' | 'postpaid'
  String _sabaSelectedFouriRegion = 'north'; // 'north' | 'south'
  final Map<String, bool> _sabaExpandedCategories = {'الكل': true};

  static const Color brandPrimary = Color(0xFF379CF8);
  static const Color tabBgColor = Color(0xFFC5EDF9);
  static const Color listHeaderColor = Color(0xFFC7EAFD);
  static const Color cardStartColor = Color(0xFF349CF5);
  static const Color cardEndColor = Color(0xFF1E88E5);
  static const Color priceBadgeColor = Color(0xFFC7EAFD);
  static const Color priceTextColor = Color(0xFF349CF5);

  static const Color northCategoryColor = Color(0xFFC5EDF9);
  static const Color northDaysColor = Color(0xFF014F99);

  static const Color southCategoryColor = Color(0xFF30557F);
  static const Color southDaysColor = Color(0xFF5083AE);

  @override
  Widget build(BuildContext context) {
    switch (widget.tabName) {
      case 'رصيد':
        return _buildSabafonBalanceTab();
      case 'باقات':
        return _buildSabafonPackagesTab();
      case 'فوري':
        return _buildSabafonFouriTab();
      default:
        return _buildSabafonBalanceTab();
    }
  }

  Widget _buildSabafonBalanceTab() {
    final cleanPhone = widget.phoneNumber.replaceAll(RegExp(r'[^0-9]'), '');
    final bool isPhoneComplete = cleanPhone.length >= 9;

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
                  key: const ValueKey('saba_balance_controls_visible'),
                  child: Column(
                    children: [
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
                            Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: Center(
                                child: Container(
                                  width: 220,
                                  height: 36,
                                  padding: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    color: tabBgColor,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color:
                                          brandPrimary.withValues(alpha: 0.25),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: GestureDetector(
                                          onTap: () => setState(() =>
                                              _sabaSelectedLineType =
                                                  'prepaid'),
                                          child: Container(
                                            decoration: BoxDecoration(
                                              color: _sabaSelectedLineType ==
                                                      'prepaid'
                                                  ? brandPrimary
                                                  : Colors.transparent,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              boxShadow:
                                                  _sabaSelectedLineType ==
                                                          'prepaid'
                                                      ? [
                                                          BoxShadow(
                                                            color: brandPrimary
                                                                .withValues(
                                                                    alpha: 0.3),
                                                            blurRadius: 4,
                                                            offset:
                                                                const Offset(
                                                                    0, 1),
                                                          ),
                                                        ]
                                                      : null,
                                            ),
                                            alignment: Alignment.center,
                                            child: Text(
                                              'دفع مسبق',
                                              style: StarTheme.font(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.bold,
                                                color: _sabaSelectedLineType ==
                                                        'prepaid'
                                                    ? Colors.white
                                                    : const Color(0xFF1D150B),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: GestureDetector(
                                          onTap: () => setState(() =>
                                              _sabaSelectedLineType =
                                                  'postpaid'),
                                          child: Container(
                                            decoration: BoxDecoration(
                                              color: _sabaSelectedLineType ==
                                                      'postpaid'
                                                  ? brandPrimary
                                                  : Colors.transparent,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              boxShadow:
                                                  _sabaSelectedLineType ==
                                                          'postpaid'
                                                      ? [
                                                          BoxShadow(
                                                            color: brandPrimary
                                                                .withValues(
                                                                    alpha: 0.3),
                                                            blurRadius: 4,
                                                            offset:
                                                                const Offset(
                                                                    0, 1),
                                                          ),
                                                        ]
                                                      : null,
                                            ),
                                            alignment: Alignment.center,
                                            child: Text(
                                              'فوترة',
                                              style: StarTheme.font(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.bold,
                                                color: _sabaSelectedLineType ==
                                                        'postpaid'
                                                    ? Colors.white
                                                    : const Color(0xFF1D150B),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: Text(
                                'ادخل عدد الوحدات :',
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
                                  bottom:
                                      BorderSide(color: brandPrimary, width: 2),
                                ),
                              ),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.monetization_on_outlined,
                                    color: brandPrimary,
                                    size: 22,
                                  ),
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
                                        hintText: 'عدد الوحدات',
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
                                      if (widget
                                          .amountController.text.isNotEmpty) {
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
                            SizedBox(
                              width: double.infinity,
                              height: 46,
                              child: FilledButton(
                                onPressed: () {
                                  widget.onUnfocus();
                                  final phone = widget.phoneNumber.trim();
                                  if (phone.isEmpty) {
                                    widget.onShowError(
                                        'يرجى إدخال رقم الهاتف أولاً.');
                                    return;
                                  }
                                  final cleanText = widget.amountController.text
                                      .replaceAll(RegExp(r'[^0-9.]'), '');
                                  final units =
                                      double.tryParse(cleanText) ?? 0.0;
                                  if (units < 50) {
                                    widget.onShowError(
                                        'تنبيه: أقل كمية لشحن الوحدات هي 50 وحدة.');
                                    return;
                                  }

                                  widget.onConfirmSheet(
                                    serviceName: 'سبأفون',
                                    categoryName:
                                        'شحن ${units.toInt()} وحدة (${_sabaSelectedLineType == 'postpaid' ? 'فوترة' : 'دفع مسبق'})',
                                    phone: phone,
                                    amount: units,
                                    serviceOverride: 'sabaunits',
                                    numParam: units.toInt().toString(),
                                    lineType: _sabaSelectedLineType,
                                    isPackage: false,
                                  );
                                },
                                style: FilledButton.styleFrom(
                                  backgroundColor: brandPrimary,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                child: Text(
                                  'تسديد',
                                  style: StarTheme.font(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              : const SizedBox.shrink(
                  key: ValueKey('saba_balance_controls_hidden'),
                ),
        ),
      ),
    );
  }

  Widget _buildSabafonPackagesTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Center(
            child: Container(
              width: 220,
              height: 36,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: tabBgColor,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: brandPrimary.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () =>
                          setState(() => _sabaSelectedLineType = 'prepaid'),
                      child: Container(
                        decoration: BoxDecoration(
                          color: _sabaSelectedLineType == 'prepaid'
                              ? brandPrimary
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: _sabaSelectedLineType == 'prepaid'
                              ? [
                                  BoxShadow(
                                    color: brandPrimary.withValues(alpha: 0.3),
                                    blurRadius: 4,
                                    offset: const Offset(0, 1),
                                  ),
                                ]
                              : null,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'دفع مسبق',
                          style: StarTheme.font(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: _sabaSelectedLineType == 'prepaid'
                                ? Colors.white
                                : const Color(0xFF1D150B),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: GestureDetector(
                      onTap: () =>
                          setState(() => _sabaSelectedLineType = 'postpaid'),
                      child: Container(
                        decoration: BoxDecoration(
                          color: _sabaSelectedLineType == 'postpaid'
                              ? brandPrimary
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: _sabaSelectedLineType == 'postpaid'
                              ? [
                                  BoxShadow(
                                    color: brandPrimary.withValues(alpha: 0.3),
                                    blurRadius: 4,
                                    offset: const Offset(0, 1),
                                  ),
                                ]
                              : null,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'فوترة',
                          style: StarTheme.font(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: _sabaSelectedLineType == 'postpaid'
                                ? Colors.white
                                : const Color(0xFF1D150B),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 24),
            child: Column(
              children: [
                ...getDynamicSabafonCategories().asMap().entries.map((entry) {
                  final catIndex = entry.key;
                  final cat = entry.value;

                  return TweenAnimationBuilder<double>(
                    key: ValueKey('saba_cat_item_${cat.id}_$catIndex'),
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
                      child: _buildSabafonAccordionCategory(
                        title: cat.title,
                        imageAsset: cat.imageAsset,
                        packages: cat.offers
                            .map((o) => o.toMap(cat.badge,
                                isPostpaid:
                                    _sabaSelectedLineType == 'postpaid'))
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

  Widget _buildSabafonAccordionCategory({
    required String title,
    required String imageAsset,
    required List<Map<String, dynamic>> packages,
  }) {
    final isExpanded = _sabaExpandedCategories[title] ?? false;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 2),
      decoration: BoxDecoration(
        color: listHeaderColor,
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
                final wasOpen = _sabaExpandedCategories[title] ?? false;
                _sabaExpandedCategories.clear();
                if (!wasOpen) {
                  _sabaExpandedCategories[title] = true;
                }
              });
            },
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              child: Row(
                textDirection: TextDirection.rtl,
                children: [
                  SizedBox(
                    width: 34,
                    height: 34,
                    child: (imageAsset.startsWith('http://') ||
                            imageAsset.startsWith('https://'))
                        ? Image.network(
                            imageAsset,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => Image.asset(
                              'assets/images/spfoon.png',
                              fit: BoxFit.contain,
                            ),
                          )
                        : Image.asset(
                            imageAsset,
                            fit: BoxFit.contain,
                            cacheWidth: 80,
                            cacheHeight: 80,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.grid_view_rounded,
                              color: Color(0xFF1D150B),
                              size: 22,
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
                          color: const Color(0xFF0B8FCD),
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
                          color: Color(0xFF0B8FCD),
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
                          return _buildSabafonPackageCard(pkg, () {
                            widget.onUnfocus();
                            final phone = widget.phoneNumber.trim();
                            if (phone.isEmpty) {
                              widget
                                  .onShowError('يرجى إدخال رقم الهاتف أولاً.');
                              return;
                            }
                            widget.onConfirmSheet(
                              serviceName: 'سبأفون',
                              categoryName: pkg['title'] as String,
                              phone: phone,
                              amount: (pkg['price'] as num).toDouble(),
                              serviceOverride: 'sabaoffer',
                              offerid: pkg['code'] as String?,
                              packageid: pkg['code'] as String?,
                              numParam: pkg['num'] as String?,
                              isPackage: true,
                              lineType: _sabaSelectedLineType,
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

  Widget _buildSabafonPackageCard(
      Map<String, dynamic> pkg, VoidCallback onTap) {
    final title = pkg['title'] as String;
    final subtitle = pkg['subtitle'] as String? ?? 'دفع مسبق - سبأفون';
    final price = pkg['price'];
    final minutes = pkg['minutes'] as String? ?? '0 دقيقة';
    final sms = pkg['sms'] as String? ?? '0 رسالة';
    final data = pkg['data'] as String? ?? '0 ميجا';
    final validity = pkg['validity'] as String? ?? '';

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [cardStartColor, cardEndColor],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: priceBadgeColor.withValues(alpha: 0.35),
              width: 1.2,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  textDirection: TextDirection.rtl,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x15000000),
                            blurRadius: 4,
                            offset: Offset(0, 1),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset(
                          'assets/images/spfoon.png',
                          width: 44,
                          height: 44,
                          cacheWidth: 100,
                          cacheHeight: 100,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.phone_android_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: StarTheme.font(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            subtitle,
                            style: StarTheme.font(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.white.withValues(alpha: 0.9),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: priceBadgeColor,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: const Color(0xFF90CAF9),
                          width: 1.2,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x14000000),
                            blurRadius: 3,
                            offset: Offset(0, 1),
                          ),
                        ],
                      ),
                      child: Text(
                        '$price ر.ي',
                        style: StarTheme.font(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w900,
                          color: priceTextColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Divider(
                  height: 1,
                  thickness: 1,
                  color: Colors.white.withValues(alpha: 0.25),
                ),
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                child: Row(
                  textDirection: TextDirection.rtl,
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildSabafonPackageDetailCol(
                      iconWidget: const Icon(Icons.phone_outlined,
                          color: priceBadgeColor, size: 20),
                      text: minutes,
                    ),
                    _buildSabafonPackageDetailCol(
                      iconWidget: const Icon(Icons.mail_outline_rounded,
                          color: priceBadgeColor, size: 20),
                      text: sms,
                    ),
                    _buildSabafonPackageDetailCol(
                      iconWidget: const Icon(Icons.language_rounded,
                          color: priceBadgeColor, size: 20),
                      text: data,
                    ),
                    _buildSabafonPackageDetailCol(
                      iconWidget: const Icon(Icons.calendar_month_outlined,
                          color: priceBadgeColor, size: 20),
                      text: validity,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSabafonPackageDetailCol({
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
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ],
    );
  }

  Widget _buildSabafonFouriTab() {
    final isNorth = _sabaSelectedFouriRegion == 'north';
    final offers =
        isNorth ? getDynamicSabafonNorthInstantOffers() : getDynamicSabafonSouthInstantOffers();
    final catBgColor = isNorth ? northCategoryColor : southCategoryColor;
    final catTextColor = isNorth ? northDaysColor : Colors.white;
    final daysStripColor = isNorth ? northDaysColor : southDaysColor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            textDirection: TextDirection.rtl,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _sabaSelectedFouriRegion = 'north'),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isNorth
                              ? const Color(0xFF0B8FCD)
                              : Colors.black87,
                          width: 2,
                        ),
                      ),
                      padding: const EdgeInsets.all(3),
                      child: isNorth
                          ? Container(
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Color(0xFF0B8FCD),
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'شمال',
                      style: StarTheme.font(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: Colors.black,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 24),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _sabaSelectedFouriRegion = 'south'),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: !isNorth
                              ? const Color(0xFF0B8FCD)
                              : Colors.black87,
                          width: 2,
                        ),
                      ),
                      padding: const EdgeInsets.all(3),
                      child: !isNorth
                          ? Container(
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Color(0xFF0B8FCD),
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'جنوب',
                      style: StarTheme.font(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: Colors.black,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Transform.translate(
            offset: const Offset(0, -14),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 24),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: offers.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 0.72,
                ),
                itemBuilder: (context, i) {
                  final item = offers[i];
                  return FouriPopUpCard(
                    key: ValueKey(
                        'saba_fouri_${widget.fouriAnimKey}_${_sabaSelectedFouriRegion}_$i'),
                    index: i,
                    child: GestureDetector(
                      onTap: () {
                        widget.onUnfocus();
                        final phone = widget.phoneNumber.trim();
                        if (phone.isEmpty) {
                          widget.onShowError('يرجى إدخال رقم الهاتف أولاً.');
                          return;
                        }

                        if (isNorth) {
                          widget.onConfirmSheet(
                            serviceName: 'سبأفون شمال',
                            categoryName: 'فوري شمال فئة ${item.category}',
                            amount: item.price.toDouble(),
                            phone: phone,
                            serviceOverride: 'sabaphone',
                            numParam: item.num,
                            isPackage: false,
                          );
                        } else {
                          widget.onConfirmSheet(
                            serviceName: 'سبأفون جنوب',
                            categoryName: 'فوري جنوب فئة ${item.category}',
                            amount: item.price.toDouble(),
                            phone: phone,
                            serviceOverride: 'sbay',
                            numParam: item.num,
                            isPackage: false,
                          );
                        }
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white, width: 2.5),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x18000000),
                              blurRadius: 7,
                              offset: Offset(0, 3),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(13.5),
                          child: Column(
                            children: [
                              Container(
                                width: double.infinity,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8),
                                decoration: BoxDecoration(
                                  color: catBgColor,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(13.5),
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceAround,
                                      children: [
                                        Text(
                                          '==',
                                          style: TextStyle(
                                            color: catTextColor.withValues(
                                                alpha: 0.7),
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        Text(
                                          'فئة',
                                          style: StarTheme.font(
                                            color: catTextColor,
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        Icon(
                                          Icons.sim_card,
                                          color: catTextColor.withValues(
                                              alpha: 0.7),
                                          size: 12,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      item.category,
                                      style: StarTheme.font(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w900,
                                        color: catTextColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Spacer(),
                              Text(
                                'السعر',
                                style: StarTheme.font(
                                  fontSize: 11,
                                  color: Colors.grey[700],
                                ),
                              ),
                              Text(
                                '${item.price} ريال',
                                style: StarTheme.font(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: isNorth
                                      ? northDaysColor
                                      : southCategoryColor,
                                ),
                              ),
                              const Spacer(),
                              Container(
                                width: double.infinity,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 4),
                                decoration: BoxDecoration(
                                  color: daysStripColor,
                                  borderRadius: const BorderRadius.vertical(
                                    bottom: Radius.circular(13.5),
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  item.validity,
                                  style: StarTheme.font(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

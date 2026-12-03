import 'package:flutter/material.dart';
import 'package:myapp/data/you_packages.dart';
import 'package:myapp/theme/star_theme.dart';

class YouTabView extends StatefulWidget {
  final String tabName;
  final String phoneNumber;
  final Color primaryColor;
  final TextEditingController amountController;
  final FocusNode amountFocusNode;
  final TextEditingController taxAmountController;
  final Widget? fouriWidget;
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

  const YouTabView({
    super.key,
    required this.tabName,
    required this.phoneNumber,
    required this.primaryColor,
    required this.amountController,
    required this.amountFocusNode,
    required this.taxAmountController,
    this.fouriWidget,
    required this.onConfirmSheet,
    required this.onShowError,
    required this.onUnfocus,
  });

  @override
  State<YouTabView> createState() => _YouTabViewState();
}

class _YouTabViewState extends State<YouTabView> {
  String _youSelectedLineType = 'prepaid';
  final Map<String, bool> _youExpandedCategories = {'الكل': true};

  @override
  Widget build(BuildContext context) {
    switch (widget.tabName) {
      case 'رصيد':
        return _buildYouBalanceTab();
      case 'باقات':
        return _buildYouPackagesTab();
      case 'فوري':
        return widget.fouriWidget ?? const SizedBox.shrink();
      default:
        return _buildYouBalanceTab();
    }
  }

  Widget _buildYouBalanceTab() {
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
                  key: const ValueKey('you_balance_controls_visible'),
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

                      const SizedBox(height: 18),

                      SizedBox(
                        width: double.infinity,
                        height: 44,
                        child: FilledButton(
                          onPressed: () {
                            widget.onUnfocus();
                            final phone = widget.phoneNumber.trim();
                            if (phone.isEmpty) {
                              widget.onShowError('يرجى إدخال رقم الهاتف أولاً.');
                              return;
                            }
                            if (widget.amountController.text.isEmpty) {
                              widget.onShowError('يرجى إدخال المبلغ أولاً.');
                              return;
                            }
                            final cleanAmount = widget.amountController.text
                                .replaceAll(RegExp(r'[^0-9.]'), '');
                            final numAmount =
                                double.tryParse(cleanAmount) ?? 0.0;
                            if (numAmount <= 0) {
                              widget.onShowError(
                                  'المبلغ المطلوب غير صالح لإتمام العملية.');
                              return;
                            }
                            widget.onConfirmSheet(
                              serviceName: 'يو',
                              categoryName: 'رصيد',
                              phone: phone,
                              amount: numAmount,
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
                              color: const Color(0xFF1D150B),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : const SizedBox.shrink(
                  key: ValueKey('you_balance_controls_hidden'),
                ),
        ),
      ),
    );
  }

  Widget _buildYouPackagesTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Container(
            height: 38,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: const Color(0xFFFCE7B8),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFF3D17A)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () =>
                        setState(() => _youSelectedLineType = 'prepaid'),
                    child: Container(
                      decoration: BoxDecoration(
                        color: _youSelectedLineType == 'prepaid'
                            ? const Color(0xFFFDCB2C)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'دفع مسبق',
                        style: StarTheme.font(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF29251B),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: GestureDetector(
                    onTap: () =>
                        setState(() => _youSelectedLineType = 'postpaid'),
                    child: Container(
                      decoration: BoxDecoration(
                        color: _youSelectedLineType == 'postpaid'
                            ? const Color(0xFFFDCB2C)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'فوترة',
                        style: StarTheme.font(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF29251B),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 24),
            child: Column(
              children: [
                ...getDynamicYouCategories().asMap().entries.map((entry) {
                  final catIndex = entry.key;
                  final cat = entry.value;

                  return TweenAnimationBuilder<double>(
                    key: ValueKey('you_cat_item_${cat.id}_$catIndex'),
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
                      child: _buildYouAccordionCategory(
                        title: cat.title,
                        imageAsset: cat.imageAsset,
                        packages: cat.offers
                            .map((o) => o.toMap(cat.badge,
                                isPostpaid: _youSelectedLineType == 'postpaid'))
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

  Widget _buildYouAccordionCategory({
    required String title,
    required String imageAsset,
    required List<Map<String, dynamic>> packages,
  }) {
    final isExpanded = _youExpandedCategories[title] ?? false;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFF3D17A),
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
                final wasOpen = _youExpandedCategories[title] ?? false;
                _youExpandedCategories.clear();
                if (!wasOpen) {
                  _youExpandedCategories[title] = true;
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
                              'assets/images/you.png',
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
                          color: const Color(0xFF1D150B),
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
                          color: Color(0xFF1D150B),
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
                          return _buildYouPackageCard(pkg, () {
                            widget.onUnfocus();
                            final phone = widget.phoneNumber.trim();
                            if (phone.isEmpty) {
                              widget.onShowError('يرجى إدخال رقم الهاتف أولاً.');
                              return;
                            }
                            widget.onConfirmSheet(
                              serviceName: 'يو',
                              categoryName: pkg['title'] as String,
                              phone: phone,
                              amount: (pkg['price'] as num).toDouble(),
                              offerid: pkg['code'] as String?,
                              packageid: pkg['code'] as String?,
                              isPackage: true,
                              lineType: _youSelectedLineType,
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

  Widget _buildYouPackageCard(Map<String, dynamic> pkg, VoidCallback onTap) {
    final title = pkg['title'] as String;
    final subtitle = pkg['subtitle'] as String? ?? 'دفع مسبق - شريحة';
    final price = pkg['price'];
    final minutes = pkg['minutes'] as String? ?? '0 دقيقة';
    final sms = pkg['sms'] as String? ?? '0 رسالة';
    final data = pkg['data'] as String? ?? '0 ميجا';
    final validity = pkg['validity'] as String? ?? '';
    const cardBgColor = Color(0xFF1E1E1E);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            color: cardBgColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color: const Color(0xFFFDCB2C).withValues(alpha: 0.3),
                width: 1.2),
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
                          'assets/images/you.png',
                          width: 44,
                          height: 44,
                          cacheWidth: 100,
                          cacheHeight: 100,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.phone_android_rounded,
                            color: Color(0xFFFDCB2C),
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
                              color: const Color(0xFFFDCB2C),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            subtitle,
                            style: StarTheme.font(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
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
                        color: const Color(0xFFFDCB2C),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: const Color(0xFFE5B01B), width: 1.2),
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
                          color: const Color(0xFF1D150B),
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
                  color: Colors.white.withValues(alpha: 0.15),
                ),
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                child: Row(
                  textDirection: TextDirection.rtl,
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildYouPackageDetailCol(
                      iconWidget: const Icon(Icons.phone_outlined,
                          color: Color(0xFFFDCB2C), size: 20),
                      text: minutes,
                    ),
                    _buildYouPackageDetailCol(
                      iconWidget: const Icon(Icons.mail_outline_rounded,
                          color: Color(0xFFFDCB2C), size: 20),
                      text: sms,
                    ),
                    _buildYouPackageDetailCol(
                      iconWidget: const Icon(Icons.language_rounded,
                          color: Color(0xFFFDCB2C), size: 20),
                      text: data,
                    ),
                    _buildYouPackageDetailCol(
                      iconWidget: const Icon(Icons.calendar_month_outlined,
                          color: Color(0xFFFDCB2C), size: 20),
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

  Widget _buildYouPackageDetailCol({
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
}

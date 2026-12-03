import 'package:flutter/material.dart';
import 'package:myapp/data/why_packages.dart';
import 'package:myapp/theme/star_theme.dart';

class WyTabView extends StatefulWidget {
  final String tabName;
  final String phoneNumber;
  final Color primaryColor;
  final TextEditingController amountController;
  final FocusNode amountFocusNode;
  final Widget? fouriWidget;
  final void Function({
    required String serviceName,
    required String categoryName,
    required String phone,
    required double amount,
    bool isPackage,
    String? israsid,
    String? offerid,
    String? packageid,
    String? numParam,
  }) onConfirmSheet;
  final void Function(String message) onShowError;
  final VoidCallback onUnfocus;

  const WyTabView({
    super.key,
    required this.tabName,
    required this.phoneNumber,
    required this.primaryColor,
    required this.amountController,
    required this.amountFocusNode,
    this.fouriWidget,
    required this.onConfirmSheet,
    required this.onShowError,
    required this.onUnfocus,
  });

  @override
  State<WyTabView> createState() => _WyTabViewState();
}

class _WyTabViewState extends State<WyTabView> {
  final Map<String, bool> _whyExpandedCategories = {'الكل': true};

  @override
  Widget build(BuildContext context) {
    switch (widget.tabName) {
      case 'رصيد':
        return _buildWhyBalanceTab();
      case 'باقات':
        return _buildWhyPackagesTab();
      case 'فوري':
        return widget.fouriWidget ?? const SizedBox.shrink();
      default:
        return _buildWhyBalanceTab();
    }
  }

  Widget _buildWhyBalanceTab() {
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
                  key: const ValueKey('why_balance_controls_visible'),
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
                              serviceName: 'واي',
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
                    ],
                  ),
                )
              : const SizedBox.shrink(
                  key: ValueKey('why_balance_controls_hidden'),
                ),
        ),
      ),
    );
  }

  Widget _buildWhyPackagesTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 24),
            child: Column(
              children: [
                ...getDynamicWhyCategories().asMap().entries.map((entry) {
                  final catIndex = entry.key;
                  final cat = entry.value;

                  return TweenAnimationBuilder<double>(
                    key: ValueKey('why_cat_item_${cat.id}_$catIndex'),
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
                      child: _buildWhyAccordionCategory(
                        title: cat.title,
                        imageAsset: cat.imageAsset,
                        offers: cat.offers,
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

  Widget _buildWhyAccordionCategory({
    required String title,
    required String imageAsset,
    required List<WhyPackageOffer> offers,
  }) {
    final isExpanded = _whyExpandedCategories[title] ?? false;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFF8161F2),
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
                final wasOpen = _whyExpandedCategories[title] ?? false;
                _whyExpandedCategories[title] = !wasOpen;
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
                                  'assets/images/y.png',
                                  fit: BoxFit.contain,
                                ),
                              )
                            : Image.asset(
                                imageAsset,
                                fit: BoxFit.contain,
                                cacheWidth: 60,
                                cacheHeight: 60,
                                errorBuilder: (_, __, ___) => const Icon(
                                  Icons.grid_view_rounded,
                                  color: Color(0xFF8161F2),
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
                child: offers.isEmpty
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
                        children: offers.map((pkg) {
                          return _buildWhyPackageCard(pkg, () {
                            widget.onUnfocus();
                            final phone = widget.phoneNumber.trim();
                            if (phone.isEmpty) {
                              widget.onShowError('يرجى إدخال رقم الهاتف أولاً.');
                              return;
                            }
                            widget.onConfirmSheet(
                              serviceName: 'واي',
                              categoryName: pkg.offerName,
                              phone: phone,
                              amount: pkg.price.toDouble(),
                              isPackage: true,
                              offerid: pkg.packageid,
                              packageid: pkg.packageid,
                              numParam: pkg.num,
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

  Widget _buildWhyPackageCard(WhyPackageOffer pkg, VoidCallback onTap) {
    const cardBgColor = Color(0xFF9A8BAB);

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
                color: const Color(0xFF8161F2).withValues(alpha: 0.35),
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
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                child: Row(
                  textDirection: TextDirection.rtl,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white,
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
                        child: Padding(
                          padding: const EdgeInsets.all(4.0),
                          child: Image.asset(
                            'assets/images/Wahi.png',
                            width: 36,
                            height: 36,
                            cacheWidth: 100,
                            cacheHeight: 100,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.phone_android_rounded,
                              color: Color(0xFF8161F2),
                              size: 24,
                            ),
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
                            pkg.offerName,
                            style: StarTheme.font(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'باقات كرم - واي',
                            style: StarTheme.font(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: const Color(0xFF8161F2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.4),
                            width: 1.2),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x22000000),
                            blurRadius: 4,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Text(
                        '${pkg.price} ر.ي',
                        style: StarTheme.font(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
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
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 15),
                child: Row(
                  textDirection: TextDirection.rtl,
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildWhyPackageDetailCol(
                      iconWidget: const Icon(Icons.phone_outlined,
                          color: Colors.white, size: 22),
                      text: (pkg.minutes != '-' &&
                              !pkg.minutes.contains('دقيقة'))
                          ? '${pkg.minutes} دقيقة'
                          : pkg.minutes,
                    ),
                    _buildWhyPackageDetailCol(
                      iconWidget: const Icon(Icons.mail_outline_rounded,
                          color: Colors.white, size: 22),
                      text: (pkg.sms != '-' && !pkg.sms.contains('رسالة'))
                          ? '${pkg.sms} رسالة'
                          : pkg.sms,
                    ),
                    _buildWhyPackageDetailCol(
                      iconWidget: const Icon(Icons.language_rounded,
                          color: Colors.white, size: 22),
                      text: pkg.data,
                    ),
                    _buildWhyPackageDetailCol(
                      iconWidget: const Icon(Icons.calendar_month_outlined,
                          color: Colors.white, size: 22),
                      text: pkg.validity,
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

  Widget _buildWhyPackageDetailCol({
    required Widget iconWidget,
    required String text,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 26,
          child: Center(child: iconWidget),
        ),
        const SizedBox(height: 6),
        Text(
          text,
          style: StarTheme.font(
            fontSize: 12.5,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}

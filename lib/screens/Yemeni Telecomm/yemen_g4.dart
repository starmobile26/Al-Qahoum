import 'package:flutter/material.dart';
import 'package:myapp/data/yemen_4g_packages.dart';
import 'package:myapp/screens/Settings/fouri_popup_card.dart';
import 'package:myapp/theme/star_theme.dart';

class YemenG4TabView extends StatelessWidget {
  final String tabName;
  final String phoneNumber;
  final Color primaryColor;
  final TextEditingController amountController;
  final FocusNode amountFocusNode;
  final bool hasQueried;
  final String? queryBalance;
  final String? queryPackagePrice;
  final String? queryExpiry;
  final int animKey;
  final VoidCallback onQueryPressed;
  final void Function({
    required String serviceName,
    required String categoryName,
    required String phone,
    required double amount,
    String? serviceOverride,
    String? offerid,
    String? packageid,
    bool isPackage,
    String? israsid,
  }) onConfirmSheet;
  final void Function(String message) onShowError;
  final VoidCallback onUnfocus;

  const YemenG4TabView({
    super.key,
    required this.tabName,
    required this.phoneNumber,
    required this.primaryColor,
    required this.amountController,
    required this.amountFocusNode,
    required this.hasQueried,
    this.queryBalance,
    this.queryPackagePrice,
    this.queryExpiry,
    this.animKey = 0,
    required this.onQueryPressed,
    required this.onConfirmSheet,
    required this.onShowError,
    required this.onUnfocus,
  });

  @override
  Widget build(BuildContext context) {
    if (tabName == 'رصيد') {
      return _buildBalanceTab(context);
    }
    return _buildPackagesTab(context);
  }

  Widget _buildQueryBanner() {
    return TweenAnimationBuilder<double>(
      key: ValueKey('yem4g_banner_${queryBalance}_$queryExpiry'),
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      builder: (context, val, child) {
        return Opacity(
          opacity: val.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, -10 * (1 - val)),
            child: child,
          ),
        );
      },
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              Color(0xFF0E6CA0),
              Color(0xFF074366),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(32),
          border: Border.all(
            color: Colors.white,
            width: 1.5,
          ),
          boxShadow: const [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 8,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'الرصيد المتبقي',
                    style: StarTheme.font(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    queryBalance ?? '--',
                    style: StarTheme.font(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            Container(
              height: 38,
              width: 1.0,
              color: Colors.white.withValues(alpha: 0.3),
            ),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'قيمة الباقة',
                    style: StarTheme.font(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    queryPackagePrice ?? '--',
                    style: StarTheme.font(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            Container(
              height: 38,
              width: 1.0,
              color: Colors.white.withValues(alpha: 0.3),
            ),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'تاريخ الانتهاء',
                    style: StarTheme.font(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    queryExpiry ?? '--',
                    style: StarTheme.font(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPackagesTab(BuildContext context) {
    final cleanPhone = phoneNumber.replaceAll(RegExp(r'[^0-9]'), '');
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
                  key: const ValueKey('yem4g_packages_controls_visible'),
                  child: Column(
                    children: [
                      if (hasQueried) ...[
                        _buildQueryBanner(),
                        const SizedBox(height: 8),
                      ],
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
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
                            const SizedBox(height: 8),
                            Container(
                              height: 46,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF5F5F5),
                                border: Border(bottom: BorderSide(color: primaryColor, width: 2)),
                              ),
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              child: Row(
                                children: [
                                  Icon(Icons.monetization_on_outlined, color: primaryColor, size: 22),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextField(
                                      controller: amountController,
                                      focusNode: amountFocusNode,
                                      keyboardType: TextInputType.number,
                                      textAlign: TextAlign.right,
                                      onEditingComplete: onUnfocus,
                                      onSubmitted: (_) => onUnfocus(),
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
                                      if (amountController.text.isNotEmpty) {
                                        amountController.clear();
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

                      const SizedBox(height: 10),

                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 42,
                              child: FilledButton(
                                onPressed: () {
                                  onUnfocus();
                                  final phone = phoneNumber.trim();
                                  if (phone.isEmpty) {
                                    onShowError('يرجى إدخال رقم الهاتف أولاً.');
                                    return;
                                  }
                                  if (amountController.text.isEmpty) {
                                    onShowError('يرجى إدخال المبلغ أولاً.');
                                    return;
                                  }
                                  final cleanAmount = amountController.text.replaceAll(RegExp(r'[^0-9.]'), '');
                                  final numAmount = double.tryParse(cleanAmount) ?? 0.0;
                                  if (numAmount <= 0) {
                                    onShowError('المبلغ المطلوب غير صالح لإتمام العملية.');
                                    return;
                                  }
                                  onConfirmSheet(
                                    serviceName: 'يمن 4G',
                                    categoryName: 'باقة يمن 4G',
                                    phone: phone,
                                    amount: numAmount,
                                    serviceOverride: 'yem4g',
                                    isPackage: true,
                                  );
                                },
                                style: FilledButton.styleFrom(
                                  backgroundColor: primaryColor,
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
                              height: 42,
                              child: OutlinedButton(
                                onPressed: onQueryPressed,
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(color: primaryColor, width: 1.5),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                child: Text(
                                  'استعلام',
                                  style: StarTheme.font(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: primaryColor,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 8),

                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: getDynamicYemen4GOffers().length,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          childAspectRatio: 0.72,
                        ),
                        itemBuilder: (_, i) {
                          final pkg = getDynamicYemen4GOffers()[i];
                          return FouriPopUpCard(
                            key: ValueKey('yem4g_offer_${animKey}_$i'),
                            index: i,
                            child: GestureDetector(
                              onTap: () {
                                onUnfocus();
                                amountController.text = '${pkg.price}';
                                final phone = phoneNumber.trim();
                                if (phone.isEmpty) {
                                  onShowError('يرجى إدخال رقم الهاتف أولاً.');
                                  return;
                                }
                                onConfirmSheet(
                                  serviceName: 'يمن 4G',
                                  categoryName: pkg.offerName,
                                  phone: phone,
                                  amount: pkg.price.toDouble(),
                                  serviceOverride: 'yem4g',
                                  offerid: pkg.offerId,
                                  packageid: pkg.offerId,
                                  isPackage: true,
                                );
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
                                        padding: const EdgeInsets.symmetric(vertical: 8),
                                        decoration: BoxDecoration(
                                          color: primaryColor,
                                          borderRadius: const BorderRadius.vertical(top: Radius.circular(13.5)),
                                        ),
                                        child: Column(
                                          children: [
                                            Row(
                                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                                              children: const [
                                                Text(
                                                  '==',
                                                  style: TextStyle(
                                                    color: Colors.white70,
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                                Text(
                                                  'باقة',
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                                Icon(Icons.wifi, color: Colors.white70, size: 12),
                                              ],
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              pkg.data,
                                              style: StarTheme.font(
                                                fontSize: 18,
                                                fontWeight: FontWeight.w900,
                                                color: Colors.white,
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
                                          fontWeight: FontWeight.w900,
                                          color: Colors.grey[800],
                                        ),
                                      ),
                                      Text(
                                        '${pkg.price} ريال',
                                        style: StarTheme.font(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w900,
                                          color: primaryColor,
                                        ),
                                      ),
                                      const Spacer(),
                                      Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.symmetric(vertical: 4),
                                        decoration: const BoxDecoration(
                                          color: Color(0xFFA9DAF8),
                                          borderRadius: BorderRadius.vertical(bottom: Radius.circular(13.5)),
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          'صلاحية ${pkg.validity}',
                                          style: StarTheme.font(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: primaryColor,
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
                    ],
                  ),
                )
              : const SizedBox.shrink(
                  key: ValueKey('yem4g_packages_controls_hidden'),
                ),
        ),
      ),
    );
  }

  Widget _buildBalanceTab(BuildContext context) {
    final cleanPhone = phoneNumber.replaceAll(RegExp(r'[^0-9]'), '');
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
                  key: const ValueKey('yem4g_balance_controls_visible'),
                  child: Column(
                    children: [
                      if (hasQueried) ...[
                        _buildQueryBanner(),
                        const SizedBox(height: 12),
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
                                border: Border(bottom: BorderSide(color: primaryColor, width: 2)),
                              ),
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              child: Row(
                                children: [
                                  Icon(Icons.monetization_on_outlined, color: primaryColor, size: 22),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextField(
                                      controller: amountController,
                                      focusNode: amountFocusNode,
                                      keyboardType: TextInputType.number,
                                      textAlign: TextAlign.right,
                                      onEditingComplete: onUnfocus,
                                      onSubmitted: (_) => onUnfocus(),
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
                                      if (amountController.text.isNotEmpty) {
                                        amountController.clear();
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

                      const SizedBox(height: 14),

                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 44,
                              child: FilledButton(
                                onPressed: () {
                                  onUnfocus();
                                  final phone = phoneNumber.trim();
                                  if (phone.isEmpty) {
                                    onShowError('يرجى إدخال رقم الهاتف أولاً.');
                                    return;
                                  }
                                  if (amountController.text.isEmpty) {
                                    onShowError('يرجى إدخال المبلغ أولاً.');
                                    return;
                                  }
                                  final cleanAmount = amountController.text.replaceAll(RegExp(r'[^0-9.]'), '');
                                  final numAmount = double.tryParse(cleanAmount) ?? 0.0;
                                  if (numAmount <= 0) {
                                    onShowError('المبلغ المطلوب غير صالح لإتمام العملية.');
                                    return;
                                  }
                                  onConfirmSheet(
                                    serviceName: 'يمن 4G',
                                    categoryName: 'رصيد',
                                    phone: phone,
                                    amount: numAmount,
                                    serviceOverride: 'yem4g',
                                    israsid: '1',
                                    isPackage: false,
                                  );
                                },
                                style: FilledButton.styleFrom(
                                  backgroundColor: primaryColor,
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
                                onPressed: onQueryPressed,
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(color: primaryColor, width: 1.5),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                child: Text(
                                  'استعلام',
                                  style: StarTheme.font(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: primaryColor,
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
                  key: ValueKey('yem4g_balance_controls_hidden'),
                ),
        ),
      ),
    );
  }
}

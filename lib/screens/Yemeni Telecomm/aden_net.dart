import 'package:flutter/material.dart';
import 'package:myapp/data/aden_net_packages.dart';
import 'package:myapp/screens/Settings/fouri_popup_card.dart';
import 'package:myapp/theme/star_theme.dart';

class AdenNetTabView extends StatelessWidget {
  final String tabName;
  final String phoneNumber;
  final Color primaryColor;
  final int animKey;
  final void Function(AdenNetOffer pkg) onPackageSelected;
  final void Function(String message) onShowError;
  final VoidCallback onUnfocus;

  const AdenNetTabView({
    super.key,
    required this.tabName,
    required this.phoneNumber,
    required this.primaryColor,
    this.animKey = 0,
    required this.onPackageSelected,
    required this.onShowError,
    required this.onUnfocus,
  });

  @override
  Widget build(BuildContext context) {
    final cleanPhone = phoneNumber.replaceAll(RegExp(r'[^0-9]'), '');
    final bool isPhoneComplete = cleanPhone.length >= 9 && cleanPhone.startsWith('79');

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
                  key: const ValueKey('aden_net_packages_visible'),
                  child: Column(
                    children: [
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: getDynamicAdenNetOffers().length,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          childAspectRatio: 0.72,
                        ),
                        itemBuilder: (_, i) {
                          final pkg = getDynamicAdenNetOffers()[i];
                          return FouriPopUpCard(
                            key: ValueKey('aden_net_offer_${animKey}_$i'),
                            index: i,
                            child: GestureDetector(
                              onTap: () {
                                onUnfocus();
                                final phone = phoneNumber.trim();
                                if (phone.isEmpty) {
                                  onShowError('يرجى إدخال رقم الهاتف أولاً.');
                                  return;
                                }
                                onPackageSelected(pkg);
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
                                          color: Color(0xFF9DDDE1),
                                          borderRadius: BorderRadius.vertical(bottom: Radius.circular(13.5)),
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          'صلاحية ${pkg.validity}',
                                          style: StarTheme.font(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w900,
                                            color: const Color(0xFF00494E),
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
                  key: ValueKey('aden_net_packages_hidden'),
                ),
        ),
      ),
    );
  }
}

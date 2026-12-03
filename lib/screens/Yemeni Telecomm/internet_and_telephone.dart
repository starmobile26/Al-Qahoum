import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:myapp/data/internet_packages.dart';
import 'package:myapp/theme/star_theme.dart';

class InternetAndTelephoneTabView extends StatefulWidget {
  final String tabName;
  final int selectedTabIndex;
  final String phoneNumber;
  final Color primaryColor;
  final TextEditingController amountController;
  final FocusNode amountFocusNode;
  final bool hasQueriedInternet;
  final String? queryInternetBalance;
  final String? queryInternetPackagePrice;
  final String? queryInternetExpiry;
  final bool hasQueriedLandline;
  final String? queryLandlineAmount;
  final String? queryLandlineDesc;
  final void Function({String? customType}) onQueryPressed;
  final void Function({
    required String serviceName,
    required String categoryName,
    required String phone,
    required double amount,
    String? serviceOverride,
    String? lineType,
  }) onConfirmSheet;
  final void Function(String message) onShowError;
  final VoidCallback onUnfocus;

  const InternetAndTelephoneTabView({
    super.key,
    required this.tabName,
    required this.selectedTabIndex,
    required this.phoneNumber,
    required this.primaryColor,
    required this.amountController,
    required this.amountFocusNode,
    required this.hasQueriedInternet,
    this.queryInternetBalance,
    this.queryInternetPackagePrice,
    this.queryInternetExpiry,
    required this.hasQueriedLandline,
    this.queryLandlineAmount,
    this.queryLandlineDesc,
    required this.onQueryPressed,
    required this.onConfirmSheet,
    required this.onShowError,
    required this.onUnfocus,
  });

  @override
  State<InternetAndTelephoneTabView> createState() =>
      _InternetAndTelephoneTabViewState();
}

class _InternetAndTelephoneTabViewState
    extends State<InternetAndTelephoneTabView> {
  int? _expandedInternetCategoryIndex;

  @override
  Widget build(BuildContext context) {
    if (widget.selectedTabIndex == 1 || widget.tabName == 'الهاتف الثابت') {
      return _buildHatifTab(context);
    }
    return _buildEmenNetTab(context);
  }

  Widget _buildInternetQueryBanner() {
    return TweenAnimationBuilder<double>(
      key: ValueKey(
          'internet_banner_${widget.queryInternetBalance}_${widget.queryInternetExpiry}'),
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
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              Color(0xFF302C81),
              Color(0xFF1E1A5A),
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
                    widget.queryInternetBalance ?? '--',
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
                    widget.queryInternetPackagePrice ?? '--',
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
                    widget.queryInternetExpiry ?? '--',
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

  Widget _buildLandlineQueryBanner() {
    return TweenAnimationBuilder<double>(
      key: ValueKey(
          'landline_banner_${widget.queryLandlineAmount}_${widget.queryLandlineDesc}'),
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
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              Color(0xFFF18312),
              Color(0xFFC56400),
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
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'مبلغ الفاتورة الحالية :',
                style: StarTheme.font(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Colors.white.withValues(alpha: 0.9),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                (widget.queryLandlineAmount != null &&
                        widget.queryLandlineAmount!.trim().isNotEmpty)
                    ? widget.queryLandlineAmount!
                    : '',
                style: StarTheme.font(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmenNetTab(BuildContext context) {
    final cleanPhone = widget.phoneNumber.replaceAll(RegExp(r'[^0-9]'), '');
    final bool isPhoneComplete =
        cleanPhone.length >= 8 && RegExp(r'^0[0-9]').hasMatch(cleanPhone);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 24),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 400),
        reverseDuration: const Duration(milliseconds: 250),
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
                key: const ValueKey('emennet_controls_visible'),
                child: Column(
                  children: [
                    if (widget.hasQueriedInternet) ...[
                      _buildInternetQueryBanner(),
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
                            padding: const EdgeInsets.symmetric(horizontal: 12),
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
                                  serviceName: 'الانترنت الارضي',
                                  categoryName: 'رصيد ADSL',
                                  phone: phone,
                                  amount: numAmount,
                                  serviceOverride: 'adsl',
                                  lineType: 'adsl',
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
                              onPressed: () => widget.onQueryPressed(customType: 'adsl'),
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

                    const SizedBox(height: 18),

                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: getDynamicInternetPackageCategories().length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, catIdx) {
                        final cat = getDynamicInternetPackageCategories()[catIdx];
                        final bool isExpanded =
                            _expandedInternetCategoryIndex == catIdx;

                        return Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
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
                                    if (_expandedInternetCategoryIndex ==
                                        catIdx) {
                                      _expandedInternetCategoryIndex = null;
                                    } else {
                                      _expandedInternetCategoryIndex = catIdx;
                                    }
                                  });
                                },
                                borderRadius: BorderRadius.circular(14),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 14),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.speed_rounded,
                                            color: widget.primaryColor,
                                            size: 20,
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            'باقات سرعة ${cat.title}',
                                            style: StarTheme.font(
                                              fontSize: 14,
                                              fontWeight: FontWeight.bold,
                                              color: widget.primaryColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                      Icon(
                                        isExpanded
                                            ? Icons.keyboard_arrow_up_rounded
                                            : Icons.keyboard_arrow_down_rounded,
                                        color: widget.primaryColor,
                                        size: 22,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (isExpanded)
                                Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: GridView.builder(
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    itemCount: cat.items.length,
                                    gridDelegate:
                                        const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 3,
                                      crossAxisSpacing: 10,
                                      mainAxisSpacing: 10,
                                      childAspectRatio: 0.72,
                                    ),
                                    itemBuilder: (_, i) {
                                      final item = cat.items[i];
                                      return GestureDetector(
                                        onTap: () {
                                          widget.onUnfocus();
                                          setState(() {
                                            widget.amountController.text =
                                                '${item.price}';
                                          });
                                          HapticFeedback.lightImpact();
                                        },
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(16),
                                            border: Border.all(
                                                color: Colors.white,
                                                width: 2.5),
                                            boxShadow: const [
                                              BoxShadow(
                                                color: Color(0x18000000),
                                                blurRadius: 7,
                                                offset: Offset(0, 3),
                                              ),
                                            ],
                                          ),
                                          child: ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(13.5),
                                            child: Column(
                                              children: [
                                                Container(
                                                  width: double.infinity,
                                                  padding: const EdgeInsets
                                                      .symmetric(vertical: 8),
                                                  decoration: BoxDecoration(
                                                    color: widget.primaryColor,
                                                    borderRadius:
                                                        const BorderRadius
                                                            .vertical(
                                                            top: Radius
                                                                .circular(13.5)),
                                                  ),
                                                  child: Column(
                                                    children: [
                                                      Row(
                                                        mainAxisAlignment:
                                                            MainAxisAlignment
                                                                .spaceAround,
                                                        children: const [
                                                          Text(
                                                            '==',
                                                            style: TextStyle(
                                                              color: Colors
                                                                  .white70,
                                                              fontSize: 10,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                            ),
                                                          ),
                                                          Text(
                                                            'باقة',
                                                            style: TextStyle(
                                                              color: Colors.white,
                                                              fontSize: 11,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                            ),
                                                          ),
                                                          Icon(Icons.wifi,
                                                              color: Colors
                                                                  .white70,
                                                              size: 12),
                                                        ],
                                                      ),
                                                      const SizedBox(height: 2),
                                                      Text(
                                                        item.name,
                                                        style: StarTheme.font(
                                                          fontSize: 18,
                                                          fontWeight:
                                                              FontWeight.w900,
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
                                                  '${item.price} ريال',
                                                  style: StarTheme.font(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w900,
                                                    color: widget.primaryColor,
                                                  ),
                                                ),
                                                const Spacer(),
                                                Container(
                                                  width: double.infinity,
                                                  padding: const EdgeInsets
                                                      .symmetric(vertical: 4),
                                                  decoration:
                                                      const BoxDecoration(
                                                    color: Color(0xFFC6CCE6),
                                                    borderRadius:
                                                        BorderRadius.vertical(
                                                            bottom:
                                                                Radius.circular(
                                                                    13.5)),
                                                  ),
                                                  alignment: Alignment.center,
                                                  child: Text(
                                                    'صلاحية شهر',
                                                    style: StarTheme.font(
                                                      fontSize: 10,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color: Color(0xFF302C81),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              )
            : const SizedBox.shrink(
                key: ValueKey('emennet_controls_hidden'),
              ),
      ),
    );
  }

  Widget _buildHatifTab(BuildContext context) {
    final cleanPhone = widget.phoneNumber.replaceAll(RegExp(r'[^0-9]'), '');
    final bool isPhoneComplete =
        cleanPhone.length >= 8 && RegExp(r'^0[0-9]').hasMatch(cleanPhone);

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
                  key: const ValueKey('hatif_controls_visible'),
                  child: Column(
                    children: [
                      if (widget.hasQueriedLandline) ...[
                        _buildLandlineQueryBanner(),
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
                                border: const Border(
                                    bottom: BorderSide(
                                        color: Color(0xFFF18312), width: 2)),
                              ),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              child: Row(
                                children: [
                                  const Icon(Icons.monetization_on_outlined,
                                      color: Color(0xFFF18312), size: 22),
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
                                    serviceName: 'الهاتف الثابت',
                                    categoryName: 'فاتورة الهاتف الثابت',
                                    phone: phone,
                                    amount: numAmount,
                                    serviceOverride: 'post',
                                    lineType: 'line',
                                  );
                                },
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFFF18312),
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
                                onPressed: () => widget.onQueryPressed(customType: 'line'),
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(
                                      color: Color(0xFFF18312), width: 1.5),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                child: Text(
                                  'استعلام',
                                  style: StarTheme.font(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFFF18312),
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
                  key: ValueKey('hatif_controls_hidden'),
                ),
        ),
      ),
    );
  }
}

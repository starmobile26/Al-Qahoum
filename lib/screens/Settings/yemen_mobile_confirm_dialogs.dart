import 'package:flutter/material.dart';
import 'package:myapp/theme/star_theme.dart';

class YemenMobilePackageActionSheet extends StatefulWidget {
  final String packageName;
  final double packagePrice;
  final String? currentPhoneBalance;
  final double? solfaAmount;
  final VoidCallback onActivateFromBalance;
  final void Function(bool includeSolfa) onPayAndActivate;
  final VoidCallback onCancel;

  const YemenMobilePackageActionSheet({
    super.key,
    required this.packageName,
    required this.packagePrice,
    this.currentPhoneBalance,
    this.solfaAmount,
    required this.onActivateFromBalance,
    required this.onPayAndActivate,
    required this.onCancel,
  });

  @override
  State<YemenMobilePackageActionSheet> createState() =>
      _YemenMobilePackageActionSheetState();
}

class _YemenMobilePackageActionSheetState
    extends State<YemenMobilePackageActionSheet> {
  late bool _includeSolfa;

  @override
  void initState() {
    super.initState();
    _includeSolfa = (widget.solfaAmount ?? 0) > 0;
  }

  @override
  Widget build(BuildContext context) {
    const primaryMaroon = Color(0xFFB20443);
    const primaryDark = Color(0xFF880232);
    const actionBlue = Color(0xFF0284C7);
    final netAfterTax = widget.packagePrice * (1.0 - 0.174);
    final solfaVal = widget.solfaAmount ?? 0.0;
    final priceText = widget.packagePrice == widget.packagePrice.roundToDouble()
        ? widget.packagePrice.toStringAsFixed(0)
        : widget.packagePrice.toStringAsFixed(2);
    final solfaText = solfaVal == solfaVal.roundToDouble()
        ? solfaVal.toStringAsFixed(0)
        : solfaVal.toStringAsFixed(1);
    final balanceText = (widget.currentPhoneBalance != null &&
            widget.currentPhoneBalance!.trim().isNotEmpty)
        ? widget.currentPhoneBalance!.trim()
        : '--';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        top: false,
        child: Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // ترويسة بنفس لون التطبيق الأساسي مع اسم الباقة
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [primaryMaroon, primaryDark],
                      begin: Alignment.centerRight,
                      end: Alignment.centerLeft,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.inventory_2_rounded,
                          color: Colors.white,
                          size: 19,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          widget.packageName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: StarTheme.font(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: widget.onCancel,
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                  child: Column(
                    children: [
                      // إظهار خيار السلفة فقط إذا كان على الرقم سلفة
                      if (solfaVal > 0) ...[
                        InkWell(
                          onTap: () =>
                              setState(() => _includeSolfa = !_includeSolfa),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFFBEB),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: const Color(0xFFFDE68A), width: 1),
                            ),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: Checkbox(
                                    value: _includeSolfa,
                                    activeColor: primaryMaroon,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    onChanged: (val) => setState(
                                        () => _includeSolfa = val ?? false),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'تسديد مبلغ السلفة',
                                    style: StarTheme.font(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFFB45309),
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                        color: const Color(0xFFFCD34D)),
                                  ),
                                  child: Text(
                                    '$solfaText ريال',
                                    style: StarTheme.font(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFFB45309),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],

                      // بطاقة سعر الباقة والتفاصيل
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'سعر الباقة:',
                                  style: StarTheme.font(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.black87,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Container(
                                  constraints:
                                      const BoxConstraints(minWidth: 100),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(9),
                                    border: Border.all(
                                        color: primaryMaroon.withValues(
                                            alpha: 0.35),
                                        width: 1.2),
                                  ),
                                  child: Text(
                                    priceText,
                                    textAlign: TextAlign.center,
                                    style: StarTheme.font(
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w900,
                                      color: primaryMaroon,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'ريال',
                                  style: StarTheme.font(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.black87,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            const Divider(height: 1, color: Color(0xFFE2E8F0)),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    children: [
                                      Text(
                                        'الصافي بعد الضريبة',
                                        style: StarTheme.font(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: const Color(0xFF64748B),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${netAfterTax.toStringAsFixed(2)} ر.ي',
                                        style: StarTheme.font(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.black87,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 1,
                                  height: 28,
                                  color: const Color(0xFFE2E8F0),
                                ),
                                Expanded(
                                  child: Column(
                                    children: [
                                      Text(
                                        'رصيد الرقم الحالي',
                                        style: StarTheme.font(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: const Color(0xFF64748B),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        balanceText,
                                        style: StarTheme.font(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                          color: actionBlue,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // أزرار الإجراء
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 14),
                  child: Column(
                    children: [
                      Material(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          onTap: widget.onActivateFromBalance,
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 13),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border:
                                  Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                const Align(
                                  alignment: Alignment.centerRight,
                                  child: Icon(
                                    Icons.payments_outlined,
                                    color: Color(0xFF334155),
                                    size: 22,
                                  ),
                                ),
                                Text(
                                  'تفعيل من الرصيد',
                                  style: StarTheme.font(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                    color: actionBlue,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Material(
                        color: primaryMaroon,
                        borderRadius: BorderRadius.circular(12),
                        elevation: 2,
                        shadowColor: primaryMaroon.withValues(alpha: 0.3),
                        child: InkWell(
                          onTap: () => widget.onPayAndActivate(_includeSolfa),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 14),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                const Align(
                                  alignment: Alignment.centerRight,
                                  child: Icon(
                                    Icons.check_circle,
                                    color: Color(0xFF4ADE80),
                                    size: 24,
                                  ),
                                ),
                                Text(
                                  'تسديد + تفعيل',
                                  style: StarTheme.font(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

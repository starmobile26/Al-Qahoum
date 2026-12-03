import 'package:flutter/material.dart';
import 'package:myapp/theme/star_theme.dart';
import 'package:myapp/utils/arabic_amount_words.dart';

class RechargePaymentConfirmSheet extends StatelessWidget {
  final Color accentColor;
  final String amount;
  final String serviceName;
  final String categoryName;
  final String phone;
  final double? solfaAmount;
  final String? rateDisplay;
  final double? finalCalculatedAmount;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  const RechargePaymentConfirmSheet({
    super.key,
    required this.accentColor,
    required this.amount,
    required this.serviceName,
    required this.categoryName,
    required this.phone,
    this.solfaAmount,
    this.rateDisplay,
    this.finalCalculatedAmount,
    required this.onCancel,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    final baseAmount = double.tryParse(amount) ?? 0.0;
    final solfaVal = solfaAmount ?? 0.0;
    final effectiveBase = finalCalculatedAmount ?? baseAmount;
    final totalAmount = effectiveBase + solfaVal;
    const Color effectiveColor = Color(0xFFA91919);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom.clamp(0.0, 20.0)),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 42),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 58, 20, 22),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'تأكيد مدفوعات',
                        style: StarTheme.font(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: StarTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                        decoration: BoxDecoration(
                          color: effectiveColor,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: effectiveColor.withValues(alpha: 0.2),
                              blurRadius: 12,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Text(
                              'المبلغ الاجمالي',
                              style: StarTheme.font(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Colors.white.withValues(alpha: 0.9),
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              '${totalAmount == totalAmount.roundToDouble() ? totalAmount.toStringAsFixed(0) : totalAmount.toStringAsFixed(2)} ر.ي',
                              textAlign: TextAlign.center,
                              style: StarTheme.font(
                                fontSize: 28,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              arabicYemeniRiyalAmountWords(totalAmount),
                              textAlign: TextAlign.center,
                              style: StarTheme.font(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Colors.white.withValues(alpha: 0.92),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F6FA),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          children: [
                            _buildRow('الخدمة', serviceName),
                            const Divider(height: 1),
                            _buildRow('الصنف', categoryName),
                            if (rateDisplay != null && rateDisplay!.isNotEmpty) ...[
                              const Divider(height: 1),
                              _buildRow('النسبة', rateDisplay!, emphasized: true),
                            ],
                            if (solfaVal > 0) ...[
                              const Divider(height: 1),
                              _buildRow('السلفة', '${solfaVal == solfaVal.roundToDouble() ? solfaVal.toStringAsFixed(0) : solfaVal.toStringAsFixed(2)} ر.ي', emphasized: true),
                            ],
                            const Divider(height: 1),
                            _buildRow('رقم الهاتف', phone),
                            const Divider(height: 1),
                            _buildRow(
                              'المبلغ الاجمالي',
                              '${totalAmount == totalAmount.roundToDouble() ? totalAmount.toStringAsFixed(0) : totalAmount.toStringAsFixed(2)} ر.ي',
                              emphasized: true,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 54,
                              child: TextButton(
                                onPressed: onCancel,
                                style: TextButton.styleFrom(
                                  backgroundColor: const Color(0xFFF3F6FA),
                                  foregroundColor: StarTheme.textMuted,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                child: Text(
                                  'إغلاق',
                                  style: StarTheme.font(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: SizedBox(
                              height: 54,
                              child: FilledButton(
                                onPressed: onConfirm,
                                style: FilledButton.styleFrom(
                                  backgroundColor: effectiveColor,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                child: Text(
                                  'تأكيد',
                                  style: StarTheme.font(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: 0,
                child: Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: effectiveColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 7),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x18000000),
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: Colors.white,
                    size: 42,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRow(String label, String value, {bool emphasized = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: StarTheme.font(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: StarTheme.textMuted,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 3,
            child: Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.left,
              style: StarTheme.font(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: emphasized ? accentColor : StarTheme.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:myapp/theme/star_theme.dart';
import 'package:myapp/utils/arabic_amount_words.dart';

class RechargePaymentSuccessSheet extends StatelessWidget {
  final Color accentColor;
  final String transId;
  final String serviceName;
  final String categoryName;
  final String phone;
  final String amount;
  final String? phoneLabel;
  final bool hideCategory;
  final String? amountLabel;
  final String successTitle;
  final VoidCallback onClose;

  const RechargePaymentSuccessSheet({
    super.key,
    required this.accentColor,
    required this.transId,
    required this.serviceName,
    required this.categoryName,
    required this.phone,
    required this.amount,
    this.phoneLabel,
    this.hideCategory = false,
    this.amountLabel,
    this.successTitle = 'تم التسديد بنجاح',
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final hour = now.hour % 12 == 0 ? 12 : now.hour % 12;
    final minute = now.minute.toString().padLeft(2, '0');
    final period = now.hour < 12 ? 'ص' : 'م';
    final dateStr =
        '${now.day}/${now.month}/${now.year} - $hour:$minute $period';
    final numAmount = double.tryParse(amount) ?? 0.0;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding:
              EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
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
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(32)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset(
                        'photo/5.png',
                        width: 160,
                        height: 48,
                        fit: BoxFit.contain,
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE7F6EE),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Text(
                          successTitle,
                          style: StarTheme.font(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: const Color(0xFF16834A),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 16),
                        decoration: BoxDecoration(
                          color: accentColor,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: accentColor.withValues(alpha: 0.2),
                              blurRadius: 12,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Text(
                              'المبلغ المسدد',
                              style: StarTheme.font(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Colors.white.withValues(alpha: 0.9),
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              '$amount ر.ي',
                              textAlign: TextAlign.center,
                              style: StarTheme.font(
                                fontSize: 28,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              arabicYemeniRiyalAmountWords(numAmount),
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
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F6FA),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          children: [
                            _buildRow('رقم العملية', transId),
                            const Divider(height: 1),
                            _buildRow('تاريخ العملية', dateStr),
                            const Divider(height: 1),
                            _buildRow('الخدمة', serviceName),
                            if (!hideCategory &&
                                categoryName.trim().isNotEmpty) ...[
                              const Divider(height: 1),
                              _buildRow('الصنف', categoryName),
                            ],
                            const Divider(height: 1),
                            _buildRow(phoneLabel ?? 'رقم الهاتف', phone),
                            const Divider(height: 1),
                            _buildRow(
                                amountLabel ?? 'المبلغ الاجمالي', '$amount ر.ي',
                                emphasized: true),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton(
                          onPressed: onClose,
                          style: FilledButton.styleFrom(
                            backgroundColor: accentColor,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: Text(
                            'تم',
                            style: StarTheme.font(
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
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
                    color: const Color(0xFF16834A),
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

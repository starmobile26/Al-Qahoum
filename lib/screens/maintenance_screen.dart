import 'package:flutter/material.dart';
import 'package:myapp/theme/star_theme.dart';

class MaintenanceScreen extends StatelessWidget {
  final String message;

  const MaintenanceScreen({
    super.key,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: const Color(0xFFF8FAFC),
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          gradient: StarTheme.cardGradient,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color:
                                  StarTheme.primaryBerry.withValues(alpha: 0.35),
                              blurRadius: 24,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.engineering_rounded,
                            color: Colors.white,
                            size: 58,
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 6),
                        decoration: BoxDecoration(
                          color: StarTheme.primaryBerry.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color:
                                StarTheme.primaryBerry.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Text(
                          'صيانة مجدولة للنظام',
                          style: StarTheme.font(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w900,
                            color: StarTheme.primaryBerry,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'التطبيق في وضع الصيانة حالياً',
                        textAlign: TextAlign.center,
                        style: StarTheme.font(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: StarTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          message.trim().isNotEmpty
                              ? message
                              : 'نجري حالياً بعض التحديثات وأعمال الصيانة لتحسين جودة الخدمة. سنعود للعمل خلال وقت قصير، شكراً لتفهمكم.',
                          textAlign: TextAlign.center,
                          style: StarTheme.font(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: StarTheme.textMuted,
                            height: 1.65,
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.access_time_filled_rounded,
                              color: StarTheme.primaryBerry,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'سيفتح التطبيق تلقائياً فور انتهاء الصيانة',
                                textAlign: TextAlign.center,
                                style: StarTheme.font(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: StarTheme.textDark,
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
          ),
        ),
      ),
    );
  }
}

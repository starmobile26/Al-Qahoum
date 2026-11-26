import 'package:flutter/material.dart';
import '../theme/star_theme.dart';

class AboutUsScreen extends StatelessWidget {
  const AboutUsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0.5,
          centerTitle: true,
          title: Text(
            'من نحن',
            style: StarTheme.font(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: StarTheme.textDark,
            ),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_forward_ios_rounded, size: 20),
            color: StarTheme.textDark,
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(22, 26, 22, 32),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                  border: Border.all(
                    color: const Color(0xFFEDF2F7),
                    width: 1.2,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'حول',
                      style: StarTheme.font(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: StarTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'هو تطبيق إلكتروني مبتكر يوفر لك حلاً مالياً آمناً وسهل الاستخدام، مما يتيح لك إجراء المعاملات المالية بكل راحة وسرعة. سواء كنت ترغب في تحويل الأموال، دفع الفواتير، شحن الرصيد، أو التسوق، توفر لك محفظة القحوم للسداد الإلكتروني تجربة سلسة وآمنة. بفضل تقنيات الأمان المتقدمة والتصميم البسيط، يمكنك إدارة أموالك بثقة وسهولة من أي مكان وفي أي وقت.',
                      style: StarTheme.font(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF334155),
                        height: 1.85,
                      ),
                      textAlign: TextAlign.justify,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: StarTheme.primaryLighter,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: StarTheme.primaryBerry.withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.verified_user_rounded,
                      size: 20,
                      color: StarTheme.primaryBerry,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'تطبيق القحوم للسداد الإلكتروني - تجربة مالية موثوقة',
                      style: StarTheme.font(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: StarTheme.primaryBerry,
                      ),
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
}


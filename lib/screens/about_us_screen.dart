import 'package:flutter/material.dart';
import '../services/app_config_service.dart';
import '../theme/star_theme.dart';

class AboutUsScreen extends StatelessWidget {
  const AboutUsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const version = AppConfigService.currentAppVersion;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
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
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: StarTheme.primaryLighter,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.info_outline_rounded,
                      color: StarTheme.primaryBerry,
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'حول',
                          style: StarTheme.font(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: StarTheme.textDark,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'تطبيق وفاق للسداد الإلكتروني',
                          style: StarTheme.font(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: StarTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Divider(height: 24, color: Color(0xFFE9EDF2)),
              Text(
                'هو تطبيق إلكترونــــــــي مبتكر يوفر لك حـــلاً مالياً آمناً وسهــــل الاستخدام، مما يتيح لك إجراء المعاملات المالية بكل راحــــــــــة وسرعة. سواء كنت ترغب في تحويل الأموال، دفــــــع الفواتيــر شحن الرصيد، يوفر لك تطبيق وفاق للسداد الإلكتروني تجربة سلسة وآمنة. بفضـــــل تقنيات الأمــــــان المتقدمــة والتصميم البسيط، يمكنك إدارة أموالك بثقة وسهولة من أي مكان وفي أي وقت.',
                style: StarTheme.font(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF334155),
                  height: 1.55,
                ),
                textAlign: TextAlign.right,
              ),
              const SizedBox(height: 20),
              const Divider(height: 1, color: Color(0xFFE9EDF2)),
              const SizedBox(height: 16),
              Center(
                child: Text(
                  'الإصدار $version',
                  textAlign: TextAlign.center,
                  style: StarTheme.font(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: StarTheme.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

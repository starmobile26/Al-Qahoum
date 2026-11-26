import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/app_config_service.dart';
import '../theme/star_theme.dart';

class AboutAppScreen extends StatelessWidget {
  const AboutAppScreen({super.key});

  static const String _companyName = 'ستار تك';
  static const String _companyPhone = '770326828';
  static const String _aboutText =
      'نحن في شركة ستار تك نبتكر حلولاً برمجية وأنظمة مالية ذكية صُممت بعناية لتمنحك تجربة دفع وسداد سلسة، آمنة وموثوقة، مع التزامنا التام بأعلى معايير الحماية والتطور المستمر.';

  Future<void> _makePhoneCall(BuildContext context) async {
    final uri = Uri.parse('tel:$_companyPhone');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        Clipboard.setData(const ClipboardData(text: _companyPhone));
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('تم نسخ رقم الهاتف بنجاح: $_companyPhone'),
              backgroundColor: StarTheme.primaryBerry,
            ),
          );
        }
      }
    } catch (_) {
      Clipboard.setData(const ClipboardData(text: _companyPhone));
    }
  }

  @override
  Widget build(BuildContext context) {
    const version = AppConfigService.currentAppVersion;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFFBFBFB),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          systemOverlayStyle: const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.dark,
            statusBarBrightness: Brightness.light,
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: StarTheme.textDark, size: 19),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            'عن التطبيق',
            style: StarTheme.font(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              color: StarTheme.textDark,
            ),
          ),
        ),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - 32,
                  ),
                  child: IntrinsicHeight(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const SizedBox(height: 20),

                        Container(
                          width: 104,
                          height: 104,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.04),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                            border: Border.all(
                              color: const Color(0xFFF1F5F9),
                              width: 1.5,
                            ),
                          ),
                          child: Center(
                            child: ClipOval(
                              child: Image.asset(
                                'assets/images/236.png',
                                width: 72,
                                height: 72,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => const Icon(
                                  Icons.business_rounded,
                                  size: 40,
                                  color: StarTheme.primaryBerry,
                                ),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 18),

                        Text(
                          _companyName,
                          style: StarTheme.font(
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                            color: StarTheme.textDark,
                            letterSpacing: 0.2,
                          ),
                        ),

                        const SizedBox(height: 6),

                        Text(
                          'حلول برمجية وأنظمة مالية رقمية',
                          style: StarTheme.font(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF94A3B8),
                          ),
                        ),

                        const SizedBox(height: 28),

                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 22, vertical: 20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: const Color(0xFFF1F5F9),
                              width: 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.02),
                                blurRadius: 14,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Text(
                            _aboutText,
                            textAlign: TextAlign.center,
                            style: StarTheme.font(
                              fontSize: 13.5,
                              height: 1.85,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF475569),
                            ),
                          ),
                        ),

                        const SizedBox(height: 20),

                        InkWell(
                          onTap: () => _makePhoneCall(context),
                          borderRadius: BorderRadius.circular(18),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 18, vertical: 14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: const Color(0xFFE2E8F0),
                                width: 1.0,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.02),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: StarTheme.primaryBerry
                                        .withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.phone_in_talk_rounded,
                                    color: StarTheme.primaryBerry,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'رقم التواصل وخدمة العملاء',
                                      style: StarTheme.font(
                                        fontSize: 11.5,
                                        color: const Color(0xFF64748B),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _companyPhone,
                                      textDirection: TextDirection.ltr,
                                      style: StarTheme.font(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w900,
                                        color: StarTheme.primaryBerry,
                                        letterSpacing: 0.6,
                                      ),
                                    ),
                                  ],
                                ),
                                const Spacer(),
                                const Icon(
                                  Icons.chevron_left_rounded,
                                  color: Color(0xFFCBD5E1),
                                  size: 20,
                                ),
                              ],
                            ),
                          ),
                        ),

                        const Spacer(),
                        const SizedBox(height: 24),

                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'الإصدار $version',
                            textDirection: TextDirection.rtl,
                            style: StarTheme.font(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF94A3B8),
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

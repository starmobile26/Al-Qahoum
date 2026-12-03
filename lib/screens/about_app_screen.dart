import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/star_theme.dart';

class AboutAppScreen extends StatelessWidget {
  const AboutAppScreen({super.key});

  static const String _companyPhone = '770326828';
  static const String _aboutText =
      'نبتكر حلولاً برمجية وأنظمة مالية ذكية صُممت بعناية لتمنحك تجربة دفع وسداد سلسة، آمنة وموثوقة، مع التزامنا التــــــام بأعلى معايير الحماية والتطور المستمر.';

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
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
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
            'مطور التطبيق',
            style: StarTheme.font(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              color: StarTheme.textDark,
            ),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                Center(
                  child: Image.asset(
                    'assets/images/236.png',
                    width: 148,
                    height: 148,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.business_rounded,
                      size: 104,
                      color: StarTheme.primaryBerry,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  _aboutText,
                  textAlign: TextAlign.right,
                  style: StarTheme.font(
                    fontSize: 14.5,
                    height: 1.55,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF334155),
                  ),
                ),
                const SizedBox(height: 20),
                const Divider(height: 1, color: Color(0xFFE9EDF2)),
                const SizedBox(height: 14),
                InkWell(
                  onTap: () => _makePhoneCall(context),
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      textDirection: TextDirection.rtl,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: StarTheme.primaryLighter,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.phone_in_talk_rounded,
                            color: StarTheme.primaryBerry,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'خدمة العملاء',
                                style: StarTheme.font(
                                  fontSize: 12,
                                  color: StarTheme.textMuted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _companyPhone,
                                textDirection: TextDirection.ltr,
                                style: StarTheme.font(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                  color: StarTheme.primaryBerry,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_left_rounded,
                          textDirection: TextDirection.ltr,
                          color: Color(0xFFCBD5E1),
                          size: 20,
                        ),
                      ],
                    ),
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

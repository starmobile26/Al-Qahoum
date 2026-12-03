import 'package:flutter/material.dart';
import 'package:myapp/services/app_config_service.dart';
import 'package:myapp/theme/star_theme.dart';
import 'package:url_launcher/url_launcher.dart';

class ForceUpdateScreen extends StatelessWidget {
  final AppUpdateResult updateInfo;
  final VoidCallback? onClose;

  const ForceUpdateScreen({
    super.key,
    required this.updateInfo,
    this.onClose,
  });

  Future<void> _openStore(BuildContext context) async {
    final urlStr = updateInfo.playStoreUrl.trim();
    if (urlStr.isEmpty) return;

    try {
      final uri = Uri.parse(urlStr);
      final canOpen = await canLaunchUrl(uri);
      if (canOpen) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        await launchUrl(uri);
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'تعذر فتح الرابط تلقائياً. يرجى زيارة متجر التطبيقات وتحديث التطبيق.',
              style: StarTheme.font(),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !updateInfo.isForceUpdate,
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: const Color(0xFFF8FAFC),
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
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
                            color: StarTheme.primaryBerry.withValues(alpha: 0.35),
                            blurRadius: 24,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.system_update_rounded,
                          color: Colors.white,
                          size: 58,
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),

                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      decoration: BoxDecoration(
                        color: StarTheme.primaryBerry.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: StarTheme.primaryBerry.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Text(
                        'الإصدار الجديد: v${updateInfo.latestVersion}',
                        style: StarTheme.font(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w900,
                          color: StarTheme.primaryBerry,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),

                    Text(
                      updateInfo.title.isNotEmpty
                          ? updateInfo.title
                          : 'تحديث جديد متوفر للتطبيق',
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
                        updateInfo.message.isNotEmpty
                            ? updateInfo.message
                            : 'لقد تم إطلاق نسخة جديدة ومحدثة من التطبيق تتضمن تحسينات هامة وسرعة أعلى. يرجى التحديث الآن لمواصلة الاستخدام بأمان.',
                        textAlign: TextAlign.center,
                        style: StarTheme.font(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: StarTheme.textMuted,
                          height: 1.6,
                        ),
                      ),
                    ),
                    const SizedBox(height: 36),

                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: FilledButton(
                        onPressed: () => _openStore(context),
                        style: FilledButton.styleFrom(
                          backgroundColor: StarTheme.primaryBerry,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                          elevation: 3,
                          shadowColor: StarTheme.primaryBerry.withValues(alpha: 0.4),
                        ),
                        child: Text(
                          'تحديث التطبيق الآن',
                          style: StarTheme.font(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),

                    if (!updateInfo.isForceUpdate) ...[
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: OutlinedButton(
                          onPressed:
                              onClose ?? () => Navigator.maybePop(context),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xFFCBD5E1)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: Text(
                            'إغلاق',
                            style: StarTheme.font(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: StarTheme.textDark,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}


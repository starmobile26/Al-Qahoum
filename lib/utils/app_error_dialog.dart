import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:myapp/theme/star_theme.dart';

class AppErrorDialog {
  AppErrorDialog._();

  static bool _isShowing = false;

  static String _arabicMessage(String message) {
    final cleaned =
        message.trim().replaceFirst(RegExp(r'^(Exception|Error):\s*'), '');
    if (cleaned.isEmpty) return 'حدث خطأ غير متوقع. يرجى المحاولة مرة أخرى.';
    if (RegExp(r'[\u0600-\u06FF]').hasMatch(cleaned)) return cleaned;

    final normalized = cleaned.toLowerCase();
    if (normalized.contains('socketexception') ||
        normalized.contains('failed host lookup') ||
        normalized.contains('network') ||
        normalized.contains('internet') ||
        normalized.contains('connection refused') ||
        normalized.contains('xmlhttprequest')) {
      return 'تعذر الاتصال بالخادم. تحقق من اتصال الإنترنت وحاول مجدداً.';
    }
    if (normalized.contains('timeout') ||
        normalized.contains('timed out') ||
        normalized.contains('deadline-exceeded')) {
      return 'انتهت مهلة الاتصال. حاول مرة أخرى.';
    }
    if (normalized.contains('permission-denied') ||
        normalized.contains('unauthorized') ||
        normalized.contains('forbidden')) {
      return 'ليست لديك صلاحية لتنفيذ هذه العملية.';
    }
    if (normalized.contains('not found') ||
        normalized.contains('not-found') ||
        normalized.contains('does not exist') ||
        normalized.contains('no data')) {
      return 'لم يتم العثور على البيانات. تحقق من الرقم وحاول مرة أخرى.';
    }
    if (normalized.contains('expired')) {
      return 'انتهت صلاحية البطاقة أو الاشتراك.';
    }
    if (normalized.contains('balance') || normalized.contains('insufficient')) {
      return 'رصيدك الحالي لا يكفي لإتمام العملية.';
    }
    if (normalized.contains('invalid') ||
        normalized.contains('incorrect') ||
        normalized.contains('wrong-password') ||
        normalized.contains('invalid-credential')) {
      return 'البيانات المدخلة غير صحيحة. يرجى التحقق والمحاولة مجدداً.';
    }
    if (normalized.contains('too many requests') ||
        normalized.contains('too-many-requests')) {
      return 'تجاوزت عدد المحاولات المسموح بها. حاول لاحقاً.';
    }
    return 'حدث خطأ غير متوقع. يرجى المحاولة مرة أخرى.';
  }

  static void show(BuildContext context, String message) {
    if (!context.mounted || _isShowing) return;
    _isShowing = true;
    final localizedMessage = _arabicMessage(message);

    showGeneralDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: false,
      barrierLabel: 'خطأ',
      barrierColor: const Color(0x99000000),
      transitionDuration: const Duration(milliseconds: 440),
      pageBuilder: (dialogContext, _, __) => Directionality(
        textDirection: TextDirection.rtl,
        child: Dialog(
          backgroundColor: Colors.white,
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Lottie.asset(
                    'photo/error.json',
                    width: 165,
                    height: 165,
                    fit: BoxFit.contain,
                    repeat: false,
                  ),
                  const SizedBox(height: 0),
                  Transform.translate(
                    offset: const Offset(0, -6),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 110),
                      child: SingleChildScrollView(
                        child: Text(
                          localizedMessage,
                          textAlign: TextAlign.center,
                          style: StarTheme.font(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                            height: 1.45,
                            color: const Color(0xFF3B3740),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton(
                      onPressed: () =>
                          Navigator.of(dialogContext, rootNavigator: true)
                              .pop(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFD52D2D),
                        foregroundColor: Colors.white,
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        'موافق',
                        style: StarTheme.font(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final entrance = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        final scale = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutBack,
          reverseCurve: Curves.easeInBack,
        );
        return FadeTransition(
          opacity: entrance,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.08),
              end: Offset.zero,
            ).animate(entrance),
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.92, end: 1).animate(scale),
              child: child,
            ),
          ),
        );
      },
    ).whenComplete(() => _isShowing = false);
  }
}

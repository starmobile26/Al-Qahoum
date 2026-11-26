import 'package:flutter/material.dart';
import '../theme/star_theme.dart';

class AppToast {
  AppToast._();

  static void show(
    BuildContext context,
    String message, {
    bool isError = false,
    Duration duration = const Duration(seconds: 3),
  }) {
    if (!context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();

    messenger.showSnackBar(
      SnackBar(
        elevation: 6,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        padding: EdgeInsets.zero,
        backgroundColor: Colors.transparent,
        duration: duration,
        content: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isError
                  ? const Color(0xFFE11D48).withValues(alpha: 0.3)
                  : const Color(0xFFE2E8F0),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  height: 3,
                  width: double.infinity,
                  color: isError
                      ? const Color(0xFFE11D48)
                      : StarTheme.primaryBerry,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 12),
                  child: Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: (isError
                                  ? const Color(0xFFE11D48)
                                  : const Color(0xFF059669))
                              .withValues(alpha: 0.12),
                        ),
                        child: Icon(
                          isError
                              ? Icons.close_rounded
                              : Icons.check_rounded,
                          color: isError
                              ? const Color(0xFFE11D48)
                              : const Color(0xFF059669),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),

                      Expanded(
                        child: Text(
                          message,
                          textAlign: TextAlign.right,
                          style: StarTheme.font(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: StarTheme.textDark,
                            height: 1.4,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),

                      InkWell(
                        onTap: () {
                          messenger.hideCurrentSnackBar();
                        },
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          child: Text(
                            'إغلاق',
                            style: StarTheme.font(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFFE11D48),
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

  static void showError(BuildContext context, String message) {
    show(context, message, isError: true);
  }

  static void showSuccess(BuildContext context, String message) {
    show(context, message, isError: false);
  }
}


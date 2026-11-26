import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:myapp/utils/app_navigator.dart';

class AppLoadingOverlay {
  AppLoadingOverlay._();

  static OverlayEntry? _currentEntry;
  static Timer? _safetyTimer;

  static bool get isShowing => _currentEntry != null;

  static void show(
    BuildContext context, {
    String message = 'جاري المعالجة...',
  }) {
    hide(); // إغلاق أي منبثق سابق

    OverlayState? overlayState;
    if (context.mounted) {
      overlayState = Overlay.maybeOf(context, rootOverlay: true);
    }
    overlayState ??= rootNavigatorKey.currentState?.overlay;

    if (overlayState == null) return;

    final entry = OverlayEntry(
      builder: (overlayContext) => _LoadingOverlayContent(message: message),
    );

    _currentEntry = entry;
    overlayState.insert(entry);

    _safetyTimer = Timer(const Duration(seconds: 60), () {
      hide();
    });
  }

  static void hide([BuildContext? context]) {
    _safetyTimer?.cancel();
    _safetyTimer = null;

    if (_currentEntry != null) {
      try {
        _currentEntry?.remove();
      } catch (_) {}
      _currentEntry = null;
    }
  }
}

class _LoadingOverlayContent extends StatefulWidget {
  final String? message;

  const _LoadingOverlayContent({this.message});

  @override
  State<_LoadingOverlayContent> createState() => _LoadingOverlayContentState();
}

class _LoadingOverlayContentState extends State<_LoadingOverlayContent>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late final Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    )..forward();

    _fadeAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: FadeTransition(
        opacity: _fadeAnim,
        child: Stack(
          alignment: Alignment.center,
          children: [
            ModalBarrier(
              color: Colors.black.withValues(alpha: 0.25),
              dismissible: false,
            ),

            Center(
              child: Lottie.asset(
                'photo/Loading Lottie animation.json',
                width: 120,
                height: 120,
                fit: BoxFit.contain,
                repeat: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

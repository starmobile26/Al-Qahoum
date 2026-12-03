import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:myapp/utils/app_navigator.dart';

class _LoadingBackBlocker with WidgetsBindingObserver {
  @override
  Future<bool> didPopRoute() async {
    return AppLoadingOverlay.isShowing;
  }
}

class AppLoadingOverlay {
  AppLoadingOverlay._();

  static OverlayEntry? _currentEntry;
  static Timer? _safetyTimer;
  static _LoadingBackBlocker? _backBlocker;
  static final ValueNotifier<bool> isShowingNotifier = ValueNotifier<bool>(false);

  static bool get isShowing => _currentEntry != null;

  static Widget wrapPopScope({
    required Widget child,
    bool Function()? extraBlocked,
  }) {
    return ValueListenableBuilder<bool>(
      valueListenable: isShowingNotifier,
      builder: (context, isShowing, c) {
        final blocked = isShowing || (extraBlocked?.call() ?? false);
        return PopScope(
          canPop: !blocked,
          child: c!,
        );
      },
      child: child,
    );
  }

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

    _backBlocker ??= _LoadingBackBlocker();
    WidgetsBinding.instance.addObserver(_backBlocker!);

    final entry = OverlayEntry(
      builder: (overlayContext) => _LoadingOverlayContent(message: message),
    );

    _currentEntry = entry;
    isShowingNotifier.value = true;
    overlayState.insert(entry);

    _safetyTimer = Timer(const Duration(seconds: 60), () {
      hide();
    });
  }

  static void hide([BuildContext? context]) {
    _safetyTimer?.cancel();
    _safetyTimer = null;
    isShowingNotifier.value = false;

    if (_backBlocker != null) {
      WidgetsBinding.instance.removeObserver(_backBlocker!);
    }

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

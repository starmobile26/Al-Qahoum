import 'dart:async';
import 'package:flutter/material.dart';
import 'package:myapp/theme/star_theme.dart';

class SolfaFloatingAlert extends StatefulWidget {
  final bool hasSolfa;
  final String? solfaAmount;
  final VoidCallback onDismiss;

  const SolfaFloatingAlert({
    super.key,
    required this.hasSolfa,
    this.solfaAmount,
    required this.onDismiss,
  });

  @override
  State<SolfaFloatingAlert> createState() => _SolfaFloatingAlertState();
}

class _SolfaFloatingAlertState extends State<SolfaFloatingAlert>
    with TickerProviderStateMixin {
  late AnimationController _introController;
  late Animation<double> _emojiScale;
  late Animation<double> _textExpand;

  late AnimationController _exitController;
  late Animation<double> _exitOpacity;
  late Animation<double> _exitScale;
  late Animation<Offset> _exitSlide;

  Timer? _holdTimer;

  @override
  void initState() {
    super.initState();

    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _emojiScale = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.0, 0.45, curve: Curves.easeOutBack),
    );

    _textExpand = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0.40, 1.0, curve: Curves.easeOutCubic),
    );

    _exitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );

    _exitOpacity = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _exitController, curve: Curves.easeInOut),
    );

    _exitScale = Tween<double>(begin: 1.0, end: 0.85).animate(
      CurvedAnimation(parent: _exitController, curve: Curves.easeInOut),
    );

    _exitSlide = Tween<Offset>(
      begin: Offset.zero,
      end: const Offset(0, -0.3),
    ).animate(
      CurvedAnimation(parent: _exitController, curve: Curves.easeInOut),
    );

    _exitController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onDismiss();
      }
    });

    _introController.forward().then((_) {
      if (!mounted) return;
      _holdTimer = Timer(const Duration(seconds: 3), () {
        if (mounted) {
          _exitController.forward();
        }
      });
    });
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _introController.dispose();
    _exitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasSolfa = widget.hasSolfa;
    final solfaAmount = widget.solfaAmount;

    return SlideTransition(
      position: _exitSlide,
      child: FadeTransition(
        opacity: _exitOpacity,
        child: ScaleTransition(
          scale: _exitScale,
          child: Material(
            color: Colors.transparent,
            elevation: 8,
            shadowColor: Colors.black38,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              height: 58,
              decoration: BoxDecoration(
                color: const Color(0xFF546E7A),
                borderRadius: BorderRadius.circular(14),
              ),
              child: AnimatedBuilder(
                animation: _introController,
                builder: (context, _) {
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    textDirection: TextDirection.rtl,
                    children: [
                      ScaleTransition(
                        scale: _emojiScale,
                        child: Container(
                          width: 58,
                          height: 58,
                          decoration: const BoxDecoration(
                            color: Color(0xFF627D8B),
                            borderRadius: BorderRadius.only(
                              topRight: Radius.circular(14),
                              bottomRight: Radius.circular(14),
                            ),
                          ),
                          child: Center(
                            child: Icon(
                              hasSolfa
                                  ? Icons.sentiment_dissatisfied_rounded
                                  : Icons.sentiment_satisfied_alt_rounded,
                              color: Colors.white,
                              size: 34,
                            ),
                          ),
                        ),
                      ),
                      ClipRect(
                        child: Align(
                          alignment: Alignment.centerRight,
                          widthFactor: _textExpand.value.clamp(0.0, 1.0),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Text(
                                  hasSolfa
                                      ? (solfaAmount != null && solfaAmount.isNotEmpty
                                          ? 'الرقم متسلف: $solfaAmount ريال'
                                          : 'الرقم متسلف')
                                      : 'الرقم غير متسلف',
                                  style: StarTheme.font(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                    height: 1.1,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'dart:math';
import 'package:flutter/material.dart';
import 'package:myapp/theme/star_theme.dart';

class DistinctiveWaitingIndicator extends StatefulWidget {
  final Color? color;
  final double size;
  final int barCount;

  const DistinctiveWaitingIndicator({
    super.key,
    this.color,
    this.size = 32.0,
    this.barCount = 5,
  });

  @override
  State<DistinctiveWaitingIndicator> createState() =>
      _DistinctiveWaitingIndicatorState();
}

class _DistinctiveWaitingIndicatorState
    extends State<DistinctiveWaitingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final baseColor = widget.color ?? StarTheme.primaryBerry;
    final lighterColor = Color.lerp(baseColor, Colors.white, 0.38) ?? baseColor;
    final totalBars = widget.barCount.clamp(3, 7);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final double t = _controller.value * 2 * pi;

        return Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: List.generate(totalBars, (index) {
            final double phase = (index / totalBars) * 2 * pi;
            final double rawSin = sin(t - phase);
            final double waveVal = (rawSin + 1.0) / 2.0;
            final double curveVal = Curves.easeInOutCubic.transform(waveVal);

            final double minHeight = widget.size * 0.26;
            final double maxHeight = widget.size;
            final double barHeight =
                minHeight + (curveVal * (maxHeight - minHeight));

            final double barWidth =
                (widget.size * 0.13).clamp(3.0, 9.0).toDouble();
            final double spacing =
                (widget.size * 0.08).clamp(2.0, 5.0).toDouble();

            final double opacity = 0.40 + (curveVal * 0.60);

            return Container(
              margin: EdgeInsets.symmetric(horizontal: spacing),
              width: barWidth,
              height: barHeight,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(barWidth * 0.6),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    lighterColor.withValues(alpha: opacity),
                    baseColor.withValues(alpha: opacity),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: baseColor.withValues(alpha: 0.30 * curveVal),
                    blurRadius: widget.size * 0.22,
                    spreadRadius: widget.size * 0.02,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
            );
          }),
        );
      },
    );
  }
}

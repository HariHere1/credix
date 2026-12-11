import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../theme/app_colors.dart';

/// Animated circular gauge replicating Magic UI's "Animated Circular Progress Bar".
class CircularProgressGauge extends StatelessWidget {
  final int value; // 0..max
  final int max;
  final double size;
  final Color? primary;
  final Color? secondary;
  final Color? labelColor;
  final Color? secondaryTextColor;

  const CircularProgressGauge({
    super.key,
    required this.value,
    this.max = 100,
    this.size = 140,
    this.primary,
    this.secondary,
    this.labelColor,
    this.secondaryTextColor,
  });

  @override
  Widget build(BuildContext context) {
    final pct = (value / max).clamp(0.0, 1.0);
    return TweenAnimationBuilder<double>(
      duration: Duration(milliseconds: 1000),
      curve: Curves.easeOutCubic,
      tween: Tween(begin: 0, end: pct),
      builder: (context, animated, _) {
        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size(size, size),
                painter: _GaugePainter(
                  value: animated,
                  primary: primary ?? AppColors.accent,
                  secondary: secondary ?? AppColors.surfaceVariant,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${(animated * 100).round()}%',
                    style: TextStyle(
                      fontFamily: 'DMSans',
                      color: labelColor ?? AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'of target',
                    style: TextStyle(
                      color: secondaryTextColor ?? AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _GaugePainter extends CustomPainter {
  final double value;
  final Color primary;
  final Color secondary;

  const _GaugePainter({required this.value, required this.primary, required this.secondary});

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 8.0;
    final rect = Offset(stroke / 2, stroke / 2) & Size(size.width - stroke, size.height - stroke);

    // Use the configured track color so the ring stays visible on light cards.
    canvas.drawArc(
      rect,
      0,
      2 * math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = secondary,
    );

    // Foreground arc starting at the top
    canvas.drawArc(
      rect,
      -math.pi / 2,
      value * 2 * math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = primary,
    );
  }

  @override
  bool shouldRepaint(covariant _GaugePainter oldDelegate) =>
      oldDelegate.value != value || oldDelegate.primary != primary;
}

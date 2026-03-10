import 'dart:math' as math;
import 'package:flutter/material.dart';

/// A custom-painted red budget ring indicating percentage used (0..100).
class BudgetRing extends StatelessWidget {
  final double percentage; // 0-100

  const BudgetRing({super.key, required this.percentage});

  @override
  Widget build(BuildContext context) {
    final capped = percentage.clamp(0, 100);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: capped.toDouble()),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeInOut,
      builder: (context, value, child) {
        return CustomPaint(
          painter: _BudgetRingPainter(percentage: value),
        );
      },
    );
  }
}

class _BudgetRingPainter extends CustomPainter {
  final double percentage; // 0..100
  static const double strokeWidth = 12.0;

  _BudgetRingPainter({required this.percentage});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = math.min(size.width, size.height) / 2 - strokeWidth / 2;

    final backgroundPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = Colors.red.withOpacity(0.15)
      ..strokeCap = StrokeCap.round;

    final foregroundPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = Colors.red
      ..strokeCap = StrokeCap.round;

    // Draw full background ring
    canvas.drawCircle(center, radius, backgroundPaint);

    // Sweep angle for percentage (cap at 100)
    final capped = percentage.clamp(0, 100);
    final sweepRadians = (capped / 100.0) * 2 * math.pi;

    // Start angle at -90 degrees (top) so it fills clockwise from top
    const startAngle = -math.pi / 2;

    final arcRect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(
      arcRect,
      startAngle,
      sweepRadians,
      false,
      foregroundPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _BudgetRingPainter oldDelegate) {
    return oldDelegate.percentage != percentage;
  }
}

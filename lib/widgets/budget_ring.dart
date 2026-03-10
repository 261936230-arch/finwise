import 'dart:math' as math;

import 'package:flutter/material.dart';

class BudgetRing extends StatelessWidget {
  final double usedBudget;
  final double totalBudget;

  const BudgetRing({
    super.key,
    required this.usedBudget,
    required this.totalBudget,
  });

  @override
  Widget build(BuildContext context) {
    final double progress = (totalBudget <= 0)
        ? 0.0
        : (usedBudget / totalBudget).clamp(0.0, 1.0);
    
    final int percentage = (progress * 100).toInt();
    Color ringColor;
    if (percentage < 50) {
      ringColor = Colors.green;
    } else if (percentage < 80) {
      ringColor = Colors.orange;
    } else {
      ringColor = Colors.red;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        double maxWidth = constraints.maxWidth;
        double maxHeight = constraints.maxHeight;

        double normalizedWidth = maxWidth.isFinite && maxWidth > 0 ? maxWidth : double.infinity;
        double normalizedHeight = maxHeight.isFinite && maxHeight > 0 ? maxHeight : double.infinity;
        double candidateSize = math.min(normalizedWidth, normalizedHeight);
        final double ringSize = candidateSize.isFinite ? candidateSize : 70;

        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: ringSize,
              width: ringSize,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: progress),
                duration: const Duration(milliseconds: 800),
                curve: Curves.easeInOut,
                builder: (context, value, _) {
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      CircularProgressIndicator(
                        value: 1.0,
                        strokeWidth: 8,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.grey.shade800),
                      ),
                      CircularProgressIndicator(
                        value: value,
                        strokeWidth: 8,
                        strokeCap: StrokeCap.round,
                        valueColor: AlwaysStoppedAnimation<Color>(ringColor),
                        backgroundColor: Colors.transparent,
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '$percentage%',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'budget used',
              style: TextStyle(
                color: Colors.grey[400],
                fontSize: 10,
              ),
            ),
          ],
        );
      },
    );
  }
}

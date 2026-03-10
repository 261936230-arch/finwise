import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'rings/budget_ring.dart' as ring;

/// Compact widget showing monthly budget usage summary.
///
/// Displays a red ring indicating percentage used, and right-side text
/// with Used, Left, and percentage of monthly budget.
class SpendingSummaryWidget extends StatelessWidget {
  final double totalBudget;
  final double monthlySpent;
  final int percentage; // 0..100
  final String currency;

  const SpendingSummaryWidget({
    super.key,
    required this.totalBudget,
    required this.monthlySpent,
    required this.percentage,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final NumberFormat fmt = NumberFormat('#,##0');
    final left = (totalBudget - monthlySpent).clamp(0.0, double.infinity);
    final progress = totalBudget <= 0 ? 0.0 : (monthlySpent / totalBudget).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          AnimatedOpacity(
            duration: const Duration(milliseconds: 250),
            opacity: 1.0,
            child: SizedBox(
              height: 70,
              width: 70,
              child: ring.BudgetRing(percentage: (progress * 100)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Used: $currency ${fmt.format(monthlySpent.round())}', style: const TextStyle(color: Colors.white, fontSize: 12)),
                const SizedBox(height: 4),
                Text('Left: $currency ${fmt.format(left.round())}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 4),
                Text('$percentage% of monthly budget used', style: const TextStyle(color: Colors.white54, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

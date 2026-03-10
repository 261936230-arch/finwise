import 'package:flutter/material.dart';
import '../theme.dart';

// Re-using the icon and color logic from the analytics screen.
// In a larger app, these would be moved to a shared utility file.
const categoryColors = [
  Color(0xFFF377B4), // pink
  Color(0xFFFFA15A), // orange
  Color(0xFF82EBF0), // cyan
  Color(0xFF9F85FF), // purple
  Color(0xFF2CF77A), // green
  Color(0xFFFFD700), // gold
  Color(0xFF7FFFD4), // aquamarine
];

IconData _getCategoryIcon(String category) {
  switch (category.toLowerCase()) {
    case 'food':
      return Icons.restaurant;
    case 'groceries':
      return Icons.shopping_basket;
    case 'transport':
      return Icons.directions_car;
    case 'entertainment':
      return Icons.movie;
    case 'dining out':
      return Icons.local_dining;
    case 'income':
      return Icons.attach_money;
    case 'utilities':
      return Icons.power_settings_new;
    case 'shopping':
      return Icons.shopping_bag;
    default:
      return Icons.receipt_long;
  }
}

class ExpenseDetailScreen extends StatelessWidget {
  final List<Map<String, dynamic>> expenseTransactions;

  const ExpenseDetailScreen({super.key, required this.expenseTransactions});

  @override
  Widget build(BuildContext context) {
    // Create a map to assign a consistent color to each category
    final categoryColorMap = <String, Color>{};
    int colorIndex = 0;
    for (final tx in expenseTransactions) {
      final category = (tx['category'] as String?) ?? 'Other';
      if (!categoryColorMap.containsKey(category)) {
        categoryColorMap[category] = categoryColors[colorIndex % categoryColors.length];
        colorIndex++;
      }
    }

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1C1C1C),
        elevation: 0,
        title: const Text('Expense Details', style: TextStyle(fontWeight: FontWeight.w600)),
      ),
      body: expenseTransactions.isEmpty
          ? const Center(
              child: Text(
                'No expenses recorded for this period.',
                style: TextStyle(color: Colors.white54, fontSize: 16),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16.0),
              itemCount: expenseTransactions.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final tx = expenseTransactions[index];
                final category = (tx['category'] as String?) ?? 'Other';
                final amount = (tx['amount'] as num).toDouble().abs();
                final date = (tx['date'] as String?) ?? 'No Date';
                final color = categoryColorMap[category] ?? Colors.grey;

                return _ExpenseListItem(
                  category: category,
                  amount: amount,
                  date: date,
                  color: color,
                );
              },
            ),
    );
  }
}

class _ExpenseListItem extends StatelessWidget {
  final String category;
  final double amount;
  final String date;
  final Color color;

  const _ExpenseListItem({
    required this.category,
    required this.amount,
    required this.date,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1C),
        borderRadius: BorderRadius.circular(appRadiusSm),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(_getCategoryIcon(category), color: color, size: 22),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  date,
                  style: const TextStyle(color: Colors.white54, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            '- PKR ${amount.toStringAsFixed(0)}',
            style: const TextStyle(
              color: Colors.redAccent,
              fontWeight: FontWeight.w600,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }
}

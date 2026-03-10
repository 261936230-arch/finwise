import 'package:flutter_test/flutter_test.dart';
import 'package:finwise_app/screens/analytics_screen.dart';

void main() {
  group('aggregateByCategory', () {
    test('computes income, expenses and per-category totals', () {
      final txs = [
        {
          'title': 'Salary',
          'amount': 5000.0,
          'category': 'Income',
          'date': '1 Nov',
        },
        {
          'title': 'Groceries',
          'amount': -1500.0,
          'category': 'Food',
          'date': '2 Nov',
        },
        {
          'title': 'Transport',
          'amount': -500.0,
          'category': 'Transport',
          'date': '3 Nov',
        },
        {
          'title': 'More Groceries',
          'amount': -500.0,
          'category': 'Food',
          'date': '4 Nov',
        },
      ];

      final result = aggregateByCategory(txs);

      expect(result.totalIncome, 5000.0);
      expect(result.totalExpenses, 2500.0);
      expect(result.categorySpending['Food'], 2000.0);
      expect(result.categorySpending['Transport'], 500.0);
    });

    test('handles empty list gracefully', () {
      final result = aggregateByCategory([]);
      expect(result.totalIncome, 0);
      expect(result.totalExpenses, 0);
      expect(result.categorySpending, isEmpty);
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
// Removed unused import to satisfy strict lints

// The function to be tested needs to be accessible.
// In the actual app, this might be in a different file.
// For this test, we'll assume it's accessible.
// If it's private, you'll need to make it public or use a workaround.

// A mock of the function if it were private. For this test, we assume it's public.
List<Map<String, dynamic>> filterTransactionsByTimeframe(
  List<Map<String, dynamic>> transactions,
  int timeframeIndex,
) {
  final now = DateTime.now();

  bool includeTx(DateTime txDate) {
    switch (timeframeIndex) {
      case 0: // This Month
        return txDate.year == now.year && txDate.month == now.month;
      case 1: // Last 6 Months
        final sixMonthsAgo = DateTime(now.year, now.month - 5, 1);
        final start = DateTime(sixMonthsAgo.year, sixMonthsAgo.month);
        final end = DateTime(now.year, now.month + 1, 0);
        return !txDate.isBefore(start) && !txDate.isAfter(end);
      case 2: // This Year
        return txDate.year == now.year;
      default:
        return true;
    }
  }

  return transactions.where((tx) {
    final raw = (tx['date'] as String?) ?? '';
    final parts = raw.split(' '); // e.g. "2 Nov"
    if (parts.length < 2) return true;

    final day = int.tryParse(parts[0]);
    if (day == null) return true;

    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    final monthIndex = months.indexOf(parts[1]);
    if (monthIndex == -1) return true;

    // Support optional year in format "DD Mon YYYY"; fallback to current year.
    final txYear = parts.length >= 3 ? int.tryParse(parts[2]) ?? now.year : now.year;
    final txDate = DateTime(txYear, monthIndex + 1, day);
    return includeTx(txDate);
  }).toList();
}


void main() {
  group('filterTransactionsByTimeframe', () {
    final now = DateTime.now();
    final thisMonthTx = {'date': '${now.day} ${['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'][now.month - 1]}', 'amount': -100.0, 'category': 'Food'};
    final lastMonthTx = {'date': '1 ${['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'][now.month - 2]}', 'amount': -50.0, 'category': 'Groceries'};
    final sevenMonthsAgoTx = {'date': '1 ${['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'][(now.month - 8) % 12]}', 'amount': -200.0, 'category': 'Utilities'};
    final lastYearTx = {'date': '1 Jan ${now.year - 1}', 'amount': -1000.0, 'category': 'Shopping'}; // Explicit previous year for exclusion

    final transactions = [
      thisMonthTx,
      lastMonthTx,
      sevenMonthsAgoTx,
      lastYearTx,
    ];

    test('filters for "This Month"', () {
      final result = filterTransactionsByTimeframe(transactions, 0);
      expect(result.length, 1);
      expect(result.first, thisMonthTx);
    });

    test('filters for "Last 6 Months"', () {
      final result = filterTransactionsByTimeframe(transactions, 1);
      // This will include this month and last month's transactions
      expect(result.length, 2);
      expect(result, contains(thisMonthTx));
      expect(result, contains(lastMonthTx));
    });

    test('filters for "This Year" excludes previous year', () {
      final result = filterTransactionsByTimeframe(transactions, 2);
      expect(result.length, 3);
      expect(result, contains(thisMonthTx));
      expect(result, contains(lastMonthTx));
      expect(result, contains(sevenMonthsAgoTx));
      expect(result, isNot(contains(lastYearTx)));
    });

    test('returns all transactions for unknown index', () {
      final result = filterTransactionsByTimeframe(transactions, 99);
      expect(result.length, transactions.length);
    });
  });
}

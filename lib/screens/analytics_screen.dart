import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../theme.dart';
import 'package:provider/provider.dart';
import '../services/firestore/firestore_service.dart';
import '../services/auth/auth_service.dart';
import '../models/expense_model.dart';
import '../providers/current_user_provider.dart';

class AnalyticsScreen extends StatefulWidget {
  final List<Map<String, dynamic>> transactions;

  const AnalyticsScreen({super.key, required this.transactions});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  int _selectedTimeframeIndex = 0; // 0: This Month, 1: Last 6, 2: This Year
  int _touchedIndex = -1; // For pie chart interaction
  final _firestore = FirestoreService();
  final _auth = AuthService();

  @override
  Widget build(BuildContext context) {
    // Prefer Firestore live expenses if user is logged in
    final provider = context.watch<CurrentUserProvider>();
    final uid = provider.user?.uid ?? _auth.currentUser?.uid;
    return uid == null
        ? _buildAnalyticsScaffold(_filterTransactionsByTimeframe(widget.transactions, _selectedTimeframeIndex))
        : StreamBuilder<List<ExpenseModel>>(
            stream: _firestore.watchExpenses(uid),
            builder: (context, snapshot) {
              final expenses = snapshot.data ?? [];
              final maps = expenses
                  .map((e) => {
                        'amount': -e.amount.abs(),
                        'category': e.category,
                        'dateTime': e.date,
                      })
                  .toList();
              final filtered = _filterByTimeframeDateTime(maps, _selectedTimeframeIndex);
              return _buildAnalyticsScaffold(filtered);
            },
          );
  }

  Widget _buildAnalyticsScaffold(List<Map<String, dynamic>> filtered) {
    // Compute spending by category (expenses only) for the filtered list
    final aggregation = aggregateByCategory(filtered);
    final categorySpending = aggregation.categorySpending;
    final totalExpenses = aggregation.totalExpenses;

    // Sort categories by spending desc
    final sortedCategories = categorySpending.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: const Color(0xFF121212),
        elevation: 0,
        title: const Text('Analytics', style: TextStyle(fontWeight: FontWeight.w600)),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert),
            onPressed: () {},
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildTimeframeSelector(),
            const SizedBox(height: 24),
            const Text('Expense Analytics', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.white)),
            const SizedBox(height: 24),
            _buildExpenseSummaryCard(totalExpenses, filtered),
            const SizedBox(height: 24),
            Text('Spending by Category', style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            if (sortedCategories.isEmpty)
              const _EmptyState(
                icon: Icons.pie_chart_outline,
                message: 'No expenses to show',
                subMessage: 'Transactions will appear here.',
              )
            else
              SizedBox(
                height: 250,
                child: _CategoryPieChart(
                  categorySpending: categorySpending,
                  totalExpenses: totalExpenses,
                  touchedIndex: _touchedIndex,
                  onTouch: (index) {
                    setState(() {
                      _touchedIndex = _touchedIndex == index ? -1 : index;
                    });
                  },
                ),
              ),
            const SizedBox(height: 24),
            Text('Spending Breakdown', style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            if (sortedCategories.isEmpty)
              const _EmptyState(
                icon: Icons.list_alt_outlined,
                message: 'No breakdown available',
                subMessage: 'Add expenses to see a summary.',
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: sortedCategories.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final entry = sortedCategories[index];
                  final percent = totalExpenses > 0 ? (entry.value / totalExpenses) : 0.0;
                  final isSelected = _touchedIndex == index;
                  return _CategoryBreakdownItem(
                    category: entry.key,
                    amount: entry.value,
                    percent: percent,
                    color: categoryColors[index % categoryColors.length],
                    totalExpenses: totalExpenses,
                    isSelected: isSelected,
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeframeSelector() {
    final options = ['This Month', 'Last 6 Months', 'This Year'];
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      children: List.generate(options.length, (index) {
        final isSelected = _selectedTimeframeIndex == index;
        return GestureDetector(
          onTap: () => setState(() => _selectedTimeframeIndex = index),
          child: Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.primaryColor : const Color(0xFF1C1C1C),
              borderRadius: BorderRadius.circular(appRadius),
            ),
            child: Text(
              options[index],
              style: TextStyle(
                color: isSelected ? Colors.black : Colors.white70,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildExpenseSummaryCard(double totalExpenses, List<Map<String, dynamic>> filtered) {
    return _SummaryCard(
      title: 'Total Expenses',
      amount: totalExpenses,
      icon: Icons.arrow_downward,
      color: Colors.redAccent,
    );
  }
}

/// Simple value object so aggregation can be easily tested.
class CategoryAggregationResult {
  final Map<String, double> categorySpending;
  final double totalExpenses;
  final double totalIncome;

  const CategoryAggregationResult({
    required this.categorySpending,
    required this.totalExpenses,
    required this.totalIncome,
  });
}

/// Aggregates transactions into income, expenses, and per-category spending.
CategoryAggregationResult aggregateByCategory(List<Map<String, dynamic>> transactions) {
  final Map<String, double> categorySpending = {};
  double totalExpenses = 0.0;
  double totalIncome = 0.0;

  for (final tx in transactions) {
    final amt = (tx['amount'] as num).toDouble();
    final cat = (tx['category'] as String?) ?? 'Other';
    if (amt < 0) {
      final abs = amt.abs();
      categorySpending[cat] = (categorySpending[cat] ?? 0) + abs;
      totalExpenses += abs;
    } else {
      totalIncome += amt;
    }
  }

  return CategoryAggregationResult(
    categorySpending: categorySpending,
    totalExpenses: totalExpenses,
    totalIncome: totalIncome,
  );
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final double amount;
  final IconData icon;
  final Color color;

  const _SummaryCard({
    required this.title,
    required this.amount,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1C),
        borderRadius: BorderRadius.circular(appRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(color: Colors.white70, fontSize: 14),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'PKR ${amount.toStringAsFixed(0)}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

const categoryColors = [
  Color(0xFFF377B4), // pink
  Color(0xFFFFA15A), // orange
  Color(0xFF82EBF0), // cyan
  Color(0xFF9F85FF), // purple
  Color(0xFF2CF77A), // green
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
      return Icons.receipt;
  }
}

/// Returns a filtered list of transactions based on the selected timeframe index.
/// 0: This Month, 1: Last 6 Months, 2: This Year
List<Map<String, dynamic>> _filterTransactionsByTimeframe(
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
    if (parts.length < 2) return true; // if date is malformed, keep it.

    final day = int.tryParse(parts[0]);
    if (day == null) return true;

    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    final monthIndex = months.indexOf(parts[1]);
    if (monthIndex == -1) return true;

    final txDate = DateTime(now.year, monthIndex + 1, day);
    return includeTx(txDate);
  }).toList();
}

// Variant: filter when we have DateTime directly from Firestore
List<Map<String, dynamic>> _filterByTimeframeDateTime(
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
    final dt = tx['dateTime'] as DateTime?;
    if (dt == null) return false;
    return includeTx(dt.toLocal());
  }).toList();
}

class _CategoryPieChart extends StatelessWidget {
  final Map<String, double> categorySpending;
  final double totalExpenses;
  final int touchedIndex;
  final Function(int) onTouch;

  const _CategoryPieChart({
    required this.categorySpending,
    required this.totalExpenses,
    required this.touchedIndex,
    required this.onTouch,
  });

  @override
  Widget build(BuildContext context) {
    final sorted = categorySpending.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Stack(
      alignment: Alignment.center,
      children: [
        PieChart(
          PieChartData(
            pieTouchData: PieTouchData(
              touchCallback: (FlTouchEvent event, pieTouchResponse) {
                if (!event.isInterestedForInteractions ||
                    pieTouchResponse == null ||
                    pieTouchResponse.touchedSection == null) {
                  return;
                }
                onTouch(pieTouchResponse.touchedSection!.touchedSectionIndex);
              },
            ),
            sectionsSpace: 2,
            centerSpaceRadius: 60,
            startDegreeOffset: -90,
            sections: List.generate(sorted.length, (index) {
              final entry = sorted[index];
              final percent = (entry.value / totalExpenses) * 100;
              final isTouched = index == touchedIndex;
              final radius = isTouched ? 35.0 : 25.0;
              final color = categoryColors[index % categoryColors.length];

              return PieChartSectionData(
                color: color,
                value: percent,
                title: '',
                radius: radius,
                borderSide: isTouched
                    ? BorderSide(color: Colors.white.withOpacity(0.8), width: 4)
                    : BorderSide.none,
              );
            }),
          ),
        ),
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Total Spent',
              style: TextStyle(
                color: Colors.white54,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'PKR ${totalExpenses.toStringAsFixed(0)}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        // Simple legend under the chart
        Positioned(
          bottom: 8,
          left: 16,
          right: 16,
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 4,
            children: List.generate(sorted.length, (index) {
              final entry = sorted[index];
              final percent = (entry.value / totalExpenses) * 100;
              final color = categoryColors[index % categoryColors.length];
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${entry.key} ${(percent).toStringAsFixed(0)}%',
                    style: const TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                ],
              );
            }),
          ),
        ),
      ],
    );
  }
}

class _CategoryBreakdownItem extends StatelessWidget {
  final String category;
  final double amount;
  final double percent;
  final Color color;
  final double totalExpenses;
  final bool isSelected;

  const _CategoryBreakdownItem({
    required this.category,
    required this.amount,
    required this.percent,
    required this.color,
    required this.totalExpenses,
    this.isSelected = false,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isSelected ? color.withOpacity(0.25) : const Color(0xFF1C1C1C),
        borderRadius: BorderRadius.circular(appRadiusSm),
        border: isSelected ? Border.all(color: color, width: 1) : null,
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(_getCategoryIcon(category), color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${(percent * 100).toStringAsFixed(0)}% of total',
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'PKR ${amount.toStringAsFixed(0)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'out of ${totalExpenses.toStringAsFixed(0)}',
                style: const TextStyle(color: Colors.white54, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;
  final String subMessage;

  const _EmptyState({
    required this.icon,
    required this.message,
    required this.subMessage,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 200,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1C),
        borderRadius: BorderRadius.circular(appRadius),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white24, size: 48),
            const SizedBox(height: 16),
            Text(
              message,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white38, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

// --- Helpers and small chart widget ---

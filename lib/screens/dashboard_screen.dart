import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../providers/current_user_provider.dart';
import '../models/category_model.dart';
import 'package:finwise_app/widgets/budget_ring.dart';

import '../models/expense_model.dart';
import '../models/income_model.dart';
import '../services/auth/auth_service.dart';
import '../services/firestore/firestore_service.dart';
import '../services/user_service.dart';
import '../theme.dart';
import 'add_expense_screen.dart';
import 'analytics_screen.dart';
import 'budget_settings_screen.dart';

class DashboardScreen extends StatefulWidget {
  final List<Map<String, dynamic>>? transactions;
  final void Function(Map<String, dynamic>)? onAdd;
  final String userName;

  const DashboardScreen({super.key, this.transactions, this.onAdd, this.userName = 'User'});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _firestoreService = FirestoreService();
  final _authService = AuthService();
  double _monthlyLimit = 50000.00;
  List<ExpenseModel> _latestExpenses = const [];
  final List<Map<String, dynamic>> _internalTransactions = [
    {
      'title': 'Grocery Shopping',
      'amount': -15650.00,
      'date': '2 Nov',
      'category': 'Food'
    },
    {
      'title': 'Salary Deposit',
      'amount': 50000.00,
      'date': '1 Nov',
      'category': 'Income'
    },
    {
      'title': 'Electric Bill',
      'amount': -8999.00,
      'date': '1 Nov',
      'category': 'Utilities'
    },
  ];

  List<Map<String, dynamic>> get _displayTransactions => widget.transactions ?? _internalTransactions;
  String? _userId;
  double _currentSpent = 0;

  @override
  void initState() {
    super.initState();
    _userId = _authService.currentUser?.uid;
    if (_userId != null) {
      _syncBudget();
    }
  }

  Future<void> _syncBudget() async {
    try {
      final budget = await _firestoreService.getBudgetLimit(_userId!);
      setState(() => _monthlyLimit = budget.limit > 0 ? budget.limit : _monthlyLimit);
    } catch (_) {
      // Ignore and keep default limit
    }
  }

  double _spentThisMonth(List<ExpenseModel> expenses) {
    final now = DateTime.now();
    return expenses
        .where((e) => e.date.month == now.month && e.date.year == now.year)
        .fold<double>(0, (sum, e) => sum + e.amount);
  }
  @override
  Widget build(BuildContext context) {
    final userProvider = context.watch<CurrentUserProvider>();
    final currentUser = userProvider.user;
    if (_userId == null) {
      final spent = _displayTransactions.fold<double>(0, (sum, tx) {
        final amount = (tx['amount'] as num).toDouble();
        return amount < 0 ? sum + amount.abs() : sum;
      });
      _currentSpent = spent;
      return _buildDashboardScaffold(context, _displayTransactions, 250000.0);
    }

    // Use nested StreamBuilders for both expenses and incomes
    return StreamBuilder<List<ExpenseModel>>(
      stream: _firestoreService.watchExpenses(_userId!),
      builder: (context, expenseSnapshot) {
        final expenses = expenseSnapshot.data ?? [];
        _latestExpenses = expenses;
        final mappedExpenses = expenses.isEmpty ? _displayTransactions : _mapExpenses(expenses);
        final spent = expenses.isEmpty ? _currentSpent : _spentThisMonth(expenses);
        _currentSpent = spent;

        return StreamBuilder<List<IncomeModel>>(
          stream: _firestoreService.watchIncome(_userId!),
          builder: (context, incomeSnapshot) {
            final incomes = incomeSnapshot.data ?? [];
            final balance = _calculateBalance(incomes, expenses);
            // The balance will now update automatically when either incomes or expenses change
            return _buildDashboardScaffold(context, mappedExpenses, balance, expenses);
          },
        );
      },
    );
  }

  Widget _buildDashboardScaffold(
    BuildContext context,
    List<Map<String, dynamic>> transactions,
    double totalBalance,
    [List<ExpenseModel>? expenses,]
  ) {
    final textTheme = Theme.of(context).textTheme;
    final provider = context.watch<CurrentUserProvider>();
    final user = provider.user;
    final currency = user?.currency ?? 'PKR';
    final weekly = provider.last7Days;
    final today = weekly.length == 7 ? weekly[6] : 0.0;
    final yesterday = weekly.length == 7 ? weekly[5] : 0.0;
    final trend = (today - yesterday) / (yesterday == 0 ? 1 : yesterday);
    final hasTrendData = (today > 0 || yesterday > 0);
    final trendUp = trend > 0;

    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _DashboardTopBar(userName: widget.userName),
              const SizedBox(height: 24),
              _BalanceCardWithChart(
                totalBalance: totalBalance,
                transactions: transactions,
                expenses: expenses ?? [],
              ),
              const SizedBox(height: 16),
              _SpendingInsightsCard(
                usedBudget: provider.monthlySpent,
                totalBudget: user?.monthlyBudget ?? 0.0,
              ),
              const SizedBox(height: 24),
              _FinActionsRow(
                onAddExpense: _handleAddExpense,
                onOpenReports: _openReports,
                onOpenBudgets: _openBudgets,
              ),
              const SizedBox(height: 24),
              Text(
                'Daily Log',
                style: textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              _DailyLogList(transactions: transactions),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _mapExpenses(List<ExpenseModel> expenses) {
    final formatter = DateFormat('d MMM');
    return expenses
        .map(
          (e) => {
            'title': e.note.isNotEmpty ? e.note : e.category,
            'amount': -e.amount,
            'date': formatter.format(e.date),
            'category': e.category,
          },
        )
        .toList();
  }

  double _calculateBalance(List<IncomeModel> incomes, List<ExpenseModel> expenses) {
    if (incomes.isEmpty && expenses.isEmpty) return 250000.0;
    final incomeTotal = incomes.fold<double>(0, (sum, income) => sum + income.amount);
    final expenseTotal = expenses.fold<double>(0, (sum, expense) => sum + expense.amount);
    return incomeTotal - expenseTotal;
  }

  void _handleAddExpense() async {
    final res = await Navigator.push<Map<String, dynamic>?>(
      context,
      MaterialPageRoute(builder: (_) => const AddExpenseScreen()),
    );
    if (res == null) return;
    if (widget.onAdd != null) {
      widget.onAdd!(res);
    } else {
      setState(() => _internalTransactions.insert(0, res));
    }
  }

  void _openReports() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AnalyticsScreen(transactions: _currentTransactionsForUi()),
      ),
    );
  }

  void _openBudgets() async {
    final result = await Navigator.push<double?>(
      context,
      MaterialPageRoute(
        builder: (_) => BudgetSettingsScreen(
          currentMonthlyLimit: _monthlyLimit,
          totalExpenses: _currentSpent,
        ),
      ),
    );
    if (result != null && _userId != null) {
      setState(() => _monthlyLimit = result);
      debugPrint('[Dashboard] Saving budget: userId=$_userId, amount=$result');
      try {
        await UserService.instance.updateBudget(_userId!, result);
        debugPrint('[Dashboard] Budget saved successfully');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Budget updated successfully')),
          );
        }
      } catch (e) {
        debugPrint('[Dashboard] Budget save failed: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to update budget: $e')),
          );
        }
      }
    }
  }

  List<Map<String, dynamic>> _currentTransactionsForUi() {
    if (_latestExpenses.isNotEmpty) {
      return _mapExpenses(_latestExpenses);
    }
    return _displayTransactions;
  }
}

// === Shared helpers & widgets ===

class DailyPoint {
  final int dayIndex; // 0..29
  final double value;
  DailyPoint(this.dayIndex, this.value);
}

List<DailyPoint> buildLast30DaysSeries(List<Map<String, dynamic>> txs) {
  final now = DateTime.now();
  final start = now.subtract(const Duration(days: 29));

  final Map<int, double> dayToValue = {for (var i = 0; i < 30; i++) i: 0.0};

  for (final tx in txs) {
    final amount = (tx['amount'] as num).toDouble();
    if (amount >= 0) continue; // only expenses

    final raw = (tx['date'] ?? '').toString(); // e.g. "2 Nov"
    final parts = raw.split(' ');
    if (parts.length < 2) continue;
    final day = int.tryParse(parts[0]);
    if (day == null) continue;

    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    final mIndex = months.indexOf(parts[1]);
    if (mIndex == -1) continue;

    final dt = DateTime(now.year, mIndex + 1, day);
    if (dt.isBefore(start) || dt.isAfter(now)) continue;

    final offset = dt.difference(start).inDays; // 0..29
    if (offset >= 0 && offset < 30) {
      dayToValue[offset] = (dayToValue[offset] ?? 0) + amount.abs();
    }
  }

  return dayToValue.entries.map((e) => DailyPoint(e.key, e.value)).toList();
}

// Build chart showing current month's expenses day by day
List<DailyPoint> buildCurrentMonthSeries(List<ExpenseModel> expenses) {
  final now = DateTime.now();
  final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
  
  // Initialize all days in current month to 0
  final Map<int, double> dayToValue = {for (var i = 1; i <= daysInMonth; i++) i: 0.0};
  
  // Sum expenses by day for current month
  for (final expense in expenses) {
    if (expense.date.year == now.year && expense.date.month == now.month) {
      final day = expense.date.day;
      dayToValue[day] = (dayToValue[day] ?? 0) + expense.amount;
    }
  }
  
  // Convert to DailyPoint with 0-based index
  return dayToValue.entries.map((e) => DailyPoint(e.key - 1, e.value)).toList();
}

IconData _getCategoryIcon(String category) {
  switch (category.toLowerCase()) {
    case 'food':
      return Icons.restaurant;
    case 'income':
      return Icons.attach_money;
    case 'utilities':
      return Icons.power_settings_new;
    case 'shopping':
      return Icons.shopping_bag;
    case 'transport':
      return Icons.directions_car;
    default:
      return Icons.receipt;
  }
}

class _DashboardTopBar extends StatelessWidget {
  final String userName;

  const _DashboardTopBar({required this.userName});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Welcome back,',
              style: textTheme.bodyMedium?.copyWith(
                color: Colors.white70,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              userName,
              style: textTheme.titleMedium?.copyWith(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.search, color: Colors.white),
              onPressed: () {},
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
            const SizedBox(width: 12),
            IconButton(
              icon: const Icon(Icons.notifications_none, color: Colors.white),
              onPressed: () {},
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
            const SizedBox(width: 12),
            Builder(
              builder: (context) {
                final user = context.watch<CurrentUserProvider>().user;
                final avatarUrl = user?.photoUrl;
                if (avatarUrl != null && avatarUrl.isNotEmpty) {
                  return CircleAvatar(
                    radius: 22,
                    backgroundImage: NetworkImage(avatarUrl),
                  );
                }
                return const CircleAvatar(
                  radius: 22,
                  child: Icon(Icons.person),
                );
              },
            ),
          ],
        ),
      ],
    );
  }
}

class _BalanceCardWithChart extends StatelessWidget {
  final double totalBalance;
  final List<Map<String, dynamic>> transactions;
  final List<ExpenseModel> expenses;

  const _BalanceCardWithChart({
    required this.totalBalance,
    required this.transactions,
    required this.expenses,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final provider = context.watch<CurrentUserProvider>();
    final series = expenses.isNotEmpty 
        ? buildCurrentMonthSeries(expenses)
        : buildLast30DaysSeries(transactions);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF141414),
        borderRadius: BorderRadius.circular(appRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Balance',
            style: textTheme.titleMedium?.copyWith(
              color: Colors.white70,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            provider.formattedBalance,
            style: textTheme.headlineLarge?.copyWith(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 140,
            child: PremiumLineChart(data: series),
          ),
        ],
      ),
    );
  }
}

class PremiumLineChart extends StatelessWidget {
  final List<DailyPoint> data;

  const PremiumLineChart({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty || data.every((p) => p.value == 0)) {
      return const Center(
        child: Text(
          'No expense data this month',
          style: TextStyle(color: Colors.white54, fontSize: 12),
        ),
      );
    }

    final maxY = data.map((e) => e.value).reduce((a, b) => a > b ? a : b);
    final safeMaxY = maxY == 0 ? 1.0 : maxY * 1.1;

    final spots = data
        .map((p) => FlSpot(p.dayIndex.toDouble(), p.value))
        .toList();

    // Get max X based on current day of month for proper scaling
    final now = DateTime.now();
    final maxX = (data.isNotEmpty ? data.map((e) => e.dayIndex).reduce((a, b) => a > b ? a : b) : now.day - 1).toDouble();

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: maxX < 5 ? 5 : maxX, // Ensure minimum width for early days
        minY: 0,
        maxY: safeMaxY,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: safeMaxY / 4,
          getDrawingHorizontalLine: (value) => const FlLine(
            color: Colors.white10,
            strokeWidth: 0.5,
          ),
        ),
        titlesData: const FlTitlesData(
          leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        lineTouchData: const LineTouchData(enabled: false),
        lineBarsData: [
          LineChartBarData(
            isCurved: true,
            curveSmoothness: 0.25,
            barWidth: 2.2,
            spots: spots,
            dotData: const FlDotData(show: false),
            isStrokeCapRound: true,
            gradient: const LinearGradient(
              colors: [Color(0xFF2CF77A), Color(0xFF0A6F3B)],
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xFF2CF77A).withOpacity(0.3),
                  const Color(0xFF0A6F3B).withOpacity(0.0),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FinActionsRow extends StatelessWidget {
  final VoidCallback onAddExpense;
  final VoidCallback onOpenReports;
  final VoidCallback onOpenBudgets;

  const _FinActionsRow({
    required this.onAddExpense,
    required this.onOpenReports,
    required this.onOpenBudgets,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _buildActionItem(
            icon: Icons.add_card_outlined,
            label: 'Add Expense',
            onPressed: onAddExpense,
            isPrimary: true,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildActionItem(
            icon: Icons.analytics_outlined,
            label: 'Reports',
            onPressed: onOpenReports,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildActionItem(
            icon: Icons.account_balance_wallet_outlined,
            label: 'Budgets',
            onPressed: onOpenBudgets,
          ),
        ),
      ],
    );
  }

  Widget _buildActionItem({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    bool isPrimary = false,
  }) {
    final color = isPrimary ? Colors.black : Colors.white;
    final backgroundColor = isPrimary ? AppColors.primaryColor : const Color(0xFF1C1C1C);

    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(appRadiusSm),
      child: Container(
        height: 85,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(appRadiusSm),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 12,
                color: color,
              ),
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _DailyLogList extends StatelessWidget {
  final List<Map<String, dynamic>> transactions;

  const _DailyLogList({required this.transactions});

  @override
  Widget build(BuildContext context) {
    if (transactions.isEmpty) {
      return const Center(
        child: Text(
          'No transactions yet.',
          style: TextStyle(color: Colors.white54),
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: transactions.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final tx = transactions[index];
        final amount = (tx['amount'] as num).toDouble();
        final isNegative = amount < 0;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            color: const Color(0xFF171717),
            borderRadius: BorderRadius.circular(appRadiusSm),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: Colors.white10,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _getCategoryIcon(tx['category']),
                  color: Colors.white70,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tx['title'] ?? '',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      tx['date'] ?? '',
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '${isNegative ? '-' : '+'}PKR ${amount.abs().toStringAsFixed(0)}',
                style: TextStyle(
                  color: isNegative ? Colors.redAccent : AppColors.primaryColor,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
                textAlign: TextAlign.right,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SpendingInsightsCard extends StatelessWidget {
  final double usedBudget;
  final double totalBudget;

  const _SpendingInsightsCard({
    required this.usedBudget,
    required this.totalBudget,
  });

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CurrentUserProvider>();
    final categorySpent = provider.categorySpent;
    final categories = provider.categories;
    final totalSpent = provider.monthlySpent;

    if (categorySpent.isEmpty || totalSpent <= 0) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF141414),
          borderRadius: BorderRadius.circular(appRadius),
        ),
        child: const Text('No expense insights yet', style: TextStyle(color: Colors.white54)),
      );
    }

    final entries = categorySpent.entries
        .where((entry) => entry.value > 0)
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topEntries = entries.take(3).toList();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 1,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF141414),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Spending Insights',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                for (final entry in topEntries) ...[
                  _CategoryInsightRow(
                    name: _resolveCategory(categories, entry.key).name,
                    percent: entry.value / totalSpent,
                    color: _resolveCategory(categories, entry.key).color,
                  ),
                  const SizedBox(height: 14),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _CategoryInsightRow extends StatelessWidget {
  final String name;
  final double percent;
  final Color color;

  const _CategoryInsightRow({
    required this.name,
    required this.percent,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final displayPercent = (percent * 100).clamp(0, 100).toStringAsFixed(0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(name, style: const TextStyle(color: Colors.white)),
            Text('$displayPercent%', style: const TextStyle(color: Colors.white)),
          ],
        ),
        const SizedBox(height: 6),
        LinearProgressIndicator(
          value: percent.clamp(0.0, 1.0),
          backgroundColor: Colors.white12,
          color: color,
          minHeight: 6,
        ),
      ],
    );
  }
}

// Below Budget Ring: Category breakdown (top-level so Dashboard can call it)
Widget _categoryBreakdown(BuildContext context) {
  final provider = context.watch<CurrentUserProvider>();
  final Map<String, double> data = provider.categorySpent;
  final List<CategoryModel> categories = provider.categories;
  if (data.isEmpty) {
    return const SizedBox.shrink();
  }

  final total = data.values.fold<double>(0.0, (a, b) => a + b);
  if (total <= 0) return const SizedBox.shrink();

  final sections = <PieChartSectionData>[];
  data.forEach((catId, value) {
    final cat = _resolveCategory(categories, catId);
    final percent = (value / total) * 100;
    sections.add(
      PieChartSectionData(
        color: cat.color,
        value: value,
        title: '${cat.name}\n${percent.toStringAsFixed(0)}%',
        radius: 48,
        titleStyle: const TextStyle(color: Colors.white, fontSize: 10),
      ),
    );
  });

  return Container(
    margin: const EdgeInsets.only(top: 12),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFF141414),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Category Breakdown', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        SizedBox(
          height: 180,
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 32,
              sections: sections,
              borderData: FlBorderData(show: false),
            ),
          ),
        ),
      ],
    ),
  );
}

CategoryModel _resolveCategory(List<CategoryModel> categories, String key) {
  if (key.isEmpty) {
    return CategoryModel.defaultCategories.last;
  }

  final lowerKey = key.toLowerCase();
  for (final cat in categories) {
    if (cat.id.toLowerCase() == lowerKey || cat.name.toLowerCase() == lowerKey) {
      return cat;
    }
  }

  for (final cat in CategoryModel.defaultCategories) {
    if (cat.id.toLowerCase() == lowerKey || cat.name.toLowerCase() == lowerKey) {
      return cat;
    }
  }

  return CategoryModel(
    id: key,
    name: key,
    icon: 'category',
    color: Colors.blueGrey,
  );
}

class TopSpendingCategoryCard extends StatelessWidget {
  final List<CategoryModel> categories;
  final Map<String, double> spent;
  final String currency;

  const TopSpendingCategoryCard({
    super.key,
    required this.categories,
    required this.spent,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    if (spent.isEmpty || !spent.values.any((v) => v > 0)) {
      // When there's no category spending yet, don't render an empty banner.
      // Returning a zero-size widget keeps layout intact without drawing
      // the 'No category spending yet' banner.
      return const SizedBox.shrink();
    }

    final entries = spent.entries.where((e) => e.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final top = entries.first;
    final cat = _resolveCategory(categories, top.key);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF141414),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cat.color.withValues(alpha: 0.4), width: 1),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: cat.color.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.category, color: cat.color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(cat.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(
                  '$currency ${top.value.toStringAsFixed(0)} spent',
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _BudgetShareBadge(amount: top.value, currency: currency),
        ],
      ),
    );
  }
}

class _BudgetShareBadge extends StatelessWidget {
  final double amount;
  final String currency;
  const _BudgetShareBadge({required this.amount, required this.currency});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CurrentUserProvider>();
    final limit = provider.user?.monthlyBudget ?? 0.0;
    final percent = limit <= 0 ? 0 : ((amount / limit) * 100).clamp(0, 100).toInt();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white24),
      ),
      child: Text('$percent% of your monthly budget', style: const TextStyle(color: Colors.white70, fontSize: 12)),
    );
  }
}

const Map<String, Color> _categoryLabelColors = {
  'Food': Color(0xFF00FF7F),
  'Transport': Color(0xFF00E5FF),
  'Shopping': Color(0xFFFF8C42),
  'Bills': Color(0xFF9B59B6),
  'Medical': Color(0xFFFF4FA7),
  'Other': Color(0xFFFFD700),
  'Savings': Color(0xFF1ABC9C),
};

const List<Color> _fallbackNeonColors = [
  Color(0xFF39FF14),
  Color(0xFFFF6EC7),
  Color(0xFF00FFFF),
  Color(0xFF7CFC00),
  Color(0xFFFF7F50),
  Color(0xFF8A2BE2),
  Color(0xFF00CED1),
  Color(0xFFFFD700),
];

class SpendingInsightsBar extends StatelessWidget {
  final Map<String, double> categoryAmounts;

  const SpendingInsightsBar({super.key, required this.categoryAmounts});

  @override
  Widget build(BuildContext context) {
    final total = categoryAmounts.values.fold(0.0, (a, b) => a + b);

    if (total <= 0) {
      return const Text(
        'No spending data',
        style: TextStyle(color: Colors.white70),
      );
    }

    final categories = categoryAmounts.keys.toList();
    final lastIndex = categories.length - 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 13,
          decoration: BoxDecoration(
            color: Colors.grey.shade900,
            borderRadius: BorderRadius.circular(7),
          ),
          child: Row(
            children: [
              for (int i = 0; i < categories.length; i++) ...[
                if (i > 0) const SizedBox(width: 1),
                Expanded(
                  flex: _segmentFlexValue(categoryAmounts[categories[i]]!, total),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 400),
                    curve: Curves.easeInOut,
                    decoration: BoxDecoration(
                      color: _categoryColor(categories[i]),
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(i == 0 ? 7 : 0),
                        bottomLeft: Radius.circular(i == 0 ? 7 : 0),
                        topRight: Radius.circular(i == lastIndex ? 7 : 0),
                        bottomRight: Radius.circular(i == lastIndex ? 7 : 0),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: categories.map((cat) {
            final percent = (categoryAmounts[cat]! / total) * 100;
            final percentText = percent % 1 == 0
                ? percent.toStringAsFixed(0)
                : percent < 1
                    ? percent.toStringAsFixed(2)
                    : percent.toStringAsFixed(1);

            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: _categoryColor(cat),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$cat — $percentText%',
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Color _categoryColor(String category) {
    return _categoryLabelColors[category] ??
        _fallbackNeonColors[(category.hashCode.abs()) % _fallbackNeonColors.length];
  }

  int _segmentFlexValue(double amount, double total) {
    final percent = total == 0 ? 0.0 : amount / total;
    final flex = (percent * 1000).round();
    return flex == 0 ? 1 : flex;
  }
}

DateTime? parseAppDate(String raw) {
  // Expect formats like "2 Nov" or "02 Nov" using our shortMonth helper.
  if (raw.isEmpty) return null;
  final parts = raw.split(' ');
  if (parts.length < 2) return null;
  final day = int.tryParse(parts[0]);
  if (day == null) return null;

  const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
  final monthIndex = months.indexOf(parts[1]);
  if (monthIndex == -1) return null;

  final now = DateTime.now();
  return DateTime(now.year, monthIndex + 1, day);
}


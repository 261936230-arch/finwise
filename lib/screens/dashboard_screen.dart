import 'package:flutter/material.dart';
import 'analytics_screen.dart';
import 'add_expense_screen.dart';
import 'budget_settings_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // Mock data for demonstration
  final double totalBalance = 250000.00;
  double _monthlyLimit = 50000.00;
  final List<Map<String, dynamic>> recentTransactions = [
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

  double get spentThisMonth {
    double sum = 0.0;
    for (final tx in recentTransactions) {
      final amt = (tx['amount'] as num).toDouble();
      if (amt < 0) sum += amt.abs();
    }
    return sum;
  }

  @override
  Widget build(BuildContext context) {
    // Consistent text styles matching the app theme
    final headingStyle = const TextStyle(
      color: Colors.white,
      fontSize: 24,
      fontFamily: 'Inter',
      fontWeight: FontWeight.w600,
    );
    final subheadingStyle = const TextStyle(
      color: Colors.white70,
      fontSize: 16,
      fontFamily: 'Inter',
      fontWeight: FontWeight.w500,
    );
    final bodyStyle = const TextStyle(
      color: Colors.white,
      fontSize: 14,
      fontFamily: 'Inter',
      fontWeight: FontWeight.w400,
    );
    final numberStyle = const TextStyle(
      color: Colors.white,
      fontSize: 32,
      fontFamily: 'Inter',
      fontWeight: FontWeight.w700,
    );

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header with greeting and profile
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Welcome back,', style: subheadingStyle),
                        const SizedBox(height: 4),
                        Text('Rehman', style: headingStyle),
                      ],
                    ),
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: Colors.blue.shade800,
                      child: const Text('R', style: TextStyle(color: Colors.white, fontSize: 20)),
                    ),
                  ],
                ),
                const SizedBox(height: 32),

                // Balance Card
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A1A1A),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Total Balance', style: subheadingStyle),
                      const SizedBox(height: 8),
                      Text('PKR ${totalBalance.toStringAsFixed(2)}', style: numberStyle),
                      const SizedBox(height: 24),
                      
                      // Spending progress bar
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Monthly Spending', style: bodyStyle),
                Text('PKR ${spentThisMonth.toStringAsFixed(2)} / PKR ${_monthlyLimit.toStringAsFixed(2)}',
                  style: bodyStyle),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: spentThisMonth / _monthlyLimit,
                              backgroundColor: Colors.grey.shade800,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                spentThisMonth / _monthlyLimit > 0.9 
                                  ? Colors.red 
                                  : const Color(0xFF3498DB)
                              ),
                              minHeight: 8,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                // Recent Transactions
                Text('Recent Transactions', style: subheadingStyle),
                const SizedBox(height: 16),
                ...recentTransactions.map((transaction) => Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A1A1A),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF3498DB).withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            transaction['amount'] > 0 ? Icons.arrow_downward : Icons.arrow_upward,
                            color: const Color(0xFF3498DB),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(transaction['title'], style: bodyStyle),
                              const SizedBox(height: 4),
                              Text(transaction['category'],
                                  style: bodyStyle.copyWith(color: Colors.white70, fontSize: 12)),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${transaction['amount'] > 0 ? '+' : ''}PKR ${transaction['amount'].abs().toStringAsFixed(2)}',
                              style: bodyStyle.copyWith(
                                color: transaction['amount'] > 0 ? Colors.green : Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(transaction['date'],
                                style: bodyStyle.copyWith(color: Colors.white70, fontSize: 12)),
                          ],
                        ),
                      ],
                    ),
                  ),
                )),

                // Quick Actions
                const SizedBox(height: 32),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildQuickAction(
                      Icons.add_circle_outline,
                      'Add\nExpense',
                      bodyStyle,
                      onTap: () async {
                        // Open Add Expense screen and await result
                        final result = await Navigator.push<Map<String, dynamic>?>(
                          context,
                          MaterialPageRoute(builder: (context) => const AddExpenseScreen()),
                        );
                        if (result != null) {
                          setState(() {
                            recentTransactions.insert(0, result);
                          });
                        }
                      },
                    ),
                    _buildQuickAction(
                      Icons.bar_chart,
                      'View\nAnalytics',
                      bodyStyle,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => AnalyticsScreen(transactions: recentTransactions)),
                        );
                      },
                    ),
                    _buildQuickAction(
                      Icons.settings_outlined,
                      'Budget\nSettings',
                      bodyStyle,
                      onTap: () async {
                        final result = await Navigator.push<double?>(
                          context,
                          MaterialPageRoute(builder: (context) => BudgetSettingsScreen(currentMonthlyLimit: _monthlyLimit)),
                        );
                        if (result != null) {
                          setState(() {
                            _monthlyLimit = result;
                          });
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickAction(IconData icon, String label, TextStyle style, {VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      child: Column(
        children: [
          Icon(icon, color: const Color(0xFF3498DB), size: 32),
          const SizedBox(height: 8),
          Text(
            label,
            style: style.copyWith(fontSize: 12),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
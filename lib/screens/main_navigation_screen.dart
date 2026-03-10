import 'package:flutter/material.dart';
import '../theme.dart';
import 'dashboard_screen.dart';
import 'add_expense_screen.dart';
import 'analytics_screen.dart';
import 'user_settings_screen.dart';
import 'chat_screen.dart';
import 'goals_screen.dart';
import 'assets_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  final String userName;
  
  const MainNavigationScreen({super.key, this.userName = 'User'});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  final List<Map<String, dynamic>> _transactions = [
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

  void _addTransaction(Map<String, dynamic> tx) {
    setState(() {
      _transactions.insert(0, tx);
      // After adding an expense from the Add tab, switch back to Home
      _currentIndex = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryColor = AppColors.primaryColor;
    final List<Widget> screens = [
      DashboardScreen(
        transactions: _transactions,
        onAdd: _addTransaction,
        userName: widget.userName,
      ),
      AddExpenseScreen(
        onAdd: _addTransaction,
      ),
      const ChatScreen(),
      AnalyticsScreen(transactions: _transactions),
      const AssetsScreen(),
      const GoalsScreen(),
      const UserSettingsScreen(),
    ];

      return PopScope(
        canPop: false, // Prevent going back to login screen
        child: Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: Colors.black,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: primaryColor,
        unselectedItemColor: Colors.white.withOpacity(0.5),
        currentIndex: _currentIndex,
        elevation: 0,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.add_circle_outline, size: 30),
            label: 'Add',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.forum_outlined),
            label: 'Assistant',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart_outlined),
            label: 'Analytics',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.inventory_2_outlined),
            label: 'Assets',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.flag_outlined),
            label: 'Goals',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings_outlined),
            label: 'Settings',
          ),
        ],
      ),
        ),
    );
  }
}

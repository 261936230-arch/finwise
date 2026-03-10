import 'package:finwise_app/screens/change_password_screen.dart';
import 'package:finwise_app/screens/app_lock_screen.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import '../theme.dart';
import 'edit_profile_screen.dart';
import 'privacy_policy_screen.dart';
import 'terms_and_conditions_screen.dart';
import '../services/auth/auth_service.dart';
import '../services/income_service.dart';
import '../services/user_service.dart';
import 'package:provider/provider.dart';
import '../providers/current_user_provider.dart';

import 'budget_settings_screen.dart';

class UserSettingsScreen extends StatefulWidget {
  const UserSettingsScreen({super.key});

  @override
  State<UserSettingsScreen> createState() => _UserSettingsScreenState();
}

class _UserSettingsScreenState extends State<UserSettingsScreen> {
  // Profile
  String _userName = '';
  String _email = '';

  // Preferences
  String _currency = 'PKR';
  double _monthlyLimit = 50000.0;
  double _monthlySalary = 50000.0;
  String _language = 'English';
  Color _themeColor = AppColors.primaryColor;
  bool _darkMode = true;

  // Smart features
  bool _weeklyInsights = true;
  bool _spendingAlerts = true;
  bool _finBot = false;
  bool _locationTracking = false;

  // Notifications
  bool _dailyReminder = false;
  bool _budgetExceededAlert = true;
  bool _goalProgressReminder = true;

  final TextEditingController _emailCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final user = context.read<CurrentUserProvider>().user;
    if (user != null) {
      // Load real user data from profile
      _userName = user.displayName ?? 'User';
      _email = user.email ?? 'No email set';
      _currency = user.currency ?? _currency;
      _monthlyLimit = user.monthlyBudget ?? _monthlyLimit;
      _monthlySalary = user.monthlySalary ?? _monthlySalary;
      _emailCtrl.text = _email;
    }
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _email = prefs.getString('user_email') ?? _email;
      _currency = prefs.getString('preferred_currency') ?? _currency;
      _monthlyLimit = prefs.getDouble('monthly_limit') ?? _monthlyLimit;
      _monthlySalary = prefs.getDouble('monthly_salary') ?? _monthlySalary;
      _language = prefs.getString('language') ?? _language;
      _darkMode = prefs.getBool('dark_mode') ?? _darkMode;
      _weeklyInsights = prefs.getBool('weekly_insights') ?? _weeklyInsights;
      _spendingAlerts = prefs.getBool('spending_alerts') ?? _spendingAlerts;
      _finBot = prefs.getBool('finbot') ?? _finBot;
      _locationTracking = prefs.getBool('location_tracking') ?? _locationTracking;
      _dailyReminder = prefs.getBool('daily_reminder') ?? _dailyReminder;
      _budgetExceededAlert = prefs.getBool('budget_exceeded_alert') ?? _budgetExceededAlert;
      _goalProgressReminder = prefs.getBool('goal_progress_reminder') ?? _goalProgressReminder;
      final colorVal = prefs.getInt('theme_color');
      if (colorVal != null) _themeColor = Color(colorVal);
      _emailCtrl.text = _email;
    });
  }

  Future<void> _savePref<T>(String key, T value) async {
    final prefs = await SharedPreferences.getInstance();
    if (value is String) await prefs.setString(key, value);
    if (value is bool) await prefs.setBool(key, value);
    if (value is double) await prefs.setDouble(key, value);
    if (value is int) await prefs.setInt(key, value);
  }

  void _showPlaceholderSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 18.0, bottom: 8.0, left: 12.0),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }

  Future<void> _showCurrencyPicker() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: ['PKR', 'USD', 'AED', 'EUR']
              .map((c) => ListTile(
                    title: Text(c),
                    onTap: () => Navigator.pop(context, c),
                  ))
              .toList(),
        ),
      ),
    );
    if (selected != null) {
      setState(() => _currency = selected);
      await _savePref('preferred_currency', selected);
      // Update Firestore user profile
      final provider = context.read<CurrentUserProvider>();
      final user = provider.user;
      if (user != null) {
        await UserService.instance.updateCurrency(user.uid, selected);
        // Reload provider's user profile to propagate change
        provider.listenToUser(user.uid);
      }
    }
  }

  Future<void> _showLanguagePicker() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: ['English', 'Urdu']
              .map((l) => ListTile(
                    title: Text(l),
                    onTap: () => Navigator.pop(context, l),
                  ))
              .toList(),
        ),
      ),
    );
    if (selected != null) {
      setState(() => _language = selected);
      await _savePref('language', selected);
    }
  }

  Future<void> _showThemeColorPicker() async {
    final colors = {
  'Blue': const Color(0xFF3498DB),
      'Green': Colors.green,
      'Purple': Colors.purple,
      'Orange': Colors.orange,
    };
    final selected = await showModalBottomSheet<Color>(
      context: context,
      builder: (c) => SafeArea(
        child: Wrap(
          children: colors.entries
              .map((e) => ListTile(
                    leading: CircleAvatar(backgroundColor: e.value),
                    title: Text(e.key),
                    onTap: () => Navigator.pop(context, e.value),
                  ))
              .toList(),
        ),
      ),
    );
    if (selected != null) {
      setState(() => _themeColor = selected);
      await _savePref('theme_color', selected.value);
    }
  }


  Future<void> _clearAppData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Clear app data'),
        content: const Text('This will clear saved preferences. Continue?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Clear', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirmed == true) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
      _showPlaceholderSnack('App data cleared');
      await _loadPrefs();
    }
  }

  Future<void> _deleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete Account'),
        content: const Text('This action is irreversible. Are you sure you want to delete your account?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      debugPrint('[UserSettings] Delete account requested');
      try {
        // Clear local prefs
        final prefs = await SharedPreferences.getInstance();
        await prefs.clear();

        // Delete user account from Firebase
        final user = AuthService().currentUser;
        if (user != null) {
          await user.delete();
          debugPrint('[UserSettings] Firebase account deleted');
        }

        // DO NOT navigate manually to LoginScreen.
        // Just pop to root. AuthGate will show LoginScreen automatically.
        if (mounted) {
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
      } catch (e) {
        debugPrint('[UserSettings] Account delete error: $e');
        if (mounted) {
          _showPlaceholderSnack('Error deleting account: ${e.toString()}');
        }
      }
    }
  }

  Future<void> _logout() async {
    debugPrint('[UserSettings] Logout requested');
    try {
      // Clear local prefs (optional)
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('logged_in', false);
      await prefs.remove('user_email');
      
      // Sign out via AuthService (handles Firebase + Google fully)
      await AuthService().signOut();
      debugPrint('[UserSettings] Logout complete');
      
      // Pop all routes back to AuthGate (root)
      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } catch (e) {
      debugPrint('[UserSettings] Logout error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final initial = (_email.isNotEmpty) ? _email[0].toUpperCase() : 'R';
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: Colors.black,
        elevation: 0,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 12.0),
          children: [
            // Profile header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12.0),
              child: Card(
                color: const Color(0xFF121212),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Row(
                    children: [
                      CircleAvatar(radius: 30, backgroundColor: _themeColor, child: Text(initial, style: const TextStyle(color: Colors.white, fontSize: 20))),
                        SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_userName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                              SizedBox(height: 4),
                            Text(_email, style: const TextStyle(color: Colors.white70)),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen()));
                        },
                        child: const Text('Edit Profile', style: TextStyle(color: Color(0xFF00C853))),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Account Settings
            _sectionTitle('Account Settings'),
            ListTile(
              leading: const Icon(Icons.lock_outline, color: Colors.white70),
              title: const Text('Change Password', style: TextStyle(color: Colors.white)),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ChangePasswordScreen())),
            ),
            ListTile(
              leading: const Icon(Icons.shield_outlined, color: Colors.white70),
              title: const Text('App Lock & Security', style: TextStyle(color: Colors.white)),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AppLockScreen())),
            ),

            // Financial Preferences
            _sectionTitle('Financial Preferences'),
            ListTile(
              leading: const Icon(Icons.monetization_on_outlined, color: Colors.white70),
              title: const Text('Default Currency', style: TextStyle(color: Colors.white)),
              trailing: Text(_currency, style: const TextStyle(color: Colors.white70)),
              onTap: _showCurrencyPicker,
            ),
            ListTile(
              leading: const Icon(Icons.pie_chart_outline, color: Colors.white70),
              title: const Text('Monthly Budget Limit', style: TextStyle(color: Colors.white)),
              trailing: Text('PKR ${_monthlyLimit.toStringAsFixed(0)}', style: const TextStyle(color: Colors.white70)),
              onTap: () async {
                // Navigate to existing BudgetSettingsScreen
                final result = await Navigator.push<double?>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => BudgetSettingsScreen(
                      currentMonthlyLimit: _monthlyLimit,
                      totalExpenses: 0, // Settings screen has no access to real expenses yet
                    ),
                  ),
                );
                if (result != null) {
                  setState(() => _monthlyLimit = result);
                  await _savePref('monthly_limit', result);
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.account_balance_wallet_outlined, color: Colors.white70),
              title: const Text('Monthly Salary (Auto-credit)', style: TextStyle(color: Colors.white)),
              subtitle: const Text('Automatically credited on 1st of every month', style: TextStyle(color: Colors.white54, fontSize: 11)),
              trailing: Text('PKR ${_monthlySalary.toStringAsFixed(0)}', style: const TextStyle(color: Colors.white70)),
              onTap: () async {
                final TextEditingController ctrl = TextEditingController(text: _monthlySalary.toStringAsFixed(0));
                final result = await showDialog<double>(
                  context: context,
                  builder: (c) => AlertDialog(
                    backgroundColor: AppColors.surfaceColor,
                    title: const Text('Set Monthly Salary', style: TextStyle(color: Colors.white)),
                    content: TextField(
                      controller: ctrl,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Amount (PKR)',
                        labelStyle: TextStyle(color: Colors.white70),
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
                      ),
                      TextButton(
                        onPressed: () {
                          final value = double.tryParse(ctrl.text.replaceAll(',', ''));
                          Navigator.pop(context, value);
                        },
                        child: const Text('Save', style: TextStyle(color: Color(0xFF00C853))),
                      ),
                    ],
                  ),
                );
                if (result != null) {
                  setState(() => _monthlySalary = result);
                  await _savePref('monthly_salary', result);
                  context.read<CurrentUserProvider>().updateMonthlySalary(result);
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.savings_outlined, color: Colors.white70),
              title: const Text('Add Income', style: TextStyle(color: Colors.white)),
              subtitle: const Text('Add one-time income (freelance, gift, bonus)', style: TextStyle(color: Colors.white54, fontSize: 11)),
              trailing: const Icon(Icons.add, color: Colors.white70),
              onTap: () async {
                final TextEditingController sourceCtrl = TextEditingController();
                final TextEditingController amountCtrl = TextEditingController();
                DateTime selectedDate = DateTime.now();
                final result = await showDialog<bool>(
                  context: context,
                  builder: (c) {
                    return StatefulBuilder(
                      builder: (context, setState) {
                        return AlertDialog(
                          backgroundColor: AppColors.surfaceColor,
                          title: const Text('Add Income', style: TextStyle(color: Colors.white)),
                          content: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextField(
                                controller: sourceCtrl,
                                style: const TextStyle(color: Colors.white),
                                decoration: const InputDecoration(
                                  labelText: 'Source (e.g., Freelance, Gift)',
                                  labelStyle: TextStyle(color: Colors.white70),
                                ),
                              ),
                              SizedBox(height: 8),
                              TextField(
                                controller: amountCtrl,
                                keyboardType: TextInputType.number,
                                style: const TextStyle(color: Colors.white),
                                decoration: const InputDecoration(
                                  labelText: 'Amount',
                                  labelStyle: TextStyle(color: Colors.white70),
                                ),
                              ),
                              SizedBox(height: 8),
                              Row(
                                children: [
                                  const Text('Date:', style: TextStyle(color: Colors.white70)),
                                  SizedBox(width: 8),
                                  TextButton(
                                    onPressed: () async {
                                      final picked = await showDatePicker(
                                        context: context,
                                        initialDate: selectedDate,
                                        firstDate: DateTime.now().subtract(const Duration(days: 365)),
                                        lastDate: DateTime.now().add(const Duration(days: 365)),
                                      );
                                      if (picked != null) setState(() => selectedDate = picked);
                                    },
                                    child: Text(DateFormat('d MMM yyyy').format(selectedDate), style: const TextStyle(color: Color(0xFF00C853))),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: Text('Cancel', style: TextStyle(color: Colors.white70)),
                            ),
                            TextButton(
                              onPressed: () {
                                final source = sourceCtrl.text.trim();
                                final amount = double.tryParse(amountCtrl.text.replaceAll(',', '')) ?? 0.0;
                                if (source.isNotEmpty && amount > 0) {
                                  final user = context.read<CurrentUserProvider>().user;
                                  if (user != null) {
                                    IncomeService.instance.addIncome(
                                      userId: user.uid,
                                      amount: amount,
                                      source: source,
                                      date: selectedDate,
                                    );
                                  }
                                  Navigator.pop(context, true);
                                }
                              },
                              child: Text('Add', style: TextStyle(color: Color(0xFF00C853))),
                            ),
                          ],
                        );
                      },
                    );
                  },
                );
                if (result == true) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Income added')));
                }
              },
            ),
// ...existing code...
            // Legal
            _sectionTitle('Legal'),
            ListTile(
              leading: const Icon(Icons.privacy_tip_outlined, color: Colors.white70),
              title: const Text('Privacy Policy', style: TextStyle(color: Colors.white)),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PrivacyPolicyScreen())),
            ),
            ListTile(
              leading: const Icon(Icons.article_outlined, color: Colors.white70),
              title: const Text('Terms & Conditions', style: TextStyle(color: Colors.white)),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TermsAndConditionsScreen())),
            ),

            // Logout
            _sectionTitle('Account'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 16.0),
              child: Card(
                color: const Color(0xFF1A1A1A),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: InkWell(
                  onTap: () async {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (c) => AlertDialog(
                        backgroundColor: AppColors.surfaceColor,
                        title: const Text('Logout', style: TextStyle(color: Colors.white)),
                        content: const Text('Are you sure you want to logout?', style: TextStyle(color: Colors.white70)),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(c, false),
                            child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(c, true),
                            child: const Text('Logout', style: TextStyle(color: Colors.red)),
                          ),
                        ],
                      ),
                    );
                    if (confirmed == true) {
                      await _logout();
                    }
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.logout, color: Colors.red.shade400, size: 22),
                        const SizedBox(width: 12),
                        Text(
                          'Logout',
                          style: TextStyle(
                            color: Colors.red.shade400,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Placeholder screens kept in the same file for now
class SecuritySettingsScreen extends StatelessWidget {
  const SecuritySettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Security'), backgroundColor: Colors.black),
      backgroundColor: Colors.black,
      body: const Center(child: Text('Security settings coming soon', style: TextStyle(color: Colors.white))),
    );
  }
}


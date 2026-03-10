import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/user_model.dart';
import '../services/user_service.dart';
import '../services/transaction_service.dart';
import '../services/category_service.dart';
import '../services/income_service.dart';
import '../services/firestore/firestore_service.dart';
import '../models/category_model.dart';
import '../models/income_model.dart';
import '../models/expense_model.dart';

/// Provides a globally accessible stream-backed current user model.
///
/// - Listens to `UserService.instance.userStream(uid)` and updates `user`.
/// - Caches the latest value and notifies listeners on change.
/// - Manages the subscription lifecycle to prevent leaks.
class CurrentUserProvider extends ChangeNotifier {
  UserModel? user;
  StreamSubscription<UserModel?>? _sub;
  double monthlySpent = 0.0;
  StreamSubscription<List<ExpenseModel>>? _expensesSub;
  List<CategoryModel> categories = [];
  Map<String, double> categorySpent = {};
  StreamSubscription<List<CategoryModel>>? _catSub;
  List<double> last7Days = const [0,0,0,0,0,0,0];
  StreamSubscription<List<double>>? _weeklySub;

  // Income stream and cache
  List<IncomeModel> incomeList = [];
  StreamSubscription<List<IncomeModel>>? _incomeSub;

  void listenToIncome(String uid) {
    _incomeSub?.cancel();
    _incomeSub = IncomeService.instance.incomeStream(uid).listen((list) {
      incomeList = list;
      notifyListeners();
    }, onError: (error) {
      debugPrint('CurrentUserProvider income stream error: $error');
    });
  }

  double get totalIncome {
    if (incomeList.isEmpty) return 0.0;
    return incomeList.fold(0.0, (sum, income) => sum + income.amount);
  }

  double get currentBalance {
    return totalIncome - monthlySpent;
  }

  String get formattedBalance {
    final currency = user?.currency ?? 'PKR';
    final amount = currentBalance.toStringAsFixed(0);
    return '$currency $amount';
  }

  /// Computed helpers for dashboard summary
  double getMonthlyRemaining() {
    final limit = user?.monthlyBudget ?? 0.0;
    final left = (limit - monthlySpent).clamp(0.0, double.infinity);
    return left;
  }

  int getMonthlyPercentage() {
    final limit = user?.monthlyBudget ?? 0.0;
    if (limit <= 0) return 0;
    final pct = ((monthlySpent / limit) * 100).clamp(0, 100);
    return pct.toInt();
  }

  /// Returns monthly percentage capped to 100 for UI safety.
  int getMonthlyPercentageCapped() {
    final p = getMonthlyPercentage();
    return p > 100 ? 100 : p;
  }

  /// Begin listening to user changes for the given `uid`.
  void listenToUser(String uid) {
    _sub?.cancel();
    _sub = UserService.instance.userStream(uid).listen((value) {
      user = value;
      debugPrint('[CurrentUserProvider] User updated: budget=${user?.monthlyBudget ?? 0.0}');
      notifyListeners();
    }, onError: (error) {
      debugPrint('CurrentUserProvider stream error: $error');
    });

    // Listen to expenses to calculate monthly + category spend
    listenToExpenses(uid);

    // Ensure default categories exist (fire-and-forget)
    CategoryService.instance.createDefaultCategories(uid).catchError((e) {
      debugPrint('createDefaultCategories failed: $e');
    });

    // Listen to categories metadata
    listenToCategories(uid);
    listenToWeekly(uid);
    listenToIncome(uid);
  }

  void listenToExpenses(String uid) {
    _expensesSub?.cancel();
    _expensesSub = FirestoreService().watchExpenses(uid).listen((expenses) {
      final now = DateTime.now();
      double spent = 0.0;
      final Map<String, double> perCategory = {};

      for (final expense in expenses) {
        if (expense.date.month == now.month && expense.date.year == now.year) {
          final amount = expense.amount.abs();
          spent += amount;
          final key = expense.category.trim();
          perCategory[key] = (perCategory[key] ?? 0.0) + amount;
        }
      }

      monthlySpent = spent;
      categorySpent = perCategory;
      notifyListeners();
    }, onError: (error) {
      debugPrint('CurrentUserProvider expenses stream error: $error');
    });
  }

  void listenToCategories(String uid) {
    _catSub?.cancel();
    _catSub = CategoryService.instance.categoriesStream(uid).listen((value) {
      categories = value;
      notifyListeners();
    }, onError: (error) {
      debugPrint('CurrentUserProvider categories stream error: $error');
    });
  }

  void listenToWeekly(String uid) {
    _weeklySub?.cancel();
    _weeklySub = TransactionService.instance.last7DaysSpentStream(uid).listen((values) {
      last7Days = values;
      notifyListeners();
    }, onError: (error) {
      debugPrint('CurrentUserProvider weekly stream error: $error');
    });
  }

  /// Update monthly salary in Firestore
  Future<void> updateMonthlySalary(double monthlySalary) async {
    if (user == null) return;
    try {
      await UserService.instance.updateMonthlySalary(
        user!.uid,
        monthlySalary,
      );
      debugPrint('CurrentUserProvider: Updated monthly salary to $monthlySalary');
    } catch (e) {
      debugPrint('CurrentUserProvider: Error updating monthly salary: $e');
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    _expensesSub?.cancel();
    _catSub?.cancel();
    _weeklySub?.cancel();
    _incomeSub?.cancel();
    super.dispose();
  }
}
// CurrentUserProvider is now the global source of truth
// for user profile, budget, avatar, currency, and settings.

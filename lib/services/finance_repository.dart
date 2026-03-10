// Firestore-backed implementation for chatbot and app
import 'package:firebase_auth/firebase_auth.dart';
import 'firestore/firestore_service.dart';
import '../models/expense_model.dart';
import '../models/income_model.dart';

class FirestoreFinanceRepository implements FinanceRepository {
  final String userId;
  final FirestoreService _firestoreService;

  FirestoreFinanceRepository({required this.userId, FirestoreService? firestoreService})
      : _firestoreService = firestoreService ?? FirestoreService();

  @override
  Future<void> addExpense(double amount, String category, DateTime date) async {
    final expense = ExpenseModel(
      id: '',
      amount: amount,
      category: category,
      note: '',
      date: date,
      location: '',
      currency: 'PKR',
      receiptUrl: '',
    );
    await _firestoreService.addExpense(userId, expense);
  }

  @override
  Future<void> addIncome(double amount, String category, DateTime date) async {
    final income = IncomeModel(
      id: '',
      amount: amount,
      source: category,
      date: date,
      type: category.toLowerCase() == 'salary' ? 'salary' : 'other',
    );
    await _firestoreService.addIncome(userId, income);
  }

  @override
  Future<double> getBalance() async {
    final expenses = await _firestoreService.getExpenses(userId);
    final incomes = await _firestoreService.getIncome(userId);
    final expenseTotal = expenses.fold<double>(0, (sum, e) => sum + e.amount);
    final incomeTotal = incomes.fold<double>(0, (sum, i) => sum + i.amount);
    return incomeTotal - expenseTotal;
  }

  @override
  Future<double> getTodaySpent() async {
    final expenses = await _firestoreService.getExpenses(userId);
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day);
    final end = start.add(const Duration(days: 1));
    return expenses
        .where((e) => e.date.isAfter(start) && e.date.isBefore(end))
        .fold<double>(0.0, (s, e) => s + e.amount.abs());
  }

  @override
  Future<double> getMonthSpent() async {
    final expenses = await _firestoreService.getExpenses(userId);
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);
    final nextMonth = DateTime(now.year, now.month + 1, 1);
    return expenses
        .where((e) => e.date.isAfter(monthStart) && e.date.isBefore(nextMonth))
        .fold<double>(0.0, (s, e) => s + e.amount.abs());
  }

  @override
  Future<double> getCategorySpent(String category) async {
    final expenses = await _firestoreService.getExpenses(userId);
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);
    final nextMonth = DateTime(now.year, now.month + 1, 1);
    return expenses
        .where((e) => e.category == category && e.date.isAfter(monthStart) && e.date.isBefore(nextMonth))
        .fold<double>(0.0, (s, e) => s + e.amount.abs());
  }

  @override
  Future<List<TransactionItem>> getLatestTransactions({int limit = 5}) async {
    final expenses = await _firestoreService.getExpenses(userId);
    final sorted = List<ExpenseModel>.from(expenses)..sort((a, b) => b.date.compareTo(a.date));
    return sorted.take(limit).map((e) => TransactionItem(
      description: e.note.isNotEmpty ? e.note : e.category,
      amount: -e.amount.abs(),
      date: e.date,
      category: e.category,
    )).toList();
  }

  @override
  Future<BudgetStatus> getBudgetStatus(String category) async {
    // Not implemented for chatbot yet
    return const BudgetStatus(limit: 0, spent: 0, remaining: 0);
  }

  @override
  Future<AnalyticsSummary> getAnalyticsSummary() async {
    final expenses = await _firestoreService.getExpenses(userId);
    final now = DateTime.now();
    final thisStart = DateTime(now.year, now.month, 1);
    final nextStart = DateTime(now.year, now.month + 1, 1);
    final lastStart = DateTime(now.year, now.month - 1, 1);

    double thisMonth = 0.0;
    double lastMonth = 0.0;
    final Map<String, double> breakdown = {};
    double highest = 0.0;

    for (final e in expenses) {
      final d = e.date.toLocal();
      final amt = e.amount.abs();
      if (!d.isBefore(thisStart) && d.isBefore(nextStart)) {
        thisMonth += amt;
        breakdown[e.category] = (breakdown[e.category] ?? 0.0) + amt;
      } else if (!d.isBefore(lastStart) && d.isBefore(thisStart)) {
        lastMonth += amt;
      }
      if (amt > highest) highest = amt;
    }

    final denom = lastMonth == 0 ? 1 : lastMonth;
    final pct = ((thisMonth - lastMonth) / denom) * 100.0;

    return AnalyticsSummary(
      thisMonthTotal: thisMonth,
      lastMonthTotal: lastMonth,
      categoryBreakdown: breakdown,
      pctChangeFromLastMonth: pct,
      highestSingleExpense: highest,
    );
  }

  @override
  Future<double> getCategorySpentThisMonth(String category) async {
    final expenses = await _firestoreService.getExpenses(userId);
    final now = DateTime.now();
    final thisStart = DateTime(now.year, now.month, 1);
    final nextStart = DateTime(now.year, now.month + 1, 1);
    return expenses
        .where((e) {
          final d = e.date.toLocal();
          return e.category.toLowerCase() == category.toLowerCase() && !d.isBefore(thisStart) && d.isBefore(nextStart);
        })
        .fold<double>(0.0, (s, e) => s + e.amount.abs());
  }
}
class TransactionItem {
  final String description;
  final double amount; // negative for expense, positive for income
  final DateTime date;
  final String category;

  const TransactionItem({
    required this.description,
    required this.amount,
    required this.date,
    required this.category,
  });
}

class BudgetStatus {
  final double limit;
  final double spent;
  final double remaining;

  const BudgetStatus({required this.limit, required this.spent, required this.remaining});
}

abstract class FinanceRepository {
  Future<void> addExpense(double amount, String category, DateTime date);
  Future<void> addIncome(double amount, String category, DateTime date);

  Future<double> getBalance();
  Future<double> getTodaySpent();
  Future<double> getMonthSpent();
  Future<double> getCategorySpent(String category);

  Future<List<TransactionItem>> getLatestTransactions({int limit = 5});
  Future<BudgetStatus> getBudgetStatus(String category);

  // Analytics
  Future<AnalyticsSummary> getAnalyticsSummary();
  Future<double> getCategorySpentThisMonth(String category);
}

class AnalyticsSummary {
  final double thisMonthTotal;
  final double lastMonthTotal;
  final Map<String, double> categoryBreakdown;
  final double pctChangeFromLastMonth; // positive for increase, negative for decrease
  final double highestSingleExpense; // absolute amount

  const AnalyticsSummary({
    required this.thisMonthTotal,
    required this.lastMonthTotal,
    required this.categoryBreakdown,
    required this.pctChangeFromLastMonth,
    required this.highestSingleExpense,
  });
}

/// Temporary in-memory fallback so the chatbot works even if a real backend
/// isn\'t plugged in yet. Replace this with your Firestore/Local DB service
/// by implementing [FinanceRepository] and passing it to ChatBotEngine.
class InMemoryFinanceRepository implements FinanceRepository {
  static final InMemoryFinanceRepository _instance = InMemoryFinanceRepository._internal();
  factory InMemoryFinanceRepository() => _instance;
  InMemoryFinanceRepository._internal();

  final List<TransactionItem> _items = [];
  final Map<String, double> _budgetLimits = {
    'food': 20000,
    'transport': 10000,
    'utilities': 15000,
    'shopping': 12000,
    'entertainment': 8000,
    'health': 10000,
    'education': 12000,
    'misc': 5000,
  };

  @override
  Future<void> addExpense(double amount, String category, DateTime date) async {
    _items.add(TransactionItem(description: 'Expense', amount: -amount, date: date, category: category));
  }

  @override
  Future<void> addIncome(double amount, String category, DateTime date) async {
    _items.add(TransactionItem(description: 'Income', amount: amount, date: date, category: category));
  }

  @override
  Future<double> getBalance() async {
    return _items.fold<double>(0.0, (sum, it) => sum + it.amount);
  }

  @override
  Future<double> getTodaySpent() async {
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day);
    final end = start.add(const Duration(days: 1));
  final spent = _items
    .where((it) => it.amount < 0 && it.date.isAfter(start) && it.date.isBefore(end))
    .fold<double>(0.0, (s, it) => s + (-it.amount));
    return spent;
  }

  @override
  Future<double> getMonthSpent() async {
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);
    final nextMonth = DateTime(now.year, now.month + 1, 1);
  final spent = _items
    .where((it) => it.amount < 0 && it.date.isAfter(monthStart) && it.date.isBefore(nextMonth))
    .fold<double>(0.0, (s, it) => s + (-it.amount));
    return spent;
  }

  @override
  Future<double> getCategorySpent(String category) async {
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);
    final nextMonth = DateTime(now.year, now.month + 1, 1);
  return _items
        .where((it) => it.amount < 0 && it.category == category && it.date.isAfter(monthStart) && it.date.isBefore(nextMonth))
    .fold<double>(0.0, (s, it) => s + (-it.amount));
  }

  @override
  Future<List<TransactionItem>> getLatestTransactions({int limit = 5}) async {
    final sorted = List<TransactionItem>.from(_items)..sort((a, b) => b.date.compareTo(a.date));
    return sorted.take(limit).toList();
  }

  @override
  Future<BudgetStatus> getBudgetStatus(String category) async {
    final limit = _budgetLimits[category] ?? 0.0;
    final spent = await getCategorySpent(category);
    final double remaining = (limit - spent).clamp(0.0, double.infinity);
    return BudgetStatus(limit: limit, spent: spent, remaining: remaining);
  }

  @override
  Future<AnalyticsSummary> getAnalyticsSummary() async {
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);
    final nextMonth = DateTime(now.year, now.month + 1, 1);
    final lastMonthStart = DateTime(now.year, now.month - 1, 1);
    final thisMonthSpent = _items
      .where((it) => it.amount < 0 && !it.date.isBefore(monthStart) && it.date.isBefore(nextMonth))
        .fold<double>(0.0, (s, it) => s + (-it.amount));
    final lastMonthSpent = _items
      .where((it) => it.amount < 0 && !it.date.isBefore(lastMonthStart) && it.date.isBefore(monthStart))
        .fold<double>(0.0, (s, it) => s + (-it.amount));

    final Map<String, double> breakdown = {};
    for (final it in _items.where((it) => it.amount < 0 && !it.date.isBefore(monthStart) && it.date.isBefore(nextMonth))) {
      breakdown[it.category] = (breakdown[it.category] ?? 0.0) + (-it.amount);
    }

    final highestExpense = _items
        .where((it) => it.amount < 0)
        .map((it) => (-it.amount))
        .fold<double>(0.0, (max, v) => v > max ? v : max);

    final denom = lastMonthSpent == 0 ? 1 : lastMonthSpent;
    final pct = ((thisMonthSpent - lastMonthSpent) / denom) * 100.0;

    return AnalyticsSummary(
      thisMonthTotal: thisMonthSpent,
      lastMonthTotal: lastMonthSpent,
      categoryBreakdown: breakdown,
      pctChangeFromLastMonth: pct,
      highestSingleExpense: highestExpense,
    );
  }

  @override
  Future<double> getCategorySpentThisMonth(String category) async {
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);
    final nextMonth = DateTime(now.year, now.month + 1, 1);
    return _items
      .where((it) => it.amount < 0 && it.category == category && !it.date.isBefore(monthStart) && it.date.isBefore(nextMonth))
        .fold<double>(0.0, (s, it) => s + (-it.amount));
  }
}

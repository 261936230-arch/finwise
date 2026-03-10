import 'chatbot_state.dart';
import 'chatbot_intents.dart';
import 'response_templates.dart';
import 'helpers/category_helper.dart';
import 'helpers/amount_parser.dart';
import 'helpers/date_parser.dart';
import 'helpers/limit_parser.dart';
import 'helpers/detect_keywords.dart';
import '../services/finance_repository.dart';

class ChatBotEngine {
  final ChatBotState state = ChatBotState();
  final FinanceRepository repo;

  ChatBotEngine({required this.repo});

  Future<String> handleMessage(String message) async {
    if (state.pendingIntent != null) {
      return _continuePendingFlow(message);
    }

    final intent = _detectIntent(message);

    switch (intent) {
      case ChatIntent.addExpense:
        return _handleAddExpense(message);
      case ChatIntent.addIncome:
        return _handleAddIncome(message);
      case ChatIntent.showBalance:
        return _handleShowBalance();
      case ChatIntent.showTodaySpent:
        return _handleShowTodaySpent();
      case ChatIntent.showMonthSpent:
        return _handleShowMonthSpent();
      case ChatIntent.showCategorySpent:
        return _handleShowCategorySpent(message);
      case ChatIntent.showLatestTransactions:
        return _handleShowLatestTransactions(message);
      case ChatIntent.showBudgetStatus:
        return _handleBudgetStatus(message);
      case ChatIntent.help:
        return BotResponses.help();
      case ChatIntent.unknown:
        return BotResponses.unknown();
    }
  }

  ChatIntent _detectIntent(String message) {
    final m = message.toLowerCase();
    if (KeywordHelper.containsAny(m, ['analytics', 'spending summary', 'breakdown', 'how much i spent', 'compare this month', 'show my category spending'])) {
      return ChatIntent.showMonthSpent;
    }
    if (KeywordHelper.containsAny(m, ['add', 'spent', 'pay', 'bought', 'purchase'])) {
      // Disambiguate income vs expense if keywords like salary/income present
      if (KeywordHelper.containsAny(m, ['income', 'salary', 'received', 'earned'])) {
        return ChatIntent.addIncome;
      }
      return ChatIntent.addExpense;
    }

    if (KeywordHelper.containsAny(m, ['income', 'salary', 'received', 'earned'])) {
      return ChatIntent.addIncome;
    }
    if (KeywordHelper.containsAny(m, ['balance', 'remaining money'])) {
      return ChatIntent.showBalance;
    }
    if (KeywordHelper.containsAny(m, ["todays spending", 'today spent', 'today'])) {
      return ChatIntent.showTodaySpent;
    }
    if (KeywordHelper.containsAny(m, ['this month', 'monthly spending', 'month'])) {
      return ChatIntent.showMonthSpent;
    }
    if (KeywordHelper.containsAny(m, ['on ', 'spend on', 'spent on'])) {
      return ChatIntent.showCategorySpent;
    }
    if (KeywordHelper.containsAny(m, ['last', 'recent', 'transactions'])) {
      return ChatIntent.showLatestTransactions;
    }
    if (KeywordHelper.containsAny(m, ['budget', 'limit', 'remaining'])) {
      return ChatIntent.showBudgetStatus;
    }
    if (KeywordHelper.containsAny(m, ['help', 'what can you do'])) {
      return ChatIntent.help;
    }
    return ChatIntent.unknown;
  }

  Future<String> _continuePendingFlow(String message) async {
    final intent = state.pendingIntent!;

    switch (intent) {
      case ChatIntent.addExpense:
        final amount = state.pendingData['amount'] as double? ?? AmountParser.extractAmount(message);
        final category = state.pendingData['category'] as String? ?? CategoryHelper.detectCategory(message);
        final date = state.pendingData['date'] as DateTime? ?? DateParser.extractDate(message);

        if (amount == null) {
          state.pendingData['category'] = category;
          state.pendingData['date'] = date;
          return BotResponses.askForAmount();
        }
        if (category == null) {
          state.pendingData['amount'] = amount;
          state.pendingData['date'] = date;
          return BotResponses.askForCategory();
        }

        await repo.addExpense(amount, category, date);
        state.reset();
        return BotResponses.expenseAdded(amount, category, date);

      case ChatIntent.addIncome:
        final amount = state.pendingData['amount'] as double? ?? AmountParser.extractAmount(message);
        final category = state.pendingData['category'] as String? ?? (CategoryHelper.detectCategory(message) ?? 'salary');
        final date = state.pendingData['date'] as DateTime? ?? DateParser.extractDate(message);

        if (amount == null) {
          state.pendingData['category'] = category;
          state.pendingData['date'] = date;
          return BotResponses.askForAmount();
        }

        await repo.addIncome(amount, category, date);
        state.reset();
        return BotResponses.incomeAdded(amount, category, date);

      case ChatIntent.showCategorySpent:
        final category = state.pendingData['category'] as String? ?? CategoryHelper.detectCategory(message);
        if (category == null) {
          return BotResponses.askForCategory();
        }
        final amount = await repo.getCategorySpent(category);
        state.reset();
        return BotResponses.categorySpent(category, amount);

      case ChatIntent.showLatestTransactions:
        final limit = LimitParser.extractLimit(message);
        final tx = await repo.getLatestTransactions(limit: limit);
        final formatted = tx.map((t) {
          final d = t.date.toLocal().toString().split(' ')[0];
          final sign = t.amount >= 0 ? '+' : '-';
          final amt = t.amount.abs().toStringAsFixed(0);
          return "$d  ${t.category}  $sign$amt";
        }).toList();
        state.reset();
        return BotResponses.latestTransactions(formatted);

      case ChatIntent.showBudgetStatus:
        final category = state.pendingData['category'] as String? ?? CategoryHelper.detectCategory(message);
        if (category == null) {
          return BotResponses.askForCategory();
        }
        final status = await repo.getBudgetStatus(category);
        state.reset();
        return BotResponses.budgetStatus(status.limit, status.spent, status.remaining);

      default:
        state.reset();
        return BotResponses.unknown();
    }
  }

  Future<String> _handleAddExpense(String message) async {
    final amount = AmountParser.extractAmount(message);
    final category = CategoryHelper.detectCategory(message);
    final date = DateParser.extractDate(message);

    if (amount == null || category == null) {
      state.pendingIntent = ChatIntent.addExpense;
      state.pendingData = {
        'amount': amount,
        'category': category,
        'date': date,
      };
      if (amount == null) return BotResponses.askForAmount();
      return BotResponses.askForCategory();
    }

    await repo.addExpense(amount, category, date);
    return BotResponses.expenseAdded(amount, category, date);
  }

  Future<String> _handleAddIncome(String message) async {
    final amount = AmountParser.extractAmount(message);
    final category = CategoryHelper.detectCategory(message) ?? 'salary';
    final date = DateParser.extractDate(message);

    if (amount == null) {
      state.pendingIntent = ChatIntent.addIncome;
      state.pendingData = {
        'amount': amount,
        'category': category,
        'date': date,
      };
      return BotResponses.askForAmount();
    }

    await repo.addIncome(amount, category, date);
    return BotResponses.incomeAdded(amount, category, date);
  }

  Future<String> _handleShowBalance() async {
    final bal = await repo.getBalance();
    return BotResponses.balance(bal);
  }

  Future<String> _handleShowTodaySpent() async {
    final amt = await repo.getTodaySpent();
    return BotResponses.todaySpent(amt);
  }

  Future<String> _handleShowMonthSpent() async {
    final summary = await repo.getAnalyticsSummary();
    return BotResponses.analyticsSummary(summary.thisMonthTotal, summary.lastMonthTotal, summary.pctChangeFromLastMonth);
  }

  Future<String> _handleShowCategorySpent(String message) async {
    final category = CategoryHelper.detectCategory(message);
    if (category == null) {
      state.pendingIntent = ChatIntent.showCategorySpent;
      return BotResponses.askForCategory();
    }
    final amt = await repo.getCategorySpentThisMonth(category);
    return BotResponses.categorySpent(category, amt);
  }

  Future<String> _handleShowLatestTransactions(String message) async {
    final limit = LimitParser.extractLimit(message);
    final tx = await repo.getLatestTransactions(limit: limit);
    final formatted = tx.map((t) {
      final d = t.date.toLocal().toString().split(' ')[0];
      final sign = t.amount >= 0 ? '+' : '-';
      final amt = t.amount.abs().toStringAsFixed(0);
      return "$d  ${t.category}  $sign$amt";
    }).toList();
    return BotResponses.latestTransactions(formatted);
  }

  Future<String> _handleBudgetStatus(String message) async {
    final category = CategoryHelper.detectCategory(message);
    if (category == null) {
      state.pendingIntent = ChatIntent.showBudgetStatus;
      return BotResponses.askForCategory();
    }
    final status = await repo.getBudgetStatus(category);
    return BotResponses.budgetStatus(status.limit, status.spent, status.remaining);
  }
}

import 'package:firebase_analytics/firebase_analytics.dart';

class AnalyticsService {
  AnalyticsService({FirebaseAnalytics? analytics})
      : _analytics = analytics ?? FirebaseAnalytics.instance;

  final FirebaseAnalytics _analytics;

  FirebaseAnalyticsObserver get observer => FirebaseAnalyticsObserver(analytics: _analytics);

  Future<void> logExpenseAdded({double? amount, String? category}) {
    return _analytics.logEvent(
      name: 'expense_added',
      parameters: {
        if (amount != null) 'amount': amount,
        if (category != null) 'category': category,
      },
    );
  }

  Future<void> logIncomeAdded({double? amount, String? source}) {
    return _analytics.logEvent(
      name: 'income_added',
      parameters: {
        if (amount != null) 'amount': amount,
        if (source != null) 'source': source,
      },
    );
  }

  Future<void> logBudgetUpdated(double? limit) {
    return _analytics.logEvent(name: 'budget_updated', parameters: {'limit': limit});
  }

  Future<void> logReceiptScanned() {
    return _analytics.logEvent(name: 'receipt_scanned');
  }

  Future<void> logGoalCreated({double? target}) {
    return _analytics.logEvent(name: 'goal_created', parameters: {'targetAmount': target});
  }

  Future<void> logAuthEvent(String eventName) {
    return _analytics.logEvent(name: eventName);
  }
}

class BotResponses {
  static String expenseAdded(double amount, String category, DateTime date) =>
      "Added PKR ${amount.toStringAsFixed(0)} to $category on ${date.toLocal().toString().split(' ')[0]}.";

  static String incomeAdded(double amount, String category, DateTime date) =>
      "Recorded income of PKR ${amount.toStringAsFixed(0)} under $category.";

  static String balance(double balance) =>
      "Your current balance is PKR ${balance.toStringAsFixed(0)}.";

  static String todaySpent(double amount) =>
      "You have spent PKR ${amount.toStringAsFixed(0)} today.";

  static String monthSpent(double amount) =>
      "You have spent PKR ${amount.toStringAsFixed(0)} this month.";

    static String analyticsSummary(double thisMonth, double lastMonth, double pctChange) {
        final pctText = pctChange.abs().toStringAsFixed(0);
        final trend = pctChange == 0
                ? "the same as last month"
                : (pctChange > 0 ? "$pctText% more compared to last month" : "$pctText% less compared to last month");
        return "You spent PKR ${thisMonth.toStringAsFixed(0)} this month. That is $trend.";
    }

  static String categorySpent(String category, double amount) =>
      "You have spent PKR ${amount.toStringAsFixed(0)} on $category this month.";

  static String latestTransactions(List<String> formatted) =>
      "Here are your recent transactions:\n${formatted.join("\n")}";

  static String budgetStatus(double limit, double spent, double remaining) =>
      "Budget limit: PKR ${limit.toStringAsFixed(0)}\nSpent: PKR ${spent.toStringAsFixed(0)}\nRemaining: PKR ${remaining.toStringAsFixed(0)}.";

  static String askForAmount() => "How much was the amount?";
  static String askForCategory() => "Which category should I use? (Food, Transport, Utilities, etc.)";
  static String help() =>
      "I can help you add expenses, add income, show today’s/month’s spending, show category spending, show recent transactions, and show your remaining budget.";

  static String unknown() => "Sorry, I didn't understand that. Try: 'Add 500 for food' or 'How much did I spend today?'.";
}

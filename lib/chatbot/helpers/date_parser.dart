class DateParser {
  static DateTime extractDate(String text) {
    final lower = text.toLowerCase();
    final now = DateTime.now();

    if (lower.contains("yesterday")) {
      return now.subtract(const Duration(days: 1));
    }

    return now;
  }
}

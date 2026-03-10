class LimitParser {
  static int extractLimit(String text) {
    final regex = RegExp(r'last\s+(\d+)');
    final match = regex.firstMatch(text.toLowerCase());
    if (match != null) return int.tryParse(match.group(1)!) ?? 5;
    return 5;
  }
}

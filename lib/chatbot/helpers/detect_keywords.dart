class KeywordHelper {
  static bool containsAny(String text, List<String> words) {
    final lower = text.toLowerCase();
    return words.any((w) => lower.contains(w));
  }
}

class CategoryHelper {
  static final Map<String, List<String>> categorySynonyms = {
    "food": ["food", "grocery", "groceries", "dining", "restaurant", "meal"],
    "transport": ["transport", "fuel", "petrol", "diesel", "uber", "careem", "ride"],
    "utilities": ["utilities", "electricity", "water", "gas", "internet", "bill"],
    "shopping": ["shopping", "clothes", "dress", "shoes", "fashion"],
    "entertainment": ["entertainment", "movies", "cinema", "music", "streaming", "netflix"],
    "health": ["health", "medicine", "doctor", "pharmacy", "hospital"],
    "education": ["education", "school", "fees", "books"],
    "salary": ["salary", "income", "paycheck", "earnings"],
    "misc": ["misc", "other", "general"]
  };

  static String? detectCategory(String text) {
    final cleaned = text.toLowerCase();
    for (final entry in categorySynonyms.entries) {
      for (final word in entry.value) {
        if (cleaned.contains(word)) return entry.key;
      }
    }
    return null;
  }

  static List<String> getAllCategoryNames() {
    return categorySynonyms.keys.toList();
  }
}

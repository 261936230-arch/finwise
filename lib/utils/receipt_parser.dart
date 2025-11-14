// Public helper to extract the total amount from OCR'd receipt text.
// This is intentionally a pure function so it can be unit-tested independently
// of the UI.
double? extractTotalAmount(String ocrText) {
  if (ocrText.trim().isEmpty) return null;

  // Split into lines
  final lines = ocrText
      .split(RegExp(r'\r?\n'))
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty)
      .toList();
  if (lines.isEmpty) return null;

  // Regex to match numbers: 123, 1,234, 1234.50, etc.
  final numberRegex = RegExp(r'[0-9,]+(?:\.[0-9]+)?');

  // Step 1: Look for lines with total-related keywords (case-insensitive)
  final totalKeywords = ['total', 'grand total', 'amount', 'net', 'payable', 'due', 'balance'];
  final candidateLines = <String>[];

  for (final line in lines) {
    final lowerLine = line.toLowerCase();
    for (final keyword in totalKeywords) {
      if (lowerLine.contains(keyword)) {
        candidateLines.add(line);
        break;
      }
    }
  }

  // Step 2: From candidate lines (starting from bottom), extract the last number
  if (candidateLines.isNotEmpty) {
    for (int i = candidateLines.length - 1; i >= 0; i--) {
      final line = candidateLines[i];
      final matches = numberRegex.allMatches(line).toList();
      if (matches.isNotEmpty) {
        final lastMatch = matches.last;
        final numStr = lastMatch.group(0);
        if (numStr != null) {
          final cleaned = numStr.replaceAll(',', '');
          final value = double.tryParse(cleaned);
          if (value != null && value > 0) return value;
        }
      }
    }
  }

  // Step 3: Fallback - look at last 5-8 lines and pick the largest number
  final lastLines = lines.length > 8 ? lines.sublist(lines.length - 8) : lines;
  double? largestAmount;

  for (final line in lastLines) {
    final matches = numberRegex.allMatches(line);
    for (final match in matches) {
      final numStr = match.group(0);
      if (numStr != null) {
        final cleaned = numStr.replaceAll(',', '');
        final value = double.tryParse(cleaned);
        if (value != null && value > 0) {
          if (largestAmount == null || value > largestAmount) largestAmount = value;
        }
      }
    }
  }

  return largestAmount;
}

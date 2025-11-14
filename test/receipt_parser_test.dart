import 'package:flutter_test/flutter_test.dart';
import 'package:finwise_app/utils/receipt_parser.dart';

void main() {
  group('extractTotalAmount', () {
    test('finds total from explicit total line', () {
      final text = '''
Store ABC
Items 3
Subtotal 12.50
Total 15.00
Thank you
''';

      final v = extractTotalAmount(text);
      expect(v, 15.00);
    });

    test('picks largest number from last lines when no keywords', () {
      final text = '''
Some Store
Item A 2.00
Item B 3.00
Discount 1.00
Grand total 100.00
''';

      // although contains 'Grand total' this should still pick 100.00
      final v = extractTotalAmount(text);
      expect(v, 100.00);
    });

    test('handles numbers with commas and decimals', () {
      final text = 'Subtotal 1,234.56\nTotal 2,345.67\n';
      final v = extractTotalAmount(text);
      expect(v, 2345.67);
    });

    test('returns null when no numbers', () {
      final text = 'No amounts here\nJust text';
      final v = extractTotalAmount(text);
      expect(v, isNull);
    });
  });
}

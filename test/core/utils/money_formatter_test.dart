import 'package:bonde/core/utils/money_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MoneyFormatter.format', () {
    test('formats positive amount with thousands separators', () {
      expect(MoneyFormatter.format('1250.00'), '₦1,250.00');
    });

    test('formats zero', () {
      expect(MoneyFormatter.format('0'), '₦0.00');
    });

    test('uses custom prefix', () {
      expect(MoneyFormatter.format('99.50', prefix: '\$'), r'$99.50');
    });

    test('returns raw string for unparseable input', () {
      expect(MoneyFormatter.format('n/a'), '₦n/a');
    });
  });

  group('MoneyFormatter.compact', () {
    test('compacts large amounts with prefix', () {
      expect(MoneyFormatter.compact('1200000.00'), '₦1.2M');
    });
  });
}

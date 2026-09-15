import 'package:bonde/core/utils/date_helpers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DateHelpers.relative', () {
    test('returns Today for now', () {
      expect(DateHelpers.relative(DateTime.now()), 'Today');
    });

    test('returns Yesterday for one day ago', () {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      expect(DateHelpers.relative(yesterday), 'Yesterday');
    });

    test('returns day count for recent', () {
      final three = DateTime.now().subtract(const Duration(days: 3));
      expect(DateHelpers.relative(three), '3 days ago');
    });
  });

  group('DateHelpers.short', () {
    test('renders dd MMM yyyy', () {
      expect(
        DateHelpers.short(DateTime(2026, 9, 12)),
        '12 Sep 2026',
      );
    });
  });
}
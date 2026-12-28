import 'package:bonde/features/home/data/home_models.dart';
import 'package:bonde/features/home/presentation/widgets/home_insight_copy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime.utc(2026, 12, 26);
  CardSpend budget({String? cap = '80000.00', String used = '20000.00'}) =>
      CardSpend(
        spent: '999999.99',
        limit: '1.00',
        monthlyBudget: cap,
        monthlySpent: used,
        periodStart: DateTime.utc(2026, 12),
        resetAt: DateTime.utc(2027),
      );
  test('uses matching wallet metrics rather than mismatched card cohorts', () {
    expect(
      homeInsightBody(budget(), now: now),
      "You've used 25% of your monthly wallet budget, with 6 days left.",
    );
  });
  test('uses exact decimal amounts and keeps real over-budget percentages', () {
    expect(
      homeInsightBody(
        budget(cap: '0.30', used: '0.60'),
        now: now,
      ),
      contains('200%'),
    );
    expect(
      homeInsightBody(
        budget(cap: '9999999999999.99', used: '9999999999999.99'),
        now: now,
      ),
      contains('100%'),
    );
  });
  test(
    'UTC cutoff handles one remaining day and refuses expired cached data',
    () {
      expect(
        homeInsightBody(budget(), now: DateTime.utc(2026, 12, 31, 12)),
        contains('1 day left'),
      );
      expect(
        homeInsightBody(budget(), now: DateTime.utc(2027)),
        contains('out of date'),
      );
    },
  );
  for (final cap in [null, '0.00', '-1.00', 'invalid']) {
    test('missing or invalid budget $cap retains separate truthful totals', () {
      final copy = homeInsightBody(budget(cap: cap), now: now);
      expect(copy, contains('Card purchases this month:'));
      expect(copy, contains('Active monthly card budgets:'));
      expect(copy, isNot(contains('%')));
    });
  }
  test(
    'legacy data has no invented days and unavailable data is distinct from zero',
    () {
      expect(homeInsightBody(CardSpend.none), contains('Set a card budget'));
      expect(homeInsightBody(CardSpend.none), isNot(contains('days')));
      expect(homeInsightBody(null), contains('unavailable'));
    },
  );
}

import 'package:bonde/features/cards/presentation/widgets/card_history_description.dart';
import 'package:flutter_test/flutter_test.dart';
import 'cards_samples.dart';

void main() {
  test(
    'creation describes the original merchant rather than later rule changes',
    () {
      final created = sampleHistory(id: 'create', event: 'create');
      final merchant = sampleHistory(id: 'merchant', event: 'merchant.add')
          .copyWith(
            createdAt: created.createdAt.add(const Duration(seconds: 1)),
            changes: {
              'merchant': {'merchantName': 'Amazon'},
            },
          );
      final edited = sampleHistory(
        id: 'edit',
        event: 'rules.update',
      ).copyWith(createdAt: created.createdAt.add(const Duration(days: 1)));
      final later = sampleHistory(id: 'later', event: 'merchant.add').copyWith(
        createdAt: created.createdAt.add(const Duration(days: 2)),
        changes: {
          'merchant': {'merchantName': 'Netflix'},
        },
      );
      expect(
        cardHistoryDescription(created, [later, edited, merchant, created]),
        'Initial setup — locked to Amazon',
      );
    },
  );
  test('limit subtitle describes actual direction and currency', () {
    final entry = sampleHistory(event: 'limit').copyWith(
      changes: {
        'currency': 'USD',
        'before': {'maxSpendLimit': '50.00'},
        'after': {'maxSpendLimit': '100.00'},
      },
    );
    expect(
      cardHistoryDescription(entry, [entry]),
      r'Spending ceiling raised $50 → $100',
    );
    final lowered = entry.copyWith(
      changes: {
        'before': {'maxSpendLimit': '100.00'},
        'after': {'maxSpendLimit': '50.00'},
      },
    );
    expect(
      cardHistoryDescription(lowered, [lowered]),
      'Spending ceiling lowered ₦100 → ₦50',
    );
  });
  test('pause uses its recorded reason with a truthful manual fallback', () {
    final pause = sampleHistory(
      event: 'pause',
    ).copyWith(changes: {'reason': 'Suspicious concurrent login attempt'});
    expect(
      cardHistoryDescription(pause, [pause]),
      'Suspicious concurrent login attempt',
    );
    expect(
      cardHistoryDescription(pause.copyWith(changes: {}), []),
      'Paused by primary owner',
    );
    final resume = sampleHistory(event: 'resume');
    expect(cardHistoryDescription(resume, [resume]), 'By primary owner');
  });
}

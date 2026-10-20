import 'package:bonde/features/transactions/data/transaction_filter.dart';
import 'package:bonde/features/transactions/data/transaction_record.dart';
import 'package:flutter_test/flutter_test.dart';
import 'transaction_samples.dart';

void main() {
  TransactionRecord record({
    String type = 'PAYMENT',
    String status = 'SUCCESS',
    String approval = 'APPROVED',
    String? category,
    DateTime? time,
  }) => TransactionRecord.fromJson({
    ...transactionJson(
      type: type,
      status: status,
      approval: approval,
      metadata: {'walletCategory': ?category},
    ),
    if (time != null) 'createdAt': time.toIso8601String(),
  });

  test('default filter includes credits, debits and declined transactions', () {
    const filter = TransactionFilter();
    expect(filter.isDefault, true);
    expect(filter.matches(record(type: 'DEPOSIT')), true);
    expect(filter.matches(record(approval: 'DECLINED')), true);
  });

  test(
    'direction uses recorded type and completed requires settlement and approval',
    () {
      const inflow = TransactionFilter(direction: TransactionDirection.inflow);
      expect(inflow.matches(record(type: 'DEPOSIT')), true);
      expect(inflow.matches(record()), false);
      const completed = TransactionFilter(
        status: TransactionFilterStatus.completed,
      );
      expect(completed.matches(record()), true);
      expect(completed.matches(record(approval: 'PENDING')), false);
      expect(completed.matches(record(approval: 'DECLINED')), false);
      expect(
        const TransactionFilter(
          status: TransactionFilterStatus.pending,
        ).matches(record(status: 'PENDING')),
        true,
      );
      expect(
        const TransactionFilter(
          status: TransactionFilterStatus.failed,
        ).matches(record(status: 'FAIL')),
        true,
      );
    },
  );

  test('date range includes both full local calendar days', () {
    final filter = TransactionFilter(
      startDate: DateTime(2026, 10, 15),
      endDate: DateTime(2026, 10, 16),
    );
    expect(filter.matches(record(time: DateTime(2026, 10, 15))), true);
    expect(
      filter.matches(record(time: DateTime(2026, 10, 16, 23, 59, 59, 999))),
      true,
    );
    expect(filter.matches(record(time: DateTime(2026, 10, 14, 23, 59))), false);
    expect(filter.matches(record(time: DateTime(2026, 10, 17))), false);
    expect(
      filter.matches(record(time: DateTime(2026, 10, 16, 23).toUtc())),
      true,
    );
  });

  test('open-ended date ranges apply independently', () {
    expect(
      TransactionFilter(
        startDate: DateTime(2026, 10, 16),
      ).matches(record(time: DateTime(2026, 10, 15))),
      false,
    );
    expect(
      TransactionFilter(
        endDate: DateTime(2026, 10, 16),
      ).matches(record(time: DateTime(2026, 10, 15))),
      true,
    );
  });

  test('categories use persisted wallet metadata including existing codes', () {
    for (final entry in {
      TransactionCategory.transport: 'TRAVEL',
      TransactionCategory.utilities: 'ELECTRICITY',
      TransactionCategory.dining: 'DINING',
      TransactionCategory.health: 'HEALTH',
      TransactionCategory.shopping: 'SHOPPING',
      TransactionCategory.groceries: 'GROCERIES',
    }.entries) {
      final filter = TransactionFilter(category: entry.key);
      expect(filter.matches(record(category: entry.value)), true);
      expect(filter.matches(record()), false);
    }
    final genericCategory = TransactionRecord.fromJson(
      transactionJson(metadata: {'category': 'dining'}),
    );
    expect(
      const TransactionFilter(
        category: TransactionCategory.dining,
      ).matches(genericCategory),
      true,
    );
  });

  test('every selected constraint must match', () {
    final filter = TransactionFilter(
      startDate: DateTime(2026, 10, 16),
      endDate: DateTime(2026, 10, 16),
      direction: TransactionDirection.outflow,
      status: TransactionFilterStatus.completed,
      category: TransactionCategory.shopping,
    );
    expect(filter.matches(record(category: 'SHOPPING')), true);
    expect(
      filter.matches(record(type: 'DEPOSIT', category: 'SHOPPING')),
      false,
    );
    expect(
      filter.matches(record(status: 'PENDING', category: 'SHOPPING')),
      false,
    );
    expect(filter.matches(record(category: 'GROCERIES')), false);
  });
}

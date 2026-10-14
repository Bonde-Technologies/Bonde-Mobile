import 'package:bonde/features/home/data/home_models.dart';
import 'package:bonde/features/wallet/data/wallet_insights.dart';
import 'package:flutter_test/flutter_test.dart';

WalletActivity row(
  String amount,
  DateTime date, {
  String currency = 'NGN',
  HomeTransactionStatus status = HomeTransactionStatus.success,
  HomeTransactionType type = HomeTransactionType.payment,
}) => WalletActivity(
  HomeTransaction(
    id: 'tx',
    type: type,
    status: status,
    approvalStatus: HomeApprovalStatus.approved,
    amount: amount,
    currency: currency,
    createdAt: date,
  ),
  null,
);
void main() {
  test(
    'week runs Monday to next Monday and excludes pending, deposits and other currencies',
    () {
      final window = AnalyticsWindow.forPeriod(
        AnalyticsPeriod.week,
        DateTime(2026, 10, 14),
      );
      expect(window.start, DateTime(2026, 10, 12));
      expect(window.end, DateTime(2026, 10, 19));
      expect(
        window.spend([
          row('0.10', DateTime(2026, 10, 12)),
          row('0.20', DateTime(2026, 10, 18)),
          row('9.00', DateTime(2026, 10, 19)),
          row('9.00', DateTime(2026, 10, 12), currency: 'USD'),
          row(
            '9.00',
            DateTime(2026, 10, 12),
            status: HomeTransactionStatus.pending,
          ),
          row(
            '9.00',
            DateTime(2026, 10, 12),
            type: HomeTransactionType.deposit,
          ),
        ], 'NGN'),
        30,
      );
    },
  );
  test('month compares with the prior calendar month across year boundary', () {
    final window = AnalyticsWindow.forPeriod(
      AnalyticsPeriod.month,
      DateTime(2026, 1, 10),
    );
    expect(window.previousStart, DateTime(2025, 12));
    expect(window.end, DateTime(2026, 2));
    expect(
      window.spend(
        [
          row('10.00', DateTime(2025, 12, 31)),
          row('20.00', DateTime(2026, 1, 1)),
        ],
        'NGN',
        previous: true,
      ),
      1000,
    );
  });
  test(
    'allocation retains card type and shows over-budget percentage without negative remaining',
    () {
      final allocation = WalletAllocation.fromJson({
        'id': 'card',
        'cardName': 'Alpha',
        'last4': '4242',
        'monthlyLimit': '100.00',
        'spent': '120.25',
        'lockTypes': ['BUDGET'],
      });
      expect(allocation.remaining, '0.00');
      expect(allocation.percent, 120);
      expect(allocation.progress, 1);
      expect(allocation.variant.label, 'Budget-Locked');
    },
  );
  test('category comes from metadata without changing transaction details', () {
    final activity = WalletActivity.fromJson({
      'id': 'tx',
      'type': 'PAYMENT',
      'status': 'SUCCESS',
      'approvalStatus': 'APPROVED',
      'amount': '1.25',
      'currency': 'NGN',
      'createdAt': '2026-10-14T00:00:00Z',
      'metadata': {
        'walletCategory': 'DINING',
        'providerReference': 'provider-1',
      },
    });
    expect(activity.category, SpendingCategory.dining);
    expect(activity.transaction.amount, '1.25');
  });
}

import 'package:bonde/features/transactions/data/transaction_record.dart';
import 'package:flutter_test/flutter_test.dart';
import 'transaction_design_samples.dart';
import 'transaction_samples.dart';

void main() {
  test('card creation receipt shows the inclusive charge as a debit', () {
    final record = TransactionRecord.fromJson({
      ...transactionJson(type: 'PAYMENT'),
      'amount': '1000.00',
      'metadata': {
        'transactionType': 'CARD_CREATION',
        'paymentMethod': 'BONDE Wallet',
        'fee': '1000.00',
      },
    });
    expect(record.title, 'Card creation');
    expect(record.typeLabel, 'Card creation');
    expect(record.signedAmount, '-₦1,000.00');
    expect(
      record.details.singleWhere((r) => r.label == 'Total paid').value,
      '₦1,000.00',
    );
  });

  test(
    'deposit details and receipts distinguish gross transfer, Bonde fee, provider fee, VAT and net credit',
    () {
      final record = TransactionRecord.fromJson({
        ...transactionJson(type: 'DEPOSIT'),
        'amount': '10000.00',
        'metadata': {
          'amountTransferred': '10424.12',
          'totalPaidBySender': '10424.12',
          'depositFee': '200.00',
          'flutterwaveFee': '208.48',
          'providerVat': '15.64',
          'additionalProviderFee': '0.00',
        },
      });
      for (final rows in [record.details, record.receiptDetails]) {
        expect(
          rows.singleWhere((r) => r.label == 'Amount transferred').value,
          '₦10,424.12',
        );
        expect(
          rows.singleWhere((r) => r.label == 'Bonde deposit fee (2%)').value,
          '₦200.00',
        );
        expect(
          rows.singleWhere((r) => r.label == 'Flutterwave fee (2%)').value,
          '₦208.48',
        );
        expect(
          rows
              .singleWhere((r) => r.label == 'VAT on Flutterwave fee (7.5%)')
              .value,
          '₦15.64',
        );
        expect(
          rows.singleWhere((r) => r.label == 'Amount credited').value,
          '₦10,000.00',
        );
      }
    },
  );

  test('approval pending cannot produce a successful receipt', () {
    expect(transaction(approval: 'PENDING').statusLabel, 'Pending');
    expect(transaction(status: 'PENDING').statusLabel, 'Pending');
    expect(transaction(approval: 'DECLINED').statusLabel, 'Declined');
    expect(transaction(status: 'FAIL').statusLabel, 'Failed');
  });
  test('amount direction is based on transaction type, not a description', () {
    expect(transaction(description: 'Refund').signedAmount, '-₦5,000.00');
    final credit = TransactionRecord.fromJson({
      ...transactionJson(type: 'DEPOSIT'),
      'currency': 'USD',
      'amount': '75.00',
    });
    expect(credit.signedAmount, '+\$75.00');
    expect(credit.amount, '75.00');
  });
  test(
    'card returns use the server credit direction in details and receipts',
    () {
      final returned = TransactionRecord.fromJson({
        ...transactionJson(type: 'TRANSFER'),
        'isIncoming': true,
        'amount': '84.62',
      });
      expect(returned.signedAmount, '+₦84.62');
      expect(
        returned.details.any((row) => row.label == 'Amount credited'),
        isTrue,
      );
      expect(returned.details.any((row) => row.label == 'Total paid'), isFalse);
      final allocated = TransactionRecord.fromJson({
        ...transactionJson(type: 'TRANSFER'),
        'isIncoming': false,
        'amount': '100.00',
      });
      expect(allocated.signedAmount, '-₦100.00');
      expect(allocated.details.any((row) => row.label == 'Total paid'), isTrue);
    },
  );
  for (final kind in [
    'PAYMENT_REVERSAL',
    'PREMIUM_SUBSCRIPTION',
    'AI_CREDIT_PURCHASE',
    'AI_CREDIT_REFUND',
  ]) {
    test(
      '$kind renders only supplied fields and never raw provider metadata',
      () {
        final record = TransactionRecord.fromJson(
          transactionJson(
            metadata: {
              'transactionType': kind,
              'originalTransactionId': 'original-id',
              'plan': 'Premium',
              'package': 'Starter Pack',
              'creditsPurchased': '500 credits',
              'providerSecret': 'never-render-this',
            },
          ),
        );
        final values = record.details.map((row) => row.value).toList();
        expect(values, isNot(contains('never-render-this')));
        expect(record.details.any((row) => row.label == 'Tax'), false);
        expect(record.typeLabel, isNot('Payment'));
        expect(record.details.first.value, record.typeLabel);
      },
    );
  }
  test('missing metadata supports existing wallet and card transactions', () {
    final json = transactionJson()..remove('metadata');
    expect(TransactionRecord.fromJson(json).details.map((row) => row.value), [
      'Payment',
      'Selected purchase',
      '₦5,000.00',
    ]);
  });
  for (final kind in designKinds) {
    test('$kind has its own design breakdown and a truthful total', () {
      final record = designTransaction(kind);
      expect(record.kind, kind);
      expect(record.details.first.value, record.typeLabel);
      expect(record.details.where((row) => row.emphasized), isNotEmpty);
      expect(
        record.details.any((row) => row.value.contains('Selected transaction')),
        false,
      );
      expect(
        designTransaction(
          kind,
          status: 'PENDING',
        ).details.any((row) => row.highlight),
        false,
      );
      expect(
        designTransaction(
          kind,
          status: 'FAIL',
        ).details.any((row) => row.highlight),
        false,
      );
    });
  }
  test(
    'receipt contains a summary rather than the activity/card breakdown',
    () {
      final record = designTransaction('ONE_TIME_PURCHASE');
      expect(record.receiptDetails.map((row) => row.label), [
        'Transaction type',
        'Merchant',
        'Item',
      ]);
      expect(record.details.any((row) => row.label == 'Shipping'), true);
      expect(record.card!.last4, '9057');
      expect(record.card!.status, 'Destroyed');
    },
  );
  test('card snapshots never render full PANs as last four digits', () {
    final record = TransactionRecord.fromJson(
      transactionJson(
        metadata: {
          'card': {'name': 'Card', 'last4': '1234567890123456'},
        },
      ),
    );
    expect(record.card, isNull);
  });
}

import 'package:bonde/features/transactions/data/transaction_record.dart';

const designKinds = [
  'ONE_TIME_PURCHASE',
  'SUBSCRIPTION_RENEWAL',
  'ONLINE_SERVICE_PAYMENT',
  'WALLET_FUNDING',
  'PURCHASE_REFUND',
  'PREMIUM_SUBSCRIPTION',
  'PAYMENT_REVERSAL',
  'AI_CREDIT_PURCHASE',
  'AI_CREDIT_REFUND',
];

TransactionRecord designTransaction(String kind, {String status = 'SUCCESS'}) {
  final metadata = <String, dynamic>{
    'transactionType': kind,
    'transactionReference': 'BND-20261016-001',
    ...switch (kind) {
      'ONE_TIME_PURCHASE' => {
        'merchant': 'Amazon',
        'item': 'Sony WH-1000XM5',
        'itemPrice': '349.00',
        'shipping': '0.00',
        'card': {
          'name': 'Purchase Card',
          'last4': '9057',
          'type': 'Self-Destruct',
          'origin': 'Created for this purchase',
          'status': 'Destroyed',
        },
      },
      'SUBSCRIPTION_RENEWAL' => {
        'displayTitle': 'Adobe Creative Cloud',
        'service': 'Adobe',
        'plan': 'Creative Cloud',
        'billingPeriod': 'October 16 – November 15, 2026',
        'renewalAmount': '59.99',
        'nextRenewalDate': 'November 16, 2026',
        'card': {
          'name': 'Software Card',
          'last4': '4821',
          'type': 'Merchant-Locked',
          'origin': 'Existing card',
          'status': 'Active',
        },
      },
      'ONLINE_SERVICE_PAYMENT' => {
        'merchant': 'Example Booking Service',
        'service': 'Hotel reservation',
        'bookingReference': 'BK-482910',
        'serviceAmount': '180.00',
        'taxesAndFees': '20.00',
        'card': {
          'name': 'Travel Card',
          'last4': '4821',
          'type': 'Merchant-Locked',
          'origin': 'Existing card',
          'status': 'Active',
        },
      },
      'WALLET_FUNDING' => {
        'fundingMethod': 'Bank transfer',
        'sender': 'Abbey Oseni',
        'amountTransferred': '100000.00',
        'fundingFeeRate': '2%',
        'fundingFee': '2000.00',
        'totalPaidBySender': '102000.00',
      },
      'PURCHASE_REFUND' => {
        'merchant': 'Amazon',
        'originalPurchase': 'Sony WH-1000XM5',
        'originalTransactionId': 'BND-20261016-008',
        'originalAmount': '349.00',
        'destination': 'BONDE Wallet',
      },
      'PREMIUM_SUBSCRIPTION' => {
        'serviceProvider': 'BONDE',
        'plan': 'Premium',
        'billingFrequency': 'Monthly',
        'planPrice': '15000.00',
        'tax': '0.00',
        'subscriptionStartDate': 'October 16, 2026',
        'nextBillingDate': 'November 16, 2026',
      },
      'PAYMENT_REVERSAL' => {
        'merchant': 'Example Store',
        'originalTransactionId': 'BND-20261016-008',
        'originalAmount': '75.00',
        'reason': 'Payment reversed',
        'destination': 'BONDE Wallet',
      },
      'AI_CREDIT_PURCHASE' => {
        'package': 'Starter Pack',
        'creditsPurchased': '500 credits',
        'bonusCredits': '50 credits',
        'totalCredits': '550 credits',
        'packagePrice': '5000.00',
        'paymentMethod': 'BONDE Wallet',
      },
      'AI_CREDIT_REFUND' => {
        'package': 'Starter Pack',
        'originalTransactionId': 'BND-20261016-014',
        'originalAmount': '5000.00',
        'destination': 'BONDE Wallet',
        'creditAdjustment': 'Based on refund policy',
      },
      _ => <String, dynamic>{},
    },
  };
  return TransactionRecord.fromJson({
    'id': 'design-$kind',
    'type':
        [
          'WALLET_FUNDING',
          'PURCHASE_REFUND',
          'PAYMENT_REVERSAL',
          'AI_CREDIT_REFUND',
        ].contains(kind)
        ? 'DEPOSIT'
        : 'PAYMENT',
    'status': status,
    'approvalStatus': 'APPROVED',
    'amount': switch (kind) {
      'SUBSCRIPTION_RENEWAL' => '59.99',
      'ONLINE_SERVICE_PAYMENT' => '200.00',
      'WALLET_FUNDING' => '100000.00',
      'PREMIUM_SUBSCRIPTION' => '15000.00',
      'PAYMENT_REVERSAL' => '75.00',
      'AI_CREDIT_PURCHASE' || 'AI_CREDIT_REFUND' => '5000.00',
      _ => '349.00',
    },
    'currency':
        [
          'WALLET_FUNDING',
          'PREMIUM_SUBSCRIPTION',
          'AI_CREDIT_PURCHASE',
          'AI_CREDIT_REFUND',
        ].contains(kind)
        ? 'NGN'
        : 'USD',
    'createdAt': '2026-10-16T13:30:00Z',
    'description': 'Selected transaction',
    'metadata': metadata,
  });
}

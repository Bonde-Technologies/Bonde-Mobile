import '../../../core/utils/money_formatter.dart';

/// Owned transaction response. Money remains a decimal string throughout.
class TransactionRecord {
  TransactionRecord.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      type = json['type'] as String,
      status = json['status'] as String,
      approvalStatus = json['approvalStatus'] as String? ?? 'PENDING',
      amount = json['amount'] as String,
      currency = json['currency'] as String,
      createdAt = DateTime.parse(json['createdAt'] as String),
      description = json['description'] as String?,
      frequency = json['frequency'] as String?,
      metadata = Map<String, dynamic>.unmodifiable(
        json['metadata'] as Map<String, dynamic>? ?? {},
      );

  final String id, type, status, approvalStatus, amount, currency;
  final DateTime createdAt;
  final String? description, frequency;
  final Map<String, dynamic> metadata;

  String? field(String key) {
    final value = metadata[key];
    return value is String && value.trim().isNotEmpty ? value.trim() : null;
  }

  String get kind {
    final value = field('transactionType');
    return const {
          'PAYMENT_REVERSAL',
          'PREMIUM_SUBSCRIPTION',
          'AI_CREDIT_PURCHASE',
          'AI_CREDIT_REFUND',
        }.contains(value)
        ? value!
        : type;
  }

  bool get isCredit => type == 'DEPOSIT';
  String get statusLabel {
    if (status == 'FAIL') return 'Failed';
    if (approvalStatus == 'DECLINED') return 'Declined';
    if (status == 'SUCCESS' && approvalStatus == 'APPROVED') {
      return 'Successful';
    }
    return 'Pending';
  }

  String get typeLabel => switch (kind) {
    'PAYMENT_REVERSAL' => 'Payment reversal',
    'PREMIUM_SUBSCRIPTION' => 'Premium subscription',
    'AI_CREDIT_PURCHASE' => 'AI credit purchase',
    'AI_CREDIT_REFUND' => 'AI credit refund',
    'DEPOSIT' => 'Deposit',
    'WITHDRAWAL' => 'Withdrawal',
    'TRANSFER' => 'Transfer',
    _ => 'Payment',
  };

  String get title => switch (kind) {
    'PAYMENT_REVERSAL' => 'Payment reversal',
    'PREMIUM_SUBSCRIPTION' => 'BONDE Premium',
    'AI_CREDIT_PURCHASE' => 'AI Credits',
    'AI_CREDIT_REFUND' => 'AI credit refund',
    _ => description?.trim().isNotEmpty == true ? description! : typeLabel,
  };

  String money(String value) => MoneyFormatter.format(
    value,
    prefix: switch (currency) {
      'NGN' => '₦',
      'USD' => '\$',
      'GBP' => '£',
      'EUR' => '€',
      _ => '$currency ',
    },
  );
  String get formattedAmount => money(amount);
  String get signedAmount => '${isCredit ? '+' : '-'}$formattedAmount';

  /// Explicit display allowlist: never render raw provider/checkout metadata.
  List<TransactionDetail> get details {
    final rows = <TransactionDetail>[
      TransactionDetail('Transaction type', typeLabel),
    ];
    void add(
      String label,
      String key, {
      bool copy = false,
      bool monetary = false,
    }) {
      final value = field(key);
      if (value != null) {
        rows.add(
          TransactionDetail(label, monetary ? money(value) : value, copy: copy),
        );
      }
    }

    if (description != null && description!.trim().isNotEmpty) {
      rows.add(TransactionDetail('Description', description!.trim()));
    }
    add('Merchant', 'merchant');
    switch (kind) {
      case 'PAYMENT_REVERSAL':
        add('Original transaction', 'originalTransactionId', copy: true);
        add('Original amount', 'originalAmount', monetary: true);
        rows.add(TransactionDetail('Amount reversed', formattedAmount));
        add('Reason', 'reason');
        add('Destination', 'destination');
      case 'PREMIUM_SUBSCRIPTION':
        add('Service provider', 'serviceProvider');
        add('Plan', 'plan');
        add('Billing frequency', 'billingFrequency');
        add('Plan price', 'planPrice', monetary: true);
        add('Tax', 'tax', monetary: true);
        add('Subscription start date', 'subscriptionStartDate');
        add('Next billing date', 'nextBillingDate');
      case 'AI_CREDIT_PURCHASE':
        add('Package', 'package');
        add('Credits purchased', 'creditsPurchased');
        add('Bonus credits', 'bonusCredits');
        add('Total credits added', 'totalCredits');
        add('Package price', 'packagePrice', monetary: true);
        add('Payment method', 'paymentMethod');
      case 'AI_CREDIT_REFUND':
        add('Original package', 'package');
        add('Original transaction', 'originalTransactionId', copy: true);
        add('Original amount', 'originalAmount', monetary: true);
        rows.add(TransactionDetail('Refund amount', formattedAmount));
        add('Refund destination', 'destination');
        add('Credit adjustment', 'creditAdjustment');
      default:
        add('Item', 'item');
        add('Payment method', 'paymentMethod');
        add('Bank', 'bankName');
        add('Recipient', 'accountName');
        add('Reason', 'reason');
    }
    return rows;
  }
}

class TransactionDetail {
  const TransactionDetail(this.label, this.value, {this.copy = false});
  final String label, value;
  final bool copy;
}

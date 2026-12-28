import 'package:intl/intl.dart';
import '../../../core/utils/money_formatter.dart';

/// Owned transaction response. Money remains a decimal string throughout.
class TransactionRecord {
  TransactionRecord.fromJson(
    Map<String, dynamic> json, {
    TransactionCardSummary? cardSummary,
  }) : id = json['id'] as String,
       cardId = json['cardId'] as String?,
       card =
           cardSummary ?? TransactionCardSummary.fromMetadata(json['metadata']),
       type = json['type'] as String,
       isIncoming = json['isIncoming'] as bool? ?? false,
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
  final bool isIncoming;
  final String? cardId;
  final TransactionCardSummary? card;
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
          'CARD_CREATION',
          'NEW_SUBSCRIPTION',
          'PAYMENT_REVERSAL',
          'PREMIUM_SUBSCRIPTION',
          'AI_CREDIT_PURCHASE',
          'AI_CREDIT_REFUND',
          'ONE_TIME_PURCHASE',
          'SUBSCRIPTION_RENEWAL',
          'ONLINE_SERVICE_PAYMENT',
          'WALLET_FUNDING',
          'PURCHASE_REFUND',
        }.contains(value)
        ? value!
        : type == 'DEPOSIT'
        ? 'WALLET_FUNDING'
        : type == 'PAYMENT' && field('bookingReference') != null
        ? 'ONLINE_SERVICE_PAYMENT'
        : type == 'PAYMENT' && field('item') != null
        ? 'ONE_TIME_PURCHASE'
        : type;
  }

  bool get isCredit => isIncoming || type == 'DEPOSIT';
  String get statusLabel {
    if (status == 'FAIL') return 'Failed';
    if (approvalStatus == 'DECLINED') return 'Declined';
    if (status == 'SUCCESS' && approvalStatus == 'APPROVED') {
      return 'Successful';
    }
    return 'Pending';
  }

  String get typeLabel => switch (kind) {
    'CARD_CREATION' => 'Card creation',
    'PAYMENT_REVERSAL' => 'Payment reversal',
    'PREMIUM_SUBSCRIPTION' => 'Premium subscription',
    'AI_CREDIT_PURCHASE' => 'AI credit purchase',
    'AI_CREDIT_REFUND' => 'AI credit refund',
    'ONE_TIME_PURCHASE' => 'One-time purchase',
    'NEW_SUBSCRIPTION' => 'New subscription',
    'SUBSCRIPTION_RENEWAL' => 'Subscription renewal',
    'ONLINE_SERVICE_PAYMENT' => 'Online service payment',
    'PURCHASE_REFUND' => 'Purchase refund',
    'WALLET_FUNDING' => 'Wallet funding',
    'DEPOSIT' => 'Deposit',
    'WITHDRAWAL' => 'Withdrawal',
    'TRANSFER' => 'Transfer',
    _ => 'Payment',
  };

  String get title => switch (kind) {
    'CARD_CREATION' => 'Card creation',
    'PAYMENT_REVERSAL' => 'Payment reversal',
    'PREMIUM_SUBSCRIPTION' => 'BONDE Premium',
    'AI_CREDIT_PURCHASE' => 'AI Credits',
    'AI_CREDIT_REFUND' => 'AI credit refund',
    'WALLET_FUNDING' => 'Wallet funding',
    'PURCHASE_REFUND' => 'Refund received',
    'ONE_TIME_PURCHASE' => field('item') ?? description ?? typeLabel,
    'NEW_SUBSCRIPTION' || 'SUBSCRIPTION_RENEWAL' =>
      field('displayTitle') ?? field('service') ?? description ?? typeLabel,
    'ONLINE_SERVICE_PAYMENT' => field('service') ?? description ?? typeLabel,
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

  String get reference => field('transactionReference') ?? id;
  bool get isDemo => metadata['demo'] == true;

  String get subtitle {
    final parts = switch (kind) {
      'ONE_TIME_PURCHASE' => [field('merchant'), typeLabel],
      'NEW_SUBSCRIPTION' || 'SUBSCRIPTION_RENEWAL' => [typeLabel],
      'ONLINE_SERVICE_PAYMENT' => [field('merchant')],
      'WALLET_FUNDING' => [field('fundingMethod') ?? field('paymentMethod')],
      'PURCHASE_REFUND' => [
        field('merchant'),
        field('originalPurchase') ?? field('item'),
      ],
      'PREMIUM_SUBSCRIPTION' => [typeLabel, field('billingFrequency')],
      'AI_CREDIT_PURCHASE' => ['Credit package purchase'],
      'AI_CREDIT_REFUND' => [field('package'), field('destination')],
      'PAYMENT_REVERSAL' => [field('merchant'), field('destination')],
      _ => [field('merchant'), typeLabel],
    };
    final populated = parts
        .whereType<String>()
        .where((value) => value.isNotEmpty)
        .toList();
    return populated.isEmpty ? typeLabel : populated.join(' · ');
  }

  /// Only supplied, allowlisted facts are displayed. Unknown prices, fees,
  /// card state and subscription dates are never filled with sample values.
  List<TransactionDetail> get details {
    final rows = <TransactionDetail>[
      TransactionDetail('Transaction type', typeLabel),
    ];
    void add(
      String label,
      String key, {
      bool monetary = false,
      bool highlight = false,
    }) {
      final value = field(key);
      if (value != null) {
        rows.add(
          TransactionDetail(
            label,
            monetary ? money(value) : _factDate(key, value),
            copy: key == 'originalTransactionId',
            emphasized: highlight,
            highlight: highlight && statusLabel == 'Successful',
          ),
        );
      }
    }

    void total(String label, {bool signed = false}) => rows.add(
      TransactionDetail(
        statusLabel == 'Successful' ? label : 'Transaction amount',
        signed && isCredit ? '+$formattedAmount' : formattedAmount,
        emphasized: true,
        highlight: statusLabel == 'Successful',
      ),
    );
    switch (kind) {
      case 'ONE_TIME_PURCHASE':
        add('Merchant', 'merchant');
        add('Item', 'item');
        add('Item price', 'itemPrice', monetary: true);
        add('Shipping', 'shipping', monetary: true);
        total('Total paid');
      case 'NEW_SUBSCRIPTION':
        add('Service', 'service');
        add('Plan', 'plan');
        add('Billing frequency', 'billingFrequency');
        add('Subscription price', 'subscriptionPrice', monetary: true);
        total('Total paid');
        add('Subscription start date', 'subscriptionStartDate');
        add('Next billing date', 'nextBillingDate');
      case 'SUBSCRIPTION_RENEWAL':
        add('Service', 'service');
        add('Plan', 'plan');
        add('Billing period', 'billingPeriod');
        add('Renewal amount', 'renewalAmount', monetary: true);
        total('Total paid');
        add('Next renewal date', 'nextRenewalDate');
      case 'ONLINE_SERVICE_PAYMENT':
        add('Merchant', 'merchant');
        add('Service', 'service');
        add('Booking reference', 'bookingReference');
        add('Service amount', 'serviceAmount', monetary: true);
        add('Taxes and fees', 'taxesAndFees', monetary: true);
        total('Total paid');
      case 'WALLET_FUNDING':
        add(
          'Funding method',
          field('fundingMethod') != null ? 'fundingMethod' : 'paymentMethod',
        );
        add('Sender', 'sender');
        add('Amount transferred', 'amountTransferred', monetary: true);
        add(
          field('depositFee') != null
              ? 'Bonde deposit fee (2%)'
              : field('fundingFeeRate') == null
              ? 'Funding fee'
              : 'Funding fee (${field('fundingFeeRate')})',
          field('depositFee') != null ? 'depositFee' : 'fundingFee',
          monetary: true,
        );
        add('Flutterwave fee (2%)', 'flutterwaveFee', monetary: true);
        add('VAT on Flutterwave fee (7.5%)', 'providerVat', monetary: true);
        if (field('providerFeePayable') != null &&
            field('providerFeePayable') != '0.00') {
          add(
            'Included provider fees awaiting confirmation',
            'providerFeePayable',
            monetary: true,
          );
        }
        if (field('additionalProviderFee') != '0.00') {
          add(
            'Additional provider charges',
            'additionalProviderFee',
            monetary: true,
          );
        }
        add('Total paid by sender', 'totalPaidBySender', monetary: true);
        total('Amount credited');
      case 'PURCHASE_REFUND':
        add('Merchant', 'merchant');
        add(
          'Original purchase',
          field('originalPurchase') != null ? 'originalPurchase' : 'item',
        );
        add('Original transaction', 'originalTransactionId');
        add('Original amount', 'originalAmount', monetary: true);
        total('Refund amount', signed: true);
        add('Refund destination', 'destination');
      case 'PAYMENT_REVERSAL':
        add('Merchant', 'merchant');
        add('Original transaction', 'originalTransactionId');
        add('Original amount', 'originalAmount', monetary: true);
        total('Amount reversed', signed: true);
        add('Reason', 'reason');
        add('Destination', 'destination');
      case 'PREMIUM_SUBSCRIPTION':
        add('Service provider', 'serviceProvider');
        add('Plan', 'plan');
        add('Billing frequency', 'billingFrequency');
        add('Plan price', 'planPrice', monetary: true);
        add('Tax', 'tax', monetary: true);
        add('Flutterwave fee (2%)', 'flutterwaveFee', monetary: true);
        add('VAT on Flutterwave fee (7.5%)', 'providerVat', monetary: true);
        total('Total charged');
        add('Subscription start date', 'subscriptionStartDate');
        add('Next billing date', 'nextBillingDate');
      case 'AI_CREDIT_PURCHASE':
        add('Package', 'package');
        add('Credits purchased', 'creditsPurchased');
        add('Bonus credits', 'bonusCredits');
        add('Total credits added', 'totalCredits', highlight: true);
        add('Package price', 'packagePrice', monetary: true);
        add('Flutterwave fee (2%)', 'flutterwaveFee', monetary: true);
        add('VAT on Flutterwave fee (7.5%)', 'providerVat', monetary: true);
        add('Payment method', 'paymentMethod');
        total('Total charged');
      case 'AI_CREDIT_REFUND':
        add('Original package', 'package');
        add('Original transaction', 'originalTransactionId');
        add('Original amount', 'originalAmount', monetary: true);
        total('Refund amount');
        add('Refund destination', 'destination');
        add('Credit adjustment', 'creditAdjustment');
      default:
        if (description?.trim().isNotEmpty == true) {
          rows.add(TransactionDetail('Description', description!.trim()));
        }
        add('Merchant', 'merchant');
        add('Payment method', 'paymentMethod');
        add('Bank', 'bankName');
        add('Recipient', 'accountName');
        add('Reason', 'reason');
        total(isCredit ? 'Amount credited' : 'Total paid');
    }
    return rows;
  }

  /// Receipts summarize the transaction, rather than duplicating its activity
  /// breakdown and card panel inside the paper.
  List<TransactionDetail> get receiptDetails {
    if ((kind == 'WALLET_FUNDING' && field('depositFee') != null) ||
        field('processingFee') != null) {
      return details;
    }
    final rows = <TransactionDetail>[
      TransactionDetail('Transaction type', typeLabel),
    ];
    final keys = switch (kind) {
      'PREMIUM_SUBSCRIPTION' => {
        'serviceProvider': 'Service provider',
        'plan': 'Plan',
      },
      'AI_CREDIT_PURCHASE' || 'AI_CREDIT_REFUND' => {'package': 'Package'},
      'WALLET_FUNDING' => {
        'fundingMethod': 'Funding method',
        'sender': 'Sender',
      },
      _ => {'merchant': 'Merchant', 'item': 'Item', 'service': 'Service'},
    };
    for (final entry in keys.entries) {
      final value = field(entry.key);
      if (value != null) rows.add(TransactionDetail(entry.value, value));
    }
    if (rows.length == 1 && description?.trim().isNotEmpty == true) {
      rows.add(TransactionDetail('Description', description!.trim()));
    }
    return rows;
  }
}

String _factDate(String key, String value) {
  if (!{
    'nextRenewalDate',
    'nextBillingDate',
    'subscriptionStartDate',
  }.contains(key)) {
    return value;
  }
  // Calendar-only metadata stays a calendar date;do not timezone-shift it.
  final date = DateTime.tryParse(value);
  return date == null ? value : DateFormat('MMM d, yyyy').format(date);
}

class TransactionDetail {
  const TransactionDetail(
    this.label,
    this.value, {
    this.copy = false,
    this.emphasized = false,
    this.highlight = false,
  });
  final String label, value;
  final bool copy, emphasized, highlight;
}

class TransactionCardSummary {
  const TransactionCardSummary({
    required this.name,
    required this.last4,
    this.type,
    this.origin,
    this.status,
  });
  final String name, last4;
  final String? type, origin, status;

  static TransactionCardSummary? fromMetadata(Object? metadata) {
    if (metadata is! Map) return null;
    final snapshot = metadata['card'] is Map ? metadata['card'] as Map : null;
    String? text(String nested, String flat) {
      final value = snapshot?[nested] ?? metadata[flat];
      return value is String && value.trim().isNotEmpty ? value.trim() : null;
    }

    final name = text('name', 'cardName');
    final last4 = text('last4', 'cardLast4');
    if (name == null || last4 == null || !RegExp(r'^\d{4}$').hasMatch(last4)) {
      return null;
    }
    return TransactionCardSummary(
      name: name,
      last4: last4,
      type: text('type', 'cardType'),
      origin: text('origin', 'cardOrigin'),
      status: text('status', 'cardStatus'),
    );
  }
}

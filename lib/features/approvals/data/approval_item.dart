import 'package:bonde/core/utils/date_helpers.dart';
import 'package:bonde/core/utils/money_formatter.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'approval_item.freezed.dart';

/// Backend `ApprovalStatus` values.
enum ApprovalStatus {
  @JsonValue('PENDING')
  pending,
  @JsonValue('APPROVED')
  approved,
  @JsonValue('DECLINED')
  declined,
}

/// Backend `TransactionFrequency` values.
enum ApprovalFrequency {
  @JsonValue('ONE_TIME')
  oneTime,
  @JsonValue('MONTHLY')
  monthly,
  @JsonValue('YEARLY')
  yearly,
}

/// Backend `TransactionType` values (drives the payment-details category).
enum ApprovalTransactionType {
  @JsonValue('DEPOSIT')
  deposit,
  @JsonValue('WITHDRAWAL')
  withdrawal,
  @JsonValue('PAYMENT')
  payment,
  @JsonValue('TRANSFER')
  transfer,
}

/// The four approval flows the UI can present, derived from the transaction's
/// real fields rather than a backend-issued code.
enum ApprovalKind { purchase, subscription, renewal, securityReview }

/// A transaction approval as returned by `GET /api/approvals[/:id]`, with the
/// owning transaction and its card flattened for the UI.
///
/// Display fields the reference designs need are derived, never stored:
/// [kind] comes from `thresholdWarning` / `isRecurring` / `nextOccurrenceDate`;
/// the avatar letter/color seed come from the title; the recurring estimate is
/// `amount` annualised.
@freezed
sealed class ApprovalItem with _$ApprovalItem {
  const ApprovalItem._();

  const factory ApprovalItem({
    required String id,
    required String transactionId,
    required ApprovalStatus status,
    String? notes,
    required DateTime createdAt,
    // --- transaction ---
    String? transactionDescription,
    ApprovalTransactionType? transactionType,
    required String amount,
    required String currency,
    required ApprovalFrequency frequency,
    required bool isRecurring,
    DateTime? nextOccurrenceDate,
    required bool thresholdWarning,
    // --- card ---
    String? cardNumberLast4,
    String? cardType,
    DateTime? cardCreatedAt,
    String? cardTotalSpent,
  }) = _ApprovalItem;

  factory ApprovalItem.fromJson(Map<String, dynamic> json) {
    final tx =
        (json['transaction'] as Map<String, dynamic>?) ??
        const <String, dynamic>{};
    final card =
        (json['card'] as Map<String, dynamic>?) ?? const <String, dynamic>{};
    return ApprovalItem(
      id: json['id'] as String,
      transactionId: json['transactionId'] as String,
      status: _statusFromWire(json['status'] as String?),
      notes: json['notes'] as String?,
      createdAt: _dateFromWire(json['createdAt']),
      transactionDescription: tx['description'] as String?,
      transactionType: _typeFromWire(tx['type'] as String?),
      amount: (tx['amount'] as String?) ?? '0.00',
      currency: (tx['currency'] as String?) ?? 'NGN',
      frequency: _frequencyFromWire(tx['frequency'] as String?),
      isRecurring: (tx['isRecurring'] as bool?) ?? false,
      nextOccurrenceDate: _optDateFromWire(tx['nextOccurrenceDate']),
      thresholdWarning: (tx['thresholdWarning'] as bool?) ?? false,
      cardNumberLast4: card['cardNumberLast4'] as String?,
      cardType: card['cardType'] as String?,
      cardCreatedAt: _optDateFromWire(card['createdAt']),
      cardTotalSpent: card['totalSpent'] as String?,
    );
  }

  /// The flow this approval represents.
  ApprovalKind get kind {
    if (thresholdWarning) return ApprovalKind.securityReview;
    if (isRecurring && nextOccurrenceDate != null) {
      return ApprovalKind.renewal;
    }
    if (frequency != ApprovalFrequency.oneTime) {
      return ApprovalKind.subscription;
    }
    return ApprovalKind.purchase;
  }

  /// Display title for the card/detail header.
  String get title => (transactionDescription?.trim().isNotEmpty ?? false)
      ? transactionDescription!
      : 'Transaction approval';

  /// First code point of [title], uppercased (or `*` when empty).
  String get avatarLetter {
    if (title.isEmpty) return '*';
    return String.fromCharCode(title.runes.first).toUpperCase();
  }

  /// Stable seed for the avatar accent color (hashed from [title]).
  int get avatarSeed => title.hashCode.abs();

  /// `MONTHLY` / `ONE-TIME` billing tag shown on the card.
  String get billingTag => switch (frequency) {
    ApprovalFrequency.monthly => 'MONTHLY',
    ApprovalFrequency.yearly => 'YEARLY',
    ApprovalFrequency.oneTime => 'ONE-TIME',
  };

  /// ` /mo`, ` /yr` or `''` next to the amount in the detail header.
  String get billingPeriod => switch (frequency) {
    ApprovalFrequency.monthly => '/mo',
    ApprovalFrequency.yearly => '/yr',
    ApprovalFrequency.oneTime => '',
  };

  /// Formatted amount with the currency symbol.
  String get amountDisplay =>
      MoneyFormatter.format(amount, prefix: MoneyFormatter.prefixFor(currency));

  /// Header subtitle per flow.
  String get subtitleText => switch (kind) {
    ApprovalKind.purchase => 'One-Time Purchase',
    ApprovalKind.subscription => 'New Subscription',
    ApprovalKind.renewal => 'Subscription Renewal',
    ApprovalKind.securityReview => 'Flagged for Review',
  };

  /// Detail-screen title per flow.
  String get screenTitle => switch (kind) {
    ApprovalKind.purchase => 'Purchase Approval',
    ApprovalKind.subscription => 'Subscription Approval',
    ApprovalKind.renewal => 'Renewal Approval',
    ApprovalKind.securityReview => 'Security Review',
  };

  /// `Estimated annual cost: ₦7,200.00/yr` for recurring approvals.
  String? get recurringEstimate {
    if (frequency == ApprovalFrequency.oneTime) return null;
    final double? value = double.tryParse(amount);
    if (value == null) return null;
    final double annual = frequency == ApprovalFrequency.monthly
        ? value * 12
        : value;
    return 'Estimated annual cost: '
        '${MoneyFormatter.format(annual.toStringAsFixed(2), prefix: MoneyFormatter.prefixFor(currency))}/yr';
  }

  /// `Renews on 01 Oct 2026` from `nextOccurrenceDate`.
  String? get renewalText {
    final date = nextOccurrenceDate;
    if (date == null) return null;
    return 'Renews on ${DateHelpers.short(date)}';
  }

  /// `Virtual •••• 4829` for the payment-details row.
  String? get cardLabel {
    final last4 = cardNumberLast4;
    if (last4 == null) return null;
    final brand = cardType?.trim().isNotEmpty ?? false
        ? _capitalize(cardType!)
        : 'Card';
    return '$brand •••• $last4';
  }

  /// Category row value, e.g. `Payment`.
  String get categoryLabel =>
      _capitalize(transactionType?.name ?? 'transaction');

  /// `Active since 01 Jun 2026` from the card's creation date.
  String? get activeSinceText {
    final date = cardCreatedAt;
    if (date == null) return null;
    return DateHelpers.short(date);
  }

  /// Cumulative spend via the card.
  String? get totalSpentText => cardTotalSpent == null
      ? null
      : MoneyFormatter.format(
          cardTotalSpent!,
          prefix: MoneyFormatter.prefixFor(currency),
        );

  /// Risk factors surfaced by the security-review flow. Derived from
  /// `thresholdWarning` — the backend has no dedicated factor list.
  List<String> get riskFactors => thresholdWarning
      ? <String>[
          'This purchase matches your configured approval rules. '
              'Review the merchant and amount before approving a retry.',
        ]
      : const <String>[];

  /// Client-side summary shown in the AI recommendation card. There is no
  /// approvals-AI endpoint, so the copy is a static, data-driven sentence.
  String get aiRecommendation {
    final String display = amountDisplay;
    return switch (kind) {
      ApprovalKind.purchase =>
        '$title is a one-time $display purchase. Approve if you recognise '
            'the merchant and the amount is expected.',
      ApprovalKind.subscription =>
        '$title will bill $display$billingPeriod on a recurring basis. '
            'Review the subscription once before approving.',
      ApprovalKind.renewal =>
        '$title renews at $display$billingPeriod. Approve if you still use '
            'the service, otherwise decline to stop the next charge.',
      ApprovalKind.securityReview =>
        '$display was flagged for unusual activity. Verifying your identity '
            'before approving protects your account.',
    };
  }
}

String _capitalize(String value) =>
    value.isEmpty ? value : '${value[0].toUpperCase()}${value.substring(1)}';

DateTime _dateFromWire(Object? raw) => DateTime.parse(raw as String);

DateTime? _optDateFromWire(Object? raw) =>
    raw is String ? DateTime.parse(raw) : null;

ApprovalStatus _statusFromWire(String? raw) => switch (raw) {
  'APPROVED' => ApprovalStatus.approved,
  'DECLINED' => ApprovalStatus.declined,
  _ => ApprovalStatus.pending,
};

ApprovalFrequency _frequencyFromWire(String? raw) => switch (raw) {
  'MONTHLY' => ApprovalFrequency.monthly,
  'YEARLY' => ApprovalFrequency.yearly,
  _ => ApprovalFrequency.oneTime,
};

ApprovalTransactionType _typeFromWire(String? raw) => switch (raw) {
  'DEPOSIT' => ApprovalTransactionType.deposit,
  'WITHDRAWAL' => ApprovalTransactionType.withdrawal,
  'TRANSFER' => ApprovalTransactionType.transfer,
  _ => ApprovalTransactionType.payment,
};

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
    String? cardId,
    DateTime? approvalExpiresAt,
  }) = _ApprovalItem;

  factory ApprovalItem.fromJson(Map<String, dynamic> json) {
    final tx =
        (json['transaction'] as Map<String, dynamic>?) ??
        const <String, dynamic>{};
    final card =
        (json['card'] as Map<String, dynamic>?) ?? const <String, dynamic>{};
    final amount = tx['amount'];
    final currency = tx['currency'];
    if (amount is! String ||
        !RegExp(r'^\d+(?:\.\d{1,2})?$').hasMatch(amount) ||
        currency is! String ||
        !RegExp(r'^[A-Z]{3}$').hasMatch(currency) ||
        !['PENDING', 'APPROVED', 'DECLINED'].contains(json['status']) ||
        !['ONE_TIME', 'MONTHLY', 'YEARLY'].contains(tx['frequency'])) {
      throw const FormatException('Incomplete or unsupported approval data.');
    }
    return ApprovalItem(
      id: json['id'] as String,
      transactionId: json['transactionId'] as String,
      status: _statusFromWire(json['status'] as String?),
      notes: json['notes'] as String?,
      createdAt: _dateFromWire(json['createdAt']),
      transactionDescription: tx['description'] as String?,
      transactionType: _typeFromWire(tx['type'] as String?),
      amount: amount,
      currency: currency,
      frequency: _frequencyFromWire(tx['frequency'] as String?),
      isRecurring: (tx['isRecurring'] as bool?) ?? false,
      nextOccurrenceDate: _optDateFromWire(tx['nextOccurrenceDate']),
      thresholdWarning: (tx['thresholdWarning'] as bool?) ?? false,
      cardNumberLast4: card['cardNumberLast4'] as String?,
      cardType: card['cardType'] as String?,
      cardCreatedAt: _optDateFromWire(card['createdAt']),
      cardTotalSpent: card['totalSpent'] as String?,
      cardId: card['id'] as String?,
      approvalExpiresAt: _optDateFromWire(json['approvalExpiresAt']),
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
  String get amountDisplay => _approvalMoney(amount, currency);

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
    final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(amount);
    if (match == null) return null;
    final minor =
        BigInt.parse(match[1]!) * BigInt.from(100) +
        BigInt.parse((match[2] ?? '').padRight(2, '0'));
    final annual =
        minor * BigInt.from(frequency == ApprovalFrequency.monthly ? 12 : 1);
    final annualText =
        '${annual ~/ BigInt.from(100)}.${(annual % BigInt.from(100)).toString().padLeft(2, '0')}';
    return 'Estimated annual cost: '
        '${_approvalMoney(annualText, currency)}/yr';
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
  String? get totalSpentText =>
      cardTotalSpent == null ? null : _approvalMoney(cardTotalSpent!, currency);

  /// Risk factors surfaced by the security-review flow. Derived from
  /// `thresholdWarning` — the backend has no dedicated factor list.
  List<String> get riskFactors => thresholdWarning
      ? <String>[
          'Your card controls require approval. Check the merchant and amount. '
              'Specific risk factors are unavailable.',
        ]
      : const <String>[];

  /// Client-side summary shown in the AI recommendation card. There is no
  /// approvals-AI endpoint, so the copy is a static, data-driven sentence.
  String get aiRecommendation =>
      '$title requested $amountDisplay$billingPeriod.';

  String get decisionSummary => switch (status) {
    ApprovalStatus.pending =>
      'Approve only if you recognise this request. Approval allows one matching merchant retry within five minutes; it does not complete payment.',
    ApprovalStatus.approved =>
      'Approval recorded. Payment is not confirmed. Refresh to check retry status.',
    ApprovalStatus.declined =>
      'Request declined or retry window expired. No further decision is available.',
  };
}

String _capitalize(String value) =>
    value.isEmpty ? value : '${value[0].toUpperCase()}${value.substring(1)}';

String _approvalMoney(String raw, String currency) {
  final match = RegExp(r'^(-?)(\d+)(?:\.(\d{1,2}))?$').firstMatch(raw);
  if (match == null) return 'Amount unavailable';
  final whole = match[2]!.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ',',
  );
  return '${MoneyFormatter.prefixFor(currency)}${match[1]}$whole.${(match[3] ?? '').padRight(2, '0')}';
}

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

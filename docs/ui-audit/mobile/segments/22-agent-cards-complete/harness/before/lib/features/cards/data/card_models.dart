import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:intl/intl.dart';

import 'package:bonde/core/utils/date_helpers.dart';
import 'package:bonde/core/utils/money_formatter.dart';

part 'card_models.freezed.dart';
part 'card_models.g.dart';

/// Backend `CardStatus` values.
enum CardStatus {
  @JsonValue('ACTIVE')
  active,
  @JsonValue('PAUSED')
  paused,
  @JsonValue('CANCELLED')
  cancelled,
}

/// Backend `LockType` values — each active lock contributes to a card's
/// presentation variant (see [CardVariant]).
enum CardLockType {
  @JsonValue('SELF_DESTRUCT')
  selfDestruct,
  @JsonValue('MERCHANT')
  merchant,
  @JsonValue('TIME')
  time,
  @JsonValue('CATEGORY')
  category,
  @JsonValue('BUDGET')
  budget,
}

/// Presentation variant of a card, derived from its active locks via
/// [cardVariantFromLocks]. Not a backend field — the API never returns it, so
/// the variant is computed in the cubits and carried into the UI.
enum CardVariant {
  standard('Standard'),
  selfDestruct('Self-Destruct'),
  merchantLocked('Merchant-Locked'),
  timeLocked('Time-Locked'),
  categoryLocked('Category-Locked'),
  budgetLocked('Budget-Locked');

  const CardVariant(this.label);

  final String label;
}

/// Backend `TransactionType` values (mirrors the home feed).
enum CardTransactionType {
  @JsonValue('DEPOSIT')
  deposit,
  @JsonValue('WITHDRAWAL')
  withdrawal,
  @JsonValue('PAYMENT')
  payment,
  @JsonValue('TRANSFER')
  transfer,
}

/// Backend `TransactionStatus` values.
enum CardTransactionStatus {
  @JsonValue('PENDING')
  pending,
  @JsonValue('SUCCESS')
  success,
  @JsonValue('FAIL')
  fail,
}

/// Backend `ApprovalStatus` values.
enum CardApprovalStatus {
  @JsonValue('PENDING')
  pending,
  @JsonValue('APPROVED')
  approved,
  @JsonValue('DECLINED')
  declined,
}

/// User-facing lifecycle state of a card, derived from [CardDto.status] plus
/// the expiration date.
enum CardStateStatus { active, paused, expired, destroyed }

/// Backend `CardRestrictedCategory` values with human-friendly labels.
enum CardRestrictedCategory {
  @JsonValue('TRAVEL_HOTEL')
  travelHotel('Travel & Hotels'),
  @JsonValue('FOOD_RESTAURANT')
  foodRestaurant('Food & Restaurants'),
  @JsonValue('GROCERIES')
  groceries('Groceries'),
  @JsonValue('ENTERTAINMENT')
  entertainment('Entertainment'),
  @JsonValue('SHOPPING')
  shopping('Shopping'),
  @JsonValue('ELECTRICITY')
  electricity('Electricity'),
  @JsonValue('DINING')
  dining('Dining'),
  @JsonValue('TRAVEL')
  travel('Travel');

  const CardRestrictedCategory(this.displayLabel);

  final String displayLabel;
}

/// A card as returned to its owner. The PAN is never transmitted — only
/// [cardNumberLast4] — so the UI renders a masked number everywhere and the
/// CVV/name/expiry tokens on the card face are placeholders.
@freezed
sealed class CardDto with _$CardDto {
  const CardDto._();

  const factory CardDto({
    required String id,
    required String cardNumberLast4,
    required String cardType,
    String? brand,
    required CardStatus status,
    @Default(1) int rulesVersion,
    CardLockType? creationLockType,
    DateTime? retiredAt,
    String? retirementReason,
    String? retirementStatus,
    String? effectiveStatus,
    DateTime? controlExpiresAt,
    @Default(false) bool merchantSetupRequired,
    @Default('0.00') String monthlySpent,
    String? nickname,

    /// Single-transaction cap, a fixed 2-decimal string.
    String? maxSpendLimit,

    /// Per-month cap, a fixed 2-decimal string.
    String? monthlyLimit,

    /// Budget preferences carried on the card (top-up + notification toggles).
    @Default(true) bool allowTopUp,
    @Default(true) bool notifyHalfSpent,
    @Default(true) bool notifyLowBalance,
    @Default(true) bool notifyBudgetReached,
    required String totalSpent,
    required String balance,
    @Default('NGN') String currency,
    String? expirationType,
    DateTime? expirationDate,

    /// External issuer identity, set only for provider-issued cards.
    String? externalReferenceId,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) = _CardDto;

  factory CardDto.fromJson(Map<String, dynamic> json) =>
      _$CardDtoFromJson(json);

  CardVariant variantFor(Iterable<CardLockDto> locks) {
    if (creationLockType == null && effectiveStatus != 'REVIEW') {
      return cardVariantFromLocks(locks);
    }
    return switch (creationLockType) {
      CardLockType.selfDestruct => CardVariant.selfDestruct,
      CardLockType.merchant => CardVariant.merchantLocked,
      CardLockType.time => CardVariant.timeLocked,
      CardLockType.category => CardVariant.categoryLocked,
      CardLockType.budget => CardVariant.budgetLocked,
      null => CardVariant.standard,
    };
  }

  /// Card-face name: the user's nickname or a neutral fallback.
  String get cardName {
    final trimmed = nickname?.trim();
    return (trimmed != null && trimmed.isNotEmpty) ? trimmed : 'Virtual card';
  }

  /// `•••• •••• •••• 4242` — the only card number the app ever has.
  String get maskedNumber => '•••• •••• •••• $cardNumberLast4';

  /// `09/30` from the backend [expirationDate], or `'—'` when missing.
  String get expiryLabel {
    final date = expirationDate;
    if (date == null) return '—';
    return DateFormat('MM/yy').format(date);
  }

  bool get hasMonthlyLimit =>
      monthlyLimit != null && monthlyLimit!.trim().isNotEmpty;

  /// `₦2,500.00 / ₦20,000.00` — cumulative spend against the monthly cap.
  String? get spendLimitLabel {
    if (!hasMonthlyLimit) return null;
    return '${MoneyFormatter.format(monthlySpent, prefix: _prefix)} / '
        '${MoneyFormatter.format(monthlyLimit!, prefix: _prefix)}';
  }

  /// Fraction of the monthly limit consumed, clamped to `[0, 1]`. Cumulative
  /// spend can legitimately exceed a per-period cap, hence the clamp.
  double get budgetProgress {
    if (!hasMonthlyLimit) return 0;
    final double? limitValue = double.tryParse(monthlyLimit!);
    if (limitValue == null || limitValue <= 0) return 0;
    final double spent = double.tryParse(monthlySpent) ?? 0;
    return (spent / limitValue).clamp(0.0, 1.0);
  }

  /// Both local and provider-issued cards can be destroyed once.
  bool get isRetired =>
      retiredAt != null ||
      effectiveStatus == 'RETIRED' ||
      (controlExpiresAt != null && !controlExpiresAt!.isAfter(DateTime.now()));
  bool get canCancel => status != CardStatus.cancelled && !isRetired;

  bool get isExpired {
    final date = expirationDate;
    return date != null && !date.isAfter(DateTime.now());
  }

  CardStateStatus get stateStatus => isRetired
      ? CardStateStatus.destroyed
      : effectiveStatus == 'REVIEW'
      ? CardStateStatus.paused
      : switch (status) {
          CardStatus.cancelled => CardStateStatus.destroyed,
          CardStatus.paused => CardStateStatus.paused,
          CardStatus.active =>
            isExpired ? CardStateStatus.expired : CardStateStatus.active,
        };

  String get stateLabel => effectiveStatus == 'REVIEW'
      ? 'Review required'
      : status == CardStatus.cancelled &&
            !isRetired &&
            externalReferenceId == null &&
            cardNumberLast4 == '0000'
      ? 'Not issued'
      : switch (stateStatus) {
          CardStateStatus.active => 'Active',
          CardStateStatus.paused => 'Paused',
          CardStateStatus.expired => 'Expired',
          CardStateStatus.destroyed => isRetired ? 'Destroyed' : 'Closed',
        };

  String get cardTypeLabel =>
      cardType.trim().isEmpty ? 'Virtual' : _capitalize(cardType);
}

/// A composable lock on a card (`GET /api/cards/:id/locks`).
@freezed
sealed class CardLockDto with _$CardLockDto {
  const CardLockDto._();

  const factory CardLockDto({
    required String id,
    required String cardId,
    required CardLockType lockType,
    @Default(<String, dynamic>{}) Map<String, dynamic> config,
    @Default(true) bool isActive,
    required DateTime createdAt,
  }) = _CardLockDto;

  factory CardLockDto.fromJson(Map<String, dynamic> json) =>
      _$CardLockDtoFromJson(json);
}

/// A merchant on a card's allowlist (`GET /api/cards/:id/merchants`).
@freezed
sealed class CardMerchantDto with _$CardMerchantDto {
  const CardMerchantDto._();

  const factory CardMerchantDto({
    required String id,
    required String cardId,
    required String merchantName,
    String? merchantCode,
    required DateTime createdAt,
  }) = _CardMerchantDto;

  factory CardMerchantDto.fromJson(Map<String, dynamic> json) =>
      _$CardMerchantDtoFromJson(json);
}

/// A restricted spending category on a card (`GET /api/cards/:id/categories`).
@freezed
sealed class CardCategoryDto with _$CardCategoryDto {
  const CardCategoryDto._();

  const factory CardCategoryDto({
    required String id,
    required String cardId,
    required CardRestrictedCategory category,
    @Default(false) bool isAllowed,
    required DateTime createdAt,
  }) = _CardCategoryDto;

  factory CardCategoryDto.fromJson(Map<String, dynamic> json) =>
      _$CardCategoryDtoFromJson(json);

  String get label => category.displayLabel;
}

/// One entry in a card's change history (`GET /api/cards/:id/history`).
@freezed
sealed class CardHistoryDto with _$CardHistoryDto {
  const CardHistoryDto._();

  const factory CardHistoryDto({
    required String id,
    required String cardId,
    required String event,
    @Default(<String, dynamic>{}) Map<String, dynamic> changes,
    required DateTime createdAt,
  }) = _CardHistoryDto;

  factory CardHistoryDto.fromJson(Map<String, dynamic> json) =>
      _$CardHistoryDtoFromJson(json);
}

/// A transaction made with one card (`GET /api/cards/:id/transactions`).
@freezed
sealed class CardTransaction with _$CardTransaction {
  const CardTransaction._();

  const factory CardTransaction({
    required String id,
    required CardTransactionType type,
    required CardTransactionStatus status,
    required CardApprovalStatus approvalStatus,

    /// Fixed 2-decimal string — format with `MoneyFormatter`, never parse.
    required String amount,
    required String currency,
    required DateTime createdAt,
    String? description,
    @Default(false) bool isIncoming,
  }) = _CardTransaction;

  factory CardTransaction.fromJson(Map<String, dynamic> json) =>
      _$CardTransactionFromJson(json);

  /// Free-text description, falling back to the transaction-type label.
  String get title {
    final text = description?.trim();
    if (text != null && text.isNotEmpty) return text;
    return switch (type) {
      CardTransactionType.deposit => 'Deposit',
      CardTransactionType.withdrawal => 'Withdrawal',
      CardTransactionType.payment => 'Payment',
      CardTransactionType.transfer => 'Transfer',
    };
  }

  /// Only credits read as positive.
  bool get isPositive => isIncoming || type == CardTransactionType.deposit;

  /// True when the row settled and cleared its approval gate.
  bool get isSettled =>
      status == CardTransactionStatus.success &&
      approvalStatus == CardApprovalStatus.approved;

  String get amountDisplay =>
      MoneyFormatter.format(amount, prefix: MoneyFormatter.prefixFor(currency));

  /// `Today, 02:30 PM` — subtitle for the transaction tile.
  String get timestampDisplay =>
      '${DateHelpers.relative(createdAt)}, ${DateHelpers.time(createdAt)}';
}

const String _prefix = '₦';

String _capitalize(String value) =>
    value.isEmpty ? value : '${value[0].toUpperCase()}${value.substring(1)}';

/// Maps a card's locks to its presentation [CardVariant]. Precedence is fixed:
/// self-destruct wins over any other lock, then merchant, time, category,
/// budget, and finally standard. Only [CardLockDto.isActive] locks count.
CardVariant cardVariantFromLocks(Iterable<CardLockDto> locks) {
  final active = locks
      .where((CardLockDto lock) => lock.isActive)
      .map((CardLockDto lock) => lock.lockType)
      .toSet();
  if (active.contains(CardLockType.selfDestruct)) {
    return CardVariant.selfDestruct;
  }
  if (active.contains(CardLockType.merchant)) return CardVariant.merchantLocked;
  if (active.contains(CardLockType.time)) return CardVariant.timeLocked;
  if (active.contains(CardLockType.category)) return CardVariant.categoryLocked;
  if (active.contains(CardLockType.budget)) return CardVariant.budgetLocked;
  return CardVariant.standard;
}

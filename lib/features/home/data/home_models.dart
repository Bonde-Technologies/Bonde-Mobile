import 'package:freezed_annotation/freezed_annotation.dart';

part 'home_models.freezed.dart';
part 'home_models.g.dart';

/// Backend `TransactionType` values.
enum HomeTransactionType {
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
enum HomeTransactionStatus {
  @JsonValue('PENDING')
  pending,
  @JsonValue('SUCCESS')
  success,
  @JsonValue('FAIL')
  fail,
}

/// Backend `ApprovalStatus` values.
enum HomeApprovalStatus {
  @JsonValue('PENDING')
  pending,
  @JsonValue('APPROVED')
  approved,
  @JsonValue('DECLINED')
  declined,
}

/// Activity-feed row as returned by `GET /api/transactions/recent`.
///
/// The API exposes no merchant name or logo anywhere, so the row's identity
/// comes from [description] and falls back to a human label for [type].
@freezed
sealed class HomeTransaction with _$HomeTransaction {
  const HomeTransaction._();

  const factory HomeTransaction({
    required String id,
    required HomeTransactionType type,
    required HomeTransactionStatus status,
    required HomeApprovalStatus approvalStatus,

    /// Fixed 2-decimal string — format with `MoneyFormatter`, never parse.
    required String amount,
    required String currency,
    required DateTime createdAt,
    String? description,
    @Default(false) bool isIncoming,
  }) = _HomeTransaction;

  factory HomeTransaction.fromJson(Map<String, dynamic> json) =>
      _$HomeTransactionFromJson(json);

  /// Free-text counterparty/description, falling back to the type label.
  String get title {
    final description = this.description?.trim();
    if (description != null && description.isNotEmpty) return description;
    return switch (type) {
      HomeTransactionType.deposit => 'Deposit',
      HomeTransactionType.withdrawal => 'Withdrawal',
      HomeTransactionType.payment => 'Payment',
      HomeTransactionType.transfer => 'Transfer',
    };
  }

  /// Only credits read as positive; every other type is money leaving.
  bool get isPositive => isIncoming || type == HomeTransactionType.deposit;

  /// True when the row settled and cleared its approval gate.
  bool get isSettled =>
      status == HomeTransactionStatus.success &&
      approvalStatus == HomeApprovalStatus.approved;
}

/// Wallet balance from `GET /api/wallet`.
@freezed
sealed class WalletBalance with _$WalletBalance {
  const WalletBalance._();

  const factory WalletBalance({
    required String balance,
    required String currency,
    bool? isActive,
  }) = _WalletBalance;

  factory WalletBalance.fromJson(Map<String, dynamic> json) =>
      _$WalletBalanceFromJson(json);

  /// Placeholder for a user whose wallet is not provisioned yet — the backend
  /// answers 404 in that case, which is not an error worth surfacing.
  static const WalletBalance zero = WalletBalance(
    balance: '0.00',
    currency: 'NGN',
  );
}

/// Authenticated user from `GET /api/profile`.
@freezed
sealed class UserProfile with _$UserProfile {
  const UserProfile._();

  const factory UserProfile({
    required String fullName,
    required String email,
    required bool emailVerified,
    required bool phoneVerified,
    @Default(false) bool bvnVerified,
    @Default(false) bool ninVerified,
    @Default(false) bool identityVerified,
    String? phone,
    String? avatarUrl,
    DateTime? onboardingCompletedAt,
  }) = _UserProfile;

  factory UserProfile.fromJson(Map<String, dynamic> json) =>
      _$UserProfileFromJson(json);

  /// First name for the greeting; falls back to a neutral word when the
  /// profile carries no name at all.
  String get firstName {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((String part) => part.isNotEmpty)
        .toList();
    return parts.isEmpty ? 'there' : parts.first;
  }

  /// Up to two initials for the avatar fallback when no avatar is uploaded.
  String get initials {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((String part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return _initial(parts.first);
    return '${_initial(parts.first)}${_initial(parts[1])}';
  }
}

/// First character of [part], upper-cased. Rune-based so multi-byte names do
/// not split mid-character.
String _initial(String part) =>
    String.fromCharCode(part.runes.first).toUpperCase();

/// Current UTC-month card totals plus optional wallet-budget metadata from the
/// same existing GET /wallet/budget response. Card spend and active card caps
/// are separate cohorts; only wallet spent/monthlyBudget form a budget ratio.
@freezed
sealed class CardSpend with _$CardSpend {
  const CardSpend._();

  const factory CardSpend({
    required String spent,
    required String limit,
    String? monthlyBudget,
    String? monthlySpent,
    DateTime? periodStart,
    DateTime? resetAt,
  }) = _CardSpend;

  factory CardSpend.fromJson(Map<String, dynamic> json) =>
      _$CardSpendFromJson(json);

  /// Shown when the user has no active card, or none of their cards carry a
  /// monthly limit to compare against.
  static const CardSpend none = CardSpend(spent: '0.00', limit: '');

  bool get hasLimit => limit.isNotEmpty;

  /// Fraction of the limit consumed, clamped to `[0, 1]` because a cumulative
  /// [spent] can legitimately exceed a per-period cap.
  double get progress {
    if (!hasLimit) return 0;
    final double? limitValue = double.tryParse(limit);
    if (limitValue == null || limitValue <= 0) return 0;
    final double spentValue = double.tryParse(spent) ?? 0;
    return (spentValue / limitValue).clamp(0.0, 1.0);
  }
}

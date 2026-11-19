import 'package:freezed_annotation/freezed_annotation.dart';

import 'card_models.dart';

part 'create_card_models.freezed.dart';
part 'create_card_models.g.dart';

/// Complete issuance form, converted into a canonical finance command.
@freezed
sealed class CreateCardRequest with _$CreateCardRequest {
  const factory CreateCardRequest({
    String? nickname,
    @JsonKey(includeIfNull: false) String? brand,
    @JsonKey(includeIfNull: false) Map<String, dynamic>? configuration,
    CardLockType? ruleType,
    String? maxSpendLimit,
    String? monthlyLimit,
    bool? allowTopUp,
    bool? notifyHalfSpent,
    bool? notifyLowBalance,
    bool? notifyBudgetReached,
  }) = _CreateCardRequest;

  factory CreateCardRequest.fromJson(Map<String, dynamic> json) =>
      _$CreateCardRequestFromJson(json);
}

/// Rule form configuration. `config` is the type-specific JSON
/// payload; allowlist lock types (merchant/category) carry the data on the
/// complete issuance or rules command.
@freezed
sealed class AddLockRequest with _$AddLockRequest {
  const AddLockRequest._();

  const factory AddLockRequest({
    required CardLockType lockType,
    @Default(<String, dynamic>{}) Map<String, dynamic> config,
    @Default(true) bool isActive,
  }) = _AddLockRequest;

  factory AddLockRequest.fromJson(Map<String, dynamic> json) =>
      _$AddLockRequestFromJson(json);

  /// `usageLimit` successful transactions before the card deactivates; single
  /// use is just `1`.
  factory AddLockRequest.selfDestruct(int usageLimit) => AddLockRequest(
    lockType: CardLockType.selfDestruct,
    config: <String, dynamic>{'usageLimit': usageLimit},
  );

  factory AddLockRequest.time({
    required DateTime start,
    required DateTime end,
  }) => AddLockRequest(
    lockType: CardLockType.time,
    config: <String, dynamic>{
      'start': start.toUtc().toIso8601String(),
      'end': end.toUtc().toIso8601String(),
    },
  );

  factory AddLockRequest.budget(String monthlyLimit) => AddLockRequest(
    lockType: CardLockType.budget,
    config: <String, dynamic>{'monthlyLimit': monthlyLimit},
  );

  factory AddLockRequest.merchant() =>
      const AddLockRequest(lockType: CardLockType.merchant);

  factory AddLockRequest.category() =>
      const AddLockRequest(lockType: CardLockType.category);
}

/// A merchant selection in the card configuration form.
@freezed
sealed class AddMerchantRequest with _$AddMerchantRequest {
  const factory AddMerchantRequest({
    required String merchantName,
    String? merchantCode,
  }) = _AddMerchantRequest;

  factory AddMerchantRequest.fromJson(Map<String, dynamic> json) =>
      _$AddMerchantRequestFromJson(json);
}

/// A category selection in the card configuration form.
@freezed
sealed class AddCategoryRequest with _$AddCategoryRequest {
  const factory AddCategoryRequest({
    required CardRestrictedCategory category,
    @Default(true) bool isAllowed,
  }) = _AddCategoryRequest;

  factory AddCategoryRequest.fromJson(Map<String, dynamic> json) =>
      _$AddCategoryRequestFromJson(json);
}

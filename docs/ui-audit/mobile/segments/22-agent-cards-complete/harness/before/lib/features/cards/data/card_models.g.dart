// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'card_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_CardDto _$CardDtoFromJson(Map<String, dynamic> json) => _CardDto(
  id: json['id'] as String,
  cardNumberLast4: json['cardNumberLast4'] as String,
  cardType: json['cardType'] as String,
  brand: json['brand'] as String?,
  status: $enumDecode(_$CardStatusEnumMap, json['status']),
  rulesVersion: (json['rulesVersion'] as num?)?.toInt() ?? 1,
  creationLockType: $enumDecodeNullable(
    _$CardLockTypeEnumMap,
    json['creationLockType'],
  ),
  retiredAt: json['retiredAt'] == null
      ? null
      : DateTime.parse(json['retiredAt'] as String),
  retirementReason: json['retirementReason'] as String?,
  retirementStatus: json['retirementStatus'] as String?,
  effectiveStatus: json['effectiveStatus'] as String?,
  controlExpiresAt: json['controlExpiresAt'] == null
      ? null
      : DateTime.parse(json['controlExpiresAt'] as String),
  merchantSetupRequired: json['merchantSetupRequired'] as bool? ?? false,
  monthlySpent: json['monthlySpent'] as String? ?? '0.00',
  nickname: json['nickname'] as String?,
  maxSpendLimit: json['maxSpendLimit'] as String?,
  monthlyLimit: json['monthlyLimit'] as String?,
  allowTopUp: json['allowTopUp'] as bool? ?? true,
  notifyHalfSpent: json['notifyHalfSpent'] as bool? ?? true,
  notifyLowBalance: json['notifyLowBalance'] as bool? ?? true,
  notifyBudgetReached: json['notifyBudgetReached'] as bool? ?? true,
  totalSpent: json['totalSpent'] as String,
  balance: json['balance'] as String,
  currency: json['currency'] as String? ?? 'NGN',
  expirationType: json['expirationType'] as String?,
  expirationDate: json['expirationDate'] == null
      ? null
      : DateTime.parse(json['expirationDate'] as String),
  externalReferenceId: json['externalReferenceId'] as String?,
  createdAt: DateTime.parse(json['createdAt'] as String),
  updatedAt: DateTime.parse(json['updatedAt'] as String),
);

Map<String, dynamic> _$CardDtoToJson(_CardDto instance) => <String, dynamic>{
  'id': instance.id,
  'cardNumberLast4': instance.cardNumberLast4,
  'cardType': instance.cardType,
  'brand': instance.brand,
  'status': _$CardStatusEnumMap[instance.status]!,
  'rulesVersion': instance.rulesVersion,
  'creationLockType': _$CardLockTypeEnumMap[instance.creationLockType],
  'retiredAt': instance.retiredAt?.toIso8601String(),
  'retirementReason': instance.retirementReason,
  'retirementStatus': instance.retirementStatus,
  'effectiveStatus': instance.effectiveStatus,
  'controlExpiresAt': instance.controlExpiresAt?.toIso8601String(),
  'merchantSetupRequired': instance.merchantSetupRequired,
  'monthlySpent': instance.monthlySpent,
  'nickname': instance.nickname,
  'maxSpendLimit': instance.maxSpendLimit,
  'monthlyLimit': instance.monthlyLimit,
  'allowTopUp': instance.allowTopUp,
  'notifyHalfSpent': instance.notifyHalfSpent,
  'notifyLowBalance': instance.notifyLowBalance,
  'notifyBudgetReached': instance.notifyBudgetReached,
  'totalSpent': instance.totalSpent,
  'balance': instance.balance,
  'currency': instance.currency,
  'expirationType': instance.expirationType,
  'expirationDate': instance.expirationDate?.toIso8601String(),
  'externalReferenceId': instance.externalReferenceId,
  'createdAt': instance.createdAt.toIso8601String(),
  'updatedAt': instance.updatedAt.toIso8601String(),
};

const _$CardStatusEnumMap = {
  CardStatus.active: 'ACTIVE',
  CardStatus.paused: 'PAUSED',
  CardStatus.cancelled: 'CANCELLED',
};

const _$CardLockTypeEnumMap = {
  CardLockType.selfDestruct: 'SELF_DESTRUCT',
  CardLockType.merchant: 'MERCHANT',
  CardLockType.time: 'TIME',
  CardLockType.category: 'CATEGORY',
  CardLockType.budget: 'BUDGET',
};

_CardLockDto _$CardLockDtoFromJson(Map<String, dynamic> json) => _CardLockDto(
  id: json['id'] as String,
  cardId: json['cardId'] as String,
  lockType: $enumDecode(_$CardLockTypeEnumMap, json['lockType']),
  config: json['config'] as Map<String, dynamic>? ?? const <String, dynamic>{},
  isActive: json['isActive'] as bool? ?? true,
  createdAt: DateTime.parse(json['createdAt'] as String),
);

Map<String, dynamic> _$CardLockDtoToJson(_CardLockDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'cardId': instance.cardId,
      'lockType': _$CardLockTypeEnumMap[instance.lockType]!,
      'config': instance.config,
      'isActive': instance.isActive,
      'createdAt': instance.createdAt.toIso8601String(),
    };

_CardMerchantDto _$CardMerchantDtoFromJson(Map<String, dynamic> json) =>
    _CardMerchantDto(
      id: json['id'] as String,
      cardId: json['cardId'] as String,
      merchantName: json['merchantName'] as String,
      merchantCode: json['merchantCode'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );

Map<String, dynamic> _$CardMerchantDtoToJson(_CardMerchantDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'cardId': instance.cardId,
      'merchantName': instance.merchantName,
      'merchantCode': instance.merchantCode,
      'createdAt': instance.createdAt.toIso8601String(),
    };

_CardCategoryDto _$CardCategoryDtoFromJson(Map<String, dynamic> json) =>
    _CardCategoryDto(
      id: json['id'] as String,
      cardId: json['cardId'] as String,
      category: $enumDecode(_$CardRestrictedCategoryEnumMap, json['category']),
      isAllowed: json['isAllowed'] as bool? ?? false,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );

Map<String, dynamic> _$CardCategoryDtoToJson(_CardCategoryDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'cardId': instance.cardId,
      'category': _$CardRestrictedCategoryEnumMap[instance.category]!,
      'isAllowed': instance.isAllowed,
      'createdAt': instance.createdAt.toIso8601String(),
    };

const _$CardRestrictedCategoryEnumMap = {
  CardRestrictedCategory.travelHotel: 'TRAVEL_HOTEL',
  CardRestrictedCategory.foodRestaurant: 'FOOD_RESTAURANT',
  CardRestrictedCategory.groceries: 'GROCERIES',
  CardRestrictedCategory.entertainment: 'ENTERTAINMENT',
  CardRestrictedCategory.shopping: 'SHOPPING',
  CardRestrictedCategory.electricity: 'ELECTRICITY',
  CardRestrictedCategory.dining: 'DINING',
  CardRestrictedCategory.travel: 'TRAVEL',
};

_CardHistoryDto _$CardHistoryDtoFromJson(Map<String, dynamic> json) =>
    _CardHistoryDto(
      id: json['id'] as String,
      cardId: json['cardId'] as String,
      event: json['event'] as String,
      changes:
          json['changes'] as Map<String, dynamic>? ?? const <String, dynamic>{},
      createdAt: DateTime.parse(json['createdAt'] as String),
    );

Map<String, dynamic> _$CardHistoryDtoToJson(_CardHistoryDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'cardId': instance.cardId,
      'event': instance.event,
      'changes': instance.changes,
      'createdAt': instance.createdAt.toIso8601String(),
    };

_CardTransaction _$CardTransactionFromJson(Map<String, dynamic> json) =>
    _CardTransaction(
      id: json['id'] as String,
      type: $enumDecode(_$CardTransactionTypeEnumMap, json['type']),
      status: $enumDecode(_$CardTransactionStatusEnumMap, json['status']),
      approvalStatus: $enumDecode(
        _$CardApprovalStatusEnumMap,
        json['approvalStatus'],
      ),
      amount: json['amount'] as String,
      currency: json['currency'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      description: json['description'] as String?,
      isIncoming: json['isIncoming'] as bool? ?? false,
    );

Map<String, dynamic> _$CardTransactionToJson(_CardTransaction instance) =>
    <String, dynamic>{
      'id': instance.id,
      'type': _$CardTransactionTypeEnumMap[instance.type]!,
      'status': _$CardTransactionStatusEnumMap[instance.status]!,
      'approvalStatus': _$CardApprovalStatusEnumMap[instance.approvalStatus]!,
      'amount': instance.amount,
      'currency': instance.currency,
      'createdAt': instance.createdAt.toIso8601String(),
      'description': instance.description,
      'isIncoming': instance.isIncoming,
    };

const _$CardTransactionTypeEnumMap = {
  CardTransactionType.deposit: 'DEPOSIT',
  CardTransactionType.withdrawal: 'WITHDRAWAL',
  CardTransactionType.payment: 'PAYMENT',
  CardTransactionType.transfer: 'TRANSFER',
};

const _$CardTransactionStatusEnumMap = {
  CardTransactionStatus.pending: 'PENDING',
  CardTransactionStatus.success: 'SUCCESS',
  CardTransactionStatus.fail: 'FAIL',
};

const _$CardApprovalStatusEnumMap = {
  CardApprovalStatus.pending: 'PENDING',
  CardApprovalStatus.approved: 'APPROVED',
  CardApprovalStatus.declined: 'DECLINED',
};

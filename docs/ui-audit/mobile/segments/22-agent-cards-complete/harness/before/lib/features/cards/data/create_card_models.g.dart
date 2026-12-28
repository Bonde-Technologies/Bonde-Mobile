// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_card_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_CreateCardRequest _$CreateCardRequestFromJson(Map<String, dynamic> json) =>
    _CreateCardRequest(
      nickname: json['nickname'] as String?,
      brand: json['brand'] as String?,
      configuration: json['configuration'] as Map<String, dynamic>?,
      ruleType: $enumDecodeNullable(_$CardLockTypeEnumMap, json['ruleType']),
      maxSpendLimit: json['maxSpendLimit'] as String?,
      monthlyLimit: json['monthlyLimit'] as String?,
      allowTopUp: json['allowTopUp'] as bool?,
      notifyHalfSpent: json['notifyHalfSpent'] as bool?,
      notifyLowBalance: json['notifyLowBalance'] as bool?,
      notifyBudgetReached: json['notifyBudgetReached'] as bool?,
    );

Map<String, dynamic> _$CreateCardRequestToJson(_CreateCardRequest instance) =>
    <String, dynamic>{
      'nickname': instance.nickname,
      'brand': ?instance.brand,
      'configuration': ?instance.configuration,
      'ruleType': _$CardLockTypeEnumMap[instance.ruleType],
      'maxSpendLimit': instance.maxSpendLimit,
      'monthlyLimit': instance.monthlyLimit,
      'allowTopUp': instance.allowTopUp,
      'notifyHalfSpent': instance.notifyHalfSpent,
      'notifyLowBalance': instance.notifyLowBalance,
      'notifyBudgetReached': instance.notifyBudgetReached,
    };

const _$CardLockTypeEnumMap = {
  CardLockType.selfDestruct: 'SELF_DESTRUCT',
  CardLockType.merchant: 'MERCHANT',
  CardLockType.time: 'TIME',
  CardLockType.category: 'CATEGORY',
  CardLockType.budget: 'BUDGET',
};

_AddLockRequest _$AddLockRequestFromJson(Map<String, dynamic> json) =>
    _AddLockRequest(
      lockType: $enumDecode(_$CardLockTypeEnumMap, json['lockType']),
      config:
          json['config'] as Map<String, dynamic>? ?? const <String, dynamic>{},
      isActive: json['isActive'] as bool? ?? true,
    );

Map<String, dynamic> _$AddLockRequestToJson(_AddLockRequest instance) =>
    <String, dynamic>{
      'lockType': _$CardLockTypeEnumMap[instance.lockType]!,
      'config': instance.config,
      'isActive': instance.isActive,
    };

_AddMerchantRequest _$AddMerchantRequestFromJson(Map<String, dynamic> json) =>
    _AddMerchantRequest(
      merchantName: json['merchantName'] as String,
      merchantCode: json['merchantCode'] as String?,
    );

Map<String, dynamic> _$AddMerchantRequestToJson(_AddMerchantRequest instance) =>
    <String, dynamic>{
      'merchantName': instance.merchantName,
      'merchantCode': instance.merchantCode,
    };

_AddCategoryRequest _$AddCategoryRequestFromJson(Map<String, dynamic> json) =>
    _AddCategoryRequest(
      category: $enumDecode(_$CardRestrictedCategoryEnumMap, json['category']),
      isAllowed: json['isAllowed'] as bool? ?? true,
    );

Map<String, dynamic> _$AddCategoryRequestToJson(_AddCategoryRequest instance) =>
    <String, dynamic>{
      'category': _$CardRestrictedCategoryEnumMap[instance.category]!,
      'isAllowed': instance.isAllowed,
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

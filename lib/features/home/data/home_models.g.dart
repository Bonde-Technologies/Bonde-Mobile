// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'home_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_HomeTransaction _$HomeTransactionFromJson(Map<String, dynamic> json) =>
    _HomeTransaction(
      id: json['id'] as String,
      type: $enumDecode(_$HomeTransactionTypeEnumMap, json['type']),
      status: $enumDecode(_$HomeTransactionStatusEnumMap, json['status']),
      approvalStatus: $enumDecode(
        _$HomeApprovalStatusEnumMap,
        json['approvalStatus'],
      ),
      amount: json['amount'] as String,
      currency: json['currency'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      description: json['description'] as String?,
      isIncoming: json['isIncoming'] as bool? ?? false,
    );

Map<String, dynamic> _$HomeTransactionToJson(_HomeTransaction instance) =>
    <String, dynamic>{
      'id': instance.id,
      'type': _$HomeTransactionTypeEnumMap[instance.type]!,
      'status': _$HomeTransactionStatusEnumMap[instance.status]!,
      'approvalStatus': _$HomeApprovalStatusEnumMap[instance.approvalStatus]!,
      'amount': instance.amount,
      'currency': instance.currency,
      'createdAt': instance.createdAt.toIso8601String(),
      'description': instance.description,
      'isIncoming': instance.isIncoming,
    };

const _$HomeTransactionTypeEnumMap = {
  HomeTransactionType.deposit: 'DEPOSIT',
  HomeTransactionType.withdrawal: 'WITHDRAWAL',
  HomeTransactionType.payment: 'PAYMENT',
  HomeTransactionType.transfer: 'TRANSFER',
};

const _$HomeTransactionStatusEnumMap = {
  HomeTransactionStatus.pending: 'PENDING',
  HomeTransactionStatus.success: 'SUCCESS',
  HomeTransactionStatus.fail: 'FAIL',
};

const _$HomeApprovalStatusEnumMap = {
  HomeApprovalStatus.pending: 'PENDING',
  HomeApprovalStatus.approved: 'APPROVED',
  HomeApprovalStatus.declined: 'DECLINED',
};

_WalletBalance _$WalletBalanceFromJson(Map<String, dynamic> json) =>
    _WalletBalance(
      balance: json['balance'] as String,
      currency: json['currency'] as String,
      isActive: json['isActive'] as bool?,
    );

Map<String, dynamic> _$WalletBalanceToJson(_WalletBalance instance) =>
    <String, dynamic>{
      'balance': instance.balance,
      'currency': instance.currency,
      'isActive': instance.isActive,
    };

_UserProfile _$UserProfileFromJson(Map<String, dynamic> json) => _UserProfile(
  fullName: json['fullName'] as String,
  email: json['email'] as String,
  emailVerified: json['emailVerified'] as bool,
  phoneVerified: json['phoneVerified'] as bool,
  bvnVerified: json['bvnVerified'] as bool? ?? false,
  ninVerified: json['ninVerified'] as bool? ?? false,
  identityVerified: json['identityVerified'] as bool? ?? false,
  phone: json['phone'] as String?,
  avatarUrl: json['avatarUrl'] as String?,
  onboardingCompletedAt: json['onboardingCompletedAt'] == null
      ? null
      : DateTime.parse(json['onboardingCompletedAt'] as String),
);

Map<String, dynamic> _$UserProfileToJson(
  _UserProfile instance,
) => <String, dynamic>{
  'fullName': instance.fullName,
  'email': instance.email,
  'emailVerified': instance.emailVerified,
  'phoneVerified': instance.phoneVerified,
  'bvnVerified': instance.bvnVerified,
  'ninVerified': instance.ninVerified,
  'identityVerified': instance.identityVerified,
  'phone': instance.phone,
  'avatarUrl': instance.avatarUrl,
  'onboardingCompletedAt': instance.onboardingCompletedAt?.toIso8601String(),
};

_CardSpend _$CardSpendFromJson(Map<String, dynamic> json) => _CardSpend(
  spent: json['spent'] as String,
  limit: json['limit'] as String,
  monthlyBudget: json['monthlyBudget'] as String?,
  monthlySpent: json['monthlySpent'] as String?,
  periodStart: json['periodStart'] == null
      ? null
      : DateTime.parse(json['periodStart'] as String),
  resetAt: json['resetAt'] == null
      ? null
      : DateTime.parse(json['resetAt'] as String),
);

Map<String, dynamic> _$CardSpendToJson(_CardSpend instance) =>
    <String, dynamic>{
      'spent': instance.spent,
      'limit': instance.limit,
      'monthlyBudget': instance.monthlyBudget,
      'monthlySpent': instance.monthlySpent,
      'periodStart': instance.periodStart?.toIso8601String(),
      'resetAt': instance.resetAt?.toIso8601String(),
    };

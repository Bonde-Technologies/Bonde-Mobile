// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'kyc_status.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_KycStatus _$KycStatusFromJson(Map<String, dynamic> json) => _KycStatus(
  status: json['status'] as String,
  bvnVerified: json['bvnVerified'] as bool? ?? false,
  ninVerified: json['ninVerified'] as bool? ?? false,
  identityVerified: json['identityVerified'] as bool? ?? false,
  bvnVerifiedAt: json['bvnVerifiedAt'] == null
      ? null
      : DateTime.parse(json['bvnVerifiedAt'] as String),
  ninVerifiedAt: json['ninVerifiedAt'] == null
      ? null
      : DateTime.parse(json['ninVerifiedAt'] as String),
);

Map<String, dynamic> _$KycStatusToJson(_KycStatus instance) =>
    <String, dynamic>{
      'status': instance.status,
      'bvnVerified': instance.bvnVerified,
      'ninVerified': instance.ninVerified,
      'identityVerified': instance.identityVerified,
      'bvnVerifiedAt': instance.bvnVerifiedAt?.toIso8601String(),
      'ninVerifiedAt': instance.ninVerifiedAt?.toIso8601String(),
    };

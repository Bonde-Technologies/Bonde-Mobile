// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'api_error_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ApiErrorDto _$ApiErrorDtoFromJson(Map<String, dynamic> json) => _ApiErrorDto(
  statusCode: (json['statusCode'] as num?)?.toInt(),
  error: json['error'] as String?,
  message: (json['message'] as List<dynamic>?)
      ?.map((e) => e as String)
      .toList(),
  timestamp: json['timestamp'] as String?,
  path: json['path'] as String?,
);

Map<String, dynamic> _$ApiErrorDtoToJson(_ApiErrorDto instance) =>
    <String, dynamic>{
      'statusCode': instance.statusCode,
      'error': instance.error,
      'message': instance.message,
      'timestamp': instance.timestamp,
      'path': instance.path,
    };

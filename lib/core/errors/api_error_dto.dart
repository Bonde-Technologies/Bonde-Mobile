import 'package:freezed_annotation/freezed_annotation.dart';

part 'api_error_dto.freezed.dart';
part 'api_error_dto.g.dart';

/// Parsed error envelope returned by the backend:
/// `{ statusCode, error, message: string[], timestamp, path }`.
@freezed
sealed class ApiErrorDto with _$ApiErrorDto {
  const factory ApiErrorDto({
    int? statusCode,
    String? error,
    List<String>? message,
    String? timestamp,
    String? path,
  }) = _ApiErrorDto;

  factory ApiErrorDto.fromJson(Map<String, dynamic> json) =>
      _$ApiErrorDtoFromJson(json);
}

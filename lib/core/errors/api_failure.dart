/// Categorised failure produced by the networking layer.
///
/// Mapped from raw `DioException`s in `api_client.dart` and surfaced
/// to Blocs/UI for retry, toasts and analytics.
enum FailureKind {
  /// No connectivity.
  network,

  /// Request or response too slow.
  timeout,

  /// Backend returned a 5xx / malformed response.
  server,

  /// 401 — session invalid/expired.
  unauthorized,

  /// 400/422 — request failed validation.
  validation,

  /// 403/404/409 — forbidden, missing or conflict.
  business,

  /// Client cancelled the request.
  cancelled,

  /// Anything else.
  unknown,
}

class ApiFailure implements Exception {
  const ApiFailure({
    required this.kind,
    required this.message,
    this.statusCode,
    this.code,
    this.cause,
  });

  factory ApiFailure.unknown(
    Object? cause, [
    String message = 'Something went wrong',
  ]) => ApiFailure(kind: FailureKind.unknown, message: message, cause: cause);

  final FailureKind kind;
  final int? statusCode;
  final String? code;
  final String message;
  final Object? cause;

  bool get isNetwork => kind == FailureKind.network;
  bool get isUnauthorized => kind == FailureKind.unauthorized;

  @override
  String toString() => 'ApiFailure(${kind.name}, $statusCode, $message)';
}

extension FailureKindX on FailureKind {
  /// Human-friendly default message for a failure kind.
  String get defaultMessage => switch (this) {
    FailureKind.network => 'No internet connection. Please try again.',
    FailureKind.timeout => 'Request timed out. Please try again.',
    FailureKind.server => 'Server error. Please try again later.',
    FailureKind.unauthorized => 'Session expired. Please sign in again.',
    FailureKind.validation => 'Please check your details and retry.',
    FailureKind.business => 'Request could not be completed.',
    FailureKind.cancelled => 'Request cancelled.',
    FailureKind.unknown => 'Something went wrong.',
  };
}

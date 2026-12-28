import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import '../errors/api_failure.dart';
import '../services/app_processing.dart';
import 'dio_provider.dart';
import 'request_session.dart';

/// Typed HTTP gateway for feature code.
///
/// Thin wrapper over `DioProvider.apiDio` that translates every
/// [DioException] into an [ApiFailure]. The token-refresh interceptor already
/// handles 401 bubbling; this mapping is purely about error typing.
@LazySingleton()
class ApiClient {
  ApiClient(this._dioProvider);

  final DioProvider _dioProvider;

  Dio get _dio => _dioProvider.apiDio;
  Options _sessionOptions({Map<String, dynamic>? headers}) => Options(
    headers: headers,
    extra: {requestSessionEpoch: _dioProvider.sessionEpoch?.call()},
  );

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) => _safe(
    () => _dio.get<T>(
      path,
      queryParameters: queryParameters,
      cancelToken: cancelToken,
      options: _sessionOptions(),
    ),
    showProcessing: false,
  );

  Future<Response<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
    bool showProcessing = true,
  }) => _safe(
    () => _dio.post<T>(
      path,
      data: data,
      queryParameters: queryParameters,
      cancelToken: cancelToken,
      options: _sessionOptions(),
    ),
    showProcessing: showProcessing,
  );

  /// Financial retries must carry a stable server idempotency key.
  Future<Response<T>> postIdempotent<T>(
    String path, {
    required Object data,
    required String key,
  }) => _safe(
    () => _dio.post<T>(
      path,
      data: data,
      options: _sessionOptions(headers: {'Idempotency-Key': key}),
    ),
  );

  Future<Response<T>> patch<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
    bool showProcessing = true,
  }) => _safe(
    () => _dio.patch<T>(
      path,
      data: data,
      queryParameters: queryParameters,
      cancelToken: cancelToken,
      options: _sessionOptions(),
    ),
    showProcessing: showProcessing,
  );

  Future<Response<T>> put<T>(
    String path, {
    Object? data,
    CancelToken? cancelToken,
  }) => _safe(
    () => _dio.put<T>(
      path,
      data: data,
      cancelToken: cancelToken,
      options: _sessionOptions(),
    ),
  );

  Future<Response<T>> delete<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) => _safe(
    () => _dio.delete<T>(
      path,
      data: data,
      queryParameters: queryParameters,
      cancelToken: cancelToken,
      options: _sessionOptions(),
    ),
  );

  Future<Response<T>> _safe<T>(
    Future<Response<T>> Function() run, {
    bool showProcessing = true,
  }) async {
    // Reads populate a destination's skeleton. Mutations keep the current
    // page visible behind the processing overlay.
    final finish = showProcessing ? AppProcessing.instance.begin() : null;
    try {
      return await run();
    } on DioException catch (e) {
      // Preserve the server's message (e.g. passcode lockout copy) and the
      // precise failure kind instead of falling back to a generic error.
      throw mapDioError(e);
    } finally {
      finish?.call();
    }
  }
}

/// Maps a [DioException] into an [ApiFailure] with a server-preferred message.
ApiFailure mapDioError(DioException err) {
  final message = _serverMessage(err);
  return ApiFailure(
    kind: _classify(err),
    statusCode: err.response?.statusCode,
    code: err.response?.data is Map
        ? (err.response!.data as Map)['code'] as String?
        : null,
    message: message,
    cause: err,
  );
}

FailureKind _classify(DioException err) {
  final type = err.type;
  if (type == DioExceptionType.connectionError ||
      type == DioExceptionType.connectionTimeout ||
      type == DioExceptionType.sendTimeout ||
      type == DioExceptionType.receiveTimeout) {
    return FailureKind.network;
  }
  if (type == DioExceptionType.cancel) {
    return FailureKind.cancelled;
  }
  final status = err.response?.statusCode;
  if (status == 401) return FailureKind.unauthorized;
  if (status != null && status >= 500) return FailureKind.server;
  if (status == 422) return FailureKind.validation;
  if (status != null && (status == 403 || status == 404 || status == 409)) {
    return FailureKind.business;
  }
  return FailureKind.unknown;
}

String _serverMessage(DioException err) {
  final data = err.response?.data;
  if (data is Map<String, dynamic>) {
    final raw = data['message'];
    if (raw is String && raw.isNotEmpty) return raw;
    if (raw is List && raw.isNotEmpty) {
      return raw.whereType<String>().join(', ');
    }
  }
  return _classify(err).defaultMessage;
}

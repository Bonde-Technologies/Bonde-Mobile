import 'package:dio/dio.dart';
import '../constants/endpoints.dart';
import '../storage/token_storage.dart';
import 'request_session.dart';

/// Single-flight access-token refresh.
///
/// On a 401: refreshes the token **once**, queues concurrent requests while the
/// refresh is in flight, then retries the original request. Refresh failures
/// clear the session and notify [onSessionExpired].
///
/// Uses its own [Dio] (never intercepted) to avoid recursive refresh loops.
class TokenRefreshInterceptor extends QueuedInterceptor {
  TokenRefreshInterceptor({
    required this._refreshDio,
    required this._tokenStorage,
    this.onSessionExpired,
    this.onTokensRefreshed,
    this.sessionEpoch,
  });

  final Dio _refreshDio;
  final TokenStorage _tokenStorage;

  /// Invoked when refresh is impossible (e.g. force logout).
  final Future<void> Function()? onSessionExpired;

  /// Invoked after new tokens are persisted, so in-memory session state can be
  /// kept in step with storage.
  final Future<void> Function()? onTokensRefreshed;

  final Object? Function()? sessionEpoch;
  final Map<Object?, Future<void>> _refreshing = {};

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode != 401 ||
        Endpoints.isPublicAuth(err.requestOptions.path) ||
        _isPasscodeRejection(err)) {
      return handler.next(err);
    }
    final request = err.requestOptions;
    final failedAuthorization = request.headers['Authorization'];
    try {
      checkRequestSession(request, sessionEpoch);
      final currentToken = await _tokenStorage.readAccessToken();
      checkRequestSession(request, sessionEpoch);
      // Queued 401s can arrive after a previous request already rotated tokens.
      if (failedAuthorization == null ||
          currentToken == null ||
          failedAuthorization == 'Bearer $currentToken') {
        final epoch = request.extra[requestSessionEpoch];
        await (_refreshing[epoch] ??= _refreshTokens(request).whenComplete(() {
          _refreshing.remove(epoch);
        }));
        checkRequestSession(request, sessionEpoch);
      }
    } on DioException catch (failure) {
      try {
        checkRequestSession(request, sessionEpoch);
      } on DioException catch (retired) {
        return handler.next(retired);
      }
      if (failure.type == DioExceptionType.cancel) return handler.next(failure);
      // A network/server outage is retryable and must not sign the user out.
      if (failure.response?.statusCode == 400 ||
          failure.response?.statusCode == 401 ||
          failure.response?.statusCode == 403 ||
          failure.error is FormatException) {
        final retired = await _expire(request);
        if (retired != null) return handler.next(retired);
      }
      return handler.next(err);
    }
    try {
      return handler.resolve(await _retry(err.requestOptions));
    } on DioException catch (failure) {
      try {
        checkRequestSession(request, sessionEpoch);
      } on DioException catch (retired) {
        return handler.next(retired);
      }
      // Retried requests may fail independently of a successful token refresh.
      if (failure.response?.statusCode == 401 &&
          !_isPasscodeRejection(failure)) {
        final retired = await _expire(request);
        if (retired != null) return handler.next(retired);
      }
      return handler.next(failure);
    }
  }

  Future<DioException?> _expire(RequestOptions owner) async {
    try {
      checkRequestSession(owner, sessionEpoch);
      await _tokenStorage.clearAll();
      checkRequestSession(owner, sessionEpoch);
      await onSessionExpired?.call();
      return null;
    } on DioException catch (retired) {
      return retired;
    }
  }

  // A transaction PIN failure is independent of bearer-token validity. Replaying
  // it spends another failed attempt and can incorrectly sign the user out.
  bool _isPasscodeRejection(DioException failure) {
    if (failure.response?.statusCode != 401) return false;
    final data = failure.response?.data;
    if (data is! Map) return false;
    if (const ['PASSCODE_INVALID', 'PASSCODE_LOCKED'].contains(data['code'])) {
      return true;
    }
    // Compatibility with deployed API versions without structured PIN codes.
    final raw = data['message'];
    final message = raw is String
        ? raw
        : raw is List && raw.length == 1 && raw.first is String
        ? raw.first as String
        : null;
    return message == 'Invalid passcode' ||
        message == 'Current passcode is incorrect' ||
        (message != null &&
            RegExp(
              r'^Too many failed attempts\. Passcode locked for \d+ (?:minutes|more minutes?)$',
            ).hasMatch(message));
  }

  Future<void> _refreshTokens(RequestOptions owner) async {
    checkRequestSession(owner, sessionEpoch);
    final refreshToken = await _tokenStorage.readRefreshToken();
    checkRequestSession(owner, sessionEpoch);
    if (refreshToken == null || refreshToken.isEmpty) {
      throw DioException(
        requestOptions: RequestOptions(path: ''),
        type: DioExceptionType.unknown,
        error: const FormatException('Missing refresh token'),
      );
    }

    final response = await _refreshDio.post<Map<String, dynamic>>(
      Endpoints.authRefresh,
      data: <String, dynamic>{'refreshToken': refreshToken},
    );

    checkRequestSession(owner, sessionEpoch);
    final data = response.data ?? const <String, dynamic>{};
    final rawAccess =
        data['accessToken'] ?? data['access_token'] ?? data['token'];
    final access = rawAccess is String ? rawAccess : null;
    final rawRefresh = data['refreshToken'] ?? data['refresh_token'];
    final refresh = rawRefresh is String ? rawRefresh : null;
    if (access == null || access.isEmpty) {
      throw DioException(
        requestOptions: response.requestOptions,
        error: const FormatException('Malformed refresh response'),
      );
    }

    final expiresIn = data['expiresIn'] is num
        ? (data['expiresIn'] as num).toInt()
        : 0;
    final expiry = expiresIn > 0
        ? DateTime.now().add(Duration(seconds: expiresIn))
        : DateTime.now().add(const Duration(minutes: 15));

    if (await _tokenStorage.readRefreshToken() != refreshToken) {
      throw DioException(
        requestOptions: response.requestOptions,
        type: DioExceptionType.cancel,
        error: 'Session changed during refresh',
      );
    }
    checkRequestSession(owner, sessionEpoch);
    await _tokenStorage.saveTokens(
      accessToken: access,
      refreshToken: refresh ?? refreshToken,
      expiry: expiry,
    );
    // Storage is the source of truth; without this the cubit keeps serving
    // the pre-refresh AuthSessionData, so `expiry` goes permanently stale
    // and `isExpired` latches true.
    checkRequestSession(owner, sessionEpoch);
    await onTokensRefreshed?.call();
  }

  Future<Response<dynamic>> _retry(RequestOptions options) async {
    checkRequestSession(options, sessionEpoch);
    final token = await _tokenStorage.readAccessToken();
    checkRequestSession(options, sessionEpoch);
    final retryOptions = options.copyWith(
      headers: <String, dynamic>{
        ...options.headers,
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      },
    );
    return _refreshDio.fetch<dynamic>(retryOptions);
  }
}

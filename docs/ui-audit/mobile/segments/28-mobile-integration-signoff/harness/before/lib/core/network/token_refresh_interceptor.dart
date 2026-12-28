import 'package:dio/dio.dart';

import 'package:bonde/core/constants/endpoints.dart';
import 'package:bonde/core/storage/token_storage.dart';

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
  });

  final Dio _refreshDio;
  final TokenStorage _tokenStorage;

  /// Invoked when refresh is impossible (e.g. force logout).
  final Future<void> Function()? onSessionExpired;

  /// Invoked after new tokens are persisted, so in-memory session state can be
  /// kept in step with storage.
  final Future<void> Function()? onTokensRefreshed;

  Future<void>? _refreshing;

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
    final failedAuthorization = err.requestOptions.headers['Authorization'];
    try {
      final currentToken = await _tokenStorage.readAccessToken();
      // Queued 401s can arrive after a previous request already rotated tokens.
      if (failedAuthorization == null ||
          currentToken == null ||
          failedAuthorization == 'Bearer $currentToken') {
        await (_refreshing ??= _refreshTokens().whenComplete(
          () => _refreshing = null,
        ));
      }
    } on DioException catch (failure) {
      // A network/server outage is retryable and must not sign the user out.
      if (failure.response?.statusCode == 400 ||
          failure.response?.statusCode == 401 ||
          failure.response?.statusCode == 403 ||
          failure.error is FormatException) {
        await _tokenStorage.clearAll();
        await onSessionExpired?.call();
      }
      return handler.next(err);
    }
    try {
      return handler.resolve(await _retry(err.requestOptions));
    } on DioException catch (failure) {
      // Retried requests may fail independently of a successful token refresh.
      if (failure.response?.statusCode == 401 &&
          !_isPasscodeRejection(failure)) {
        await _tokenStorage.clearAll();
        await onSessionExpired?.call();
      }
      return handler.next(failure);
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

  Future<void> _refreshTokens() async {
    final refreshToken = await _tokenStorage.readRefreshToken();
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
    await _tokenStorage.saveTokens(
      accessToken: access,
      refreshToken: refresh ?? refreshToken,
      expiry: expiry,
    );
    // Storage is the source of truth; without this the cubit keeps serving
    // the pre-refresh AuthSessionData, so `expiry` goes permanently stale
    // and `isExpired` latches true.
    await onTokensRefreshed?.call();
  }

  Future<Response<dynamic>> _retry(RequestOptions options) async {
    final token = await _tokenStorage.readAccessToken();
    final retryOptions = options.copyWith(
      headers: <String, dynamic>{
        ...options.headers,
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      },
    );
    return _refreshDio.fetch<dynamic>(retryOptions);
  }
}

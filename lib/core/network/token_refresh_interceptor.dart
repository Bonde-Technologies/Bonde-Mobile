import 'package:dio/dio.dart';

import '../constants/endpoints.dart';
import '../storage/token_storage.dart';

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

  bool _isRefreshing = false;

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final isUnauthorized = err.response?.statusCode == 401;
    // Backstop only. The real loop protection is that the refresh Dio has no
    // interceptors, so a 401 from /auth/refresh cannot reach this method at
    // all — this branch is unreachable today. It stays as a guard against
    // someone later registering this interceptor on the refresh Dio, where it
    // would turn a rejected refresh into an infinite loop.
    final isRefreshCall = err.requestOptions.path.endsWith(
      Endpoints.authRefresh,
    );

    // Never attempt recovery on the refresh call itself or non-401 errors.
    if (!isUnauthorized || isRefreshCall) {
      return handler.next(err);
    }

    try {
      await _refreshTokens();
      final response = await _retry(err.requestOptions);
      return handler.resolve(response);
    } on DioException {
      // Refresh failed — session is dead.
      await _tokenStorage.clearAll();
      await onSessionExpired?.call();
      // Propagate the ORIGINAL failure, not the refresh failure. The refresh
      // error is an internal recovery detail: a locally-thrown "missing refresh
      // token" carries no response at all, and a rejected refresh carries the
      // *refresh* endpoint's 401. Either way it would replace the answer the
      // server actually gave the caller, discarding `response.statusCode` and
      // `response.data` — so `mapDioError` could read neither the status nor the
      // server message, and a rejected sign-in collapsed to
      // `DioExceptionType.unknown` / `FailureKind.unknown` instead of surfacing
      // e.g. "Invalid email or password".
      return handler.next(err);
    }
  }

  Future<void> _refreshTokens() async {
    // Single-flight: concurrent 401s wait on the same refresh.
    while (_isRefreshing) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    _isRefreshing = true;
    try {
      final refreshToken = await _tokenStorage.readRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        throw DioException(
          requestOptions: RequestOptions(path: ''),
          type: DioExceptionType.unknown,
          error: 'Missing refresh token',
        );
      }

      final response = await _refreshDio.post<Map<String, dynamic>>(
        Endpoints.authRefresh,
        data: <String, dynamic>{'refreshToken': refreshToken},
      );

      final data = response.data ?? const <String, dynamic>{};
      final access =
          (data['accessToken'] ?? data['access_token'] ?? data['token'])
              as String?;
      final refresh =
          (data['refreshToken'] ?? data['refresh_token']) as String?;
      if (access == null || access.isEmpty) {
        throw DioException(
          requestOptions: response.requestOptions,
          error: 'Malformed refresh response',
        );
      }

      final expiresIn = (data['expiresIn'] as num?)?.toInt() ?? 0;
      final expiry = expiresIn > 0
          ? DateTime.now().add(Duration(seconds: expiresIn))
          : DateTime.now().add(const Duration(minutes: 15));

      await _tokenStorage.saveTokens(
        accessToken: access,
        refreshToken: refresh ?? refreshToken,
        expiry: expiry,
      );
      // Storage is the source of truth; without this the cubit keeps serving
      // the pre-refresh AuthSessionData, so `expiry` goes permanently stale
      // and `isExpired` latches true.
      await onTokensRefreshed?.call();
    } finally {
      _isRefreshing = false;
    }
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

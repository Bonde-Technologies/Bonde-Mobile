import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';

import '../config/app_config.dart';
import '../errors/api_failure.dart';
import '../storage/token_storage.dart';
import 'auth_interceptor.dart';
import 'token_refresh_interceptor.dart';

/// Builds the application [Dio] instances.
///
/// * `apiDio` — authenticated client (auth + refresh + error + log).
/// * `refreshDio` — bare client used for token refresh (never intercepted).
///
/// Registered by injectable so the whole `ApiClient` dependency chain resolves
/// through codegen; the constructor takes public named parameters because
/// injectable cannot inject private ones.
@lazySingleton
class DioProvider {
  DioProvider({
    required AppConfig config,
    required TokenStorage tokenStorage,
    // ignore: prefer_initializing_formals
  }) : _config = config,
       // ignore: prefer_initializing_formals
       _tokenStorage = tokenStorage;

  final AppConfig _config;
  final TokenStorage _tokenStorage;

  /// Invoked by the refresh interceptor when the session is unrecoverable.
  /// Wired by `SessionCubit` during bootstrap.
  Future<void> Function()? onSessionExpired;

  /// Invoked by the refresh interceptor once new tokens are persisted.
  /// Wired by `SessionCubit` during bootstrap.
  Future<void> Function()? onTokensRefreshed;

  late final Dio _refreshDio = _buildRefreshDio();
  late final Dio _apiDio = _buildApiDio();

  Dio get apiDio => _apiDio;
  Dio get refreshDio => _refreshDio;

  AppConfig get config => _config;

  Dio _baseDio() => Dio(
    BaseOptions(
      baseUrl: _config.apiBaseUrl,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      sendTimeout: const Duration(seconds: 30),
      headers: const <String, dynamic>{'Accept': 'application/json'},
      responseType: ResponseType.json,
    ),
  );

  Dio _buildRefreshDio() => _baseDio();

  Dio _buildApiDio() {
    final dio = _baseDio();
    dio.interceptors.add(AuthInterceptor(_tokenStorage));
    dio.interceptors.add(
      TokenRefreshInterceptor(
        refreshDio: _refreshDio,
        tokenStorage: _tokenStorage,
        onSessionExpired: () async => onSessionExpired?.call(),
        onTokensRefreshed: () async => onTokensRefreshed?.call(),
      ),
    );
    if (!_config.isProduction) {
      dio.interceptors.add(
        PrettyDioLogger(
          requestHeader: false,
          filter: (options, _) =>
              !options.path.endsWith('/credentials') &&
              !options.path.contains('/finance/'),
        ),
      );
    }
    return dio;
  }

  /// Normalises any thrown error into a typed [ApiFailure].
  ApiFailure toApiFailure(Object error) =>
      error is ApiFailure ? error : ApiFailure.unknown(error);
}

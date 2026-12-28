import 'package:dio/dio.dart';
import '../constants/endpoints.dart';
import '../storage/token_storage.dart';
import 'request_session.dart';

/// Attaches the access token to every request except public/anonymous ones.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._tokenStorage, {this.sessionEpoch});
  final Object? Function()? sessionEpoch;

  final TokenStorage _tokenStorage;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (Endpoints.isPublicAuth(options.path)) {
      options.headers.remove('Authorization');
      return handler.next(options);
    }
    options.extra.putIfAbsent(requestSessionEpoch, () => sessionEpoch?.call());
    final token = await _tokenStorage.readAccessToken();
    try {
      checkRequestSession(options, sessionEpoch);
    } on DioException catch (error) {
      return handler.reject(error);
    }
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    return handler.next(options);
  }
}

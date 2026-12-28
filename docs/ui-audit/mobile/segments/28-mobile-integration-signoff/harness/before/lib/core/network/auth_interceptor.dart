import 'package:dio/dio.dart';

import 'package:bonde/core/constants/endpoints.dart';
import 'package:bonde/core/storage/token_storage.dart';

/// Attaches the access token to every request except public/anonymous ones.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._tokenStorage);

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
    final token = await _tokenStorage.readAccessToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    return handler.next(options);
  }
}

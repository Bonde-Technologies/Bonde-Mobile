import 'package:bonde/core/network/auth_interceptor.dart';
import 'package:bonde/core/storage/token_storage.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/mock_adapter.dart';

class _FakeTokenStorage implements TokenStorage {
  String? accessToken;
  String? refreshToken;

  @override
  Future<String?> readAccessToken() async => accessToken;

  @override
  Future<String?> readRefreshToken() async => refreshToken;

  @override
  Future<DateTime?> readExpiry() async => null;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
    required DateTime expiry,
  }) async {
    this.accessToken = accessToken;
    this.refreshToken = refreshToken;
  }

  @override
  Future<void> clearAll() async {
    accessToken = null;
    refreshToken = null;
  }
}

void main() {
  late _FakeTokenStorage storage;
  late MockAdapter adapter;
  late Dio dio;

  Dio buildDio() {
    final d = Dio(BaseOptions(baseUrl: 'http://localhost:3001/api'))
      ..httpClientAdapter = adapter
      ..interceptors.add(AuthInterceptor(storage));
    return d;
  }

  setUp(() {
    storage = _FakeTokenStorage();
    adapter = MockAdapter((_) => jsonResponse({'ok': true}));
    dio = buildDio();
  });

  tearDown(() => dio.close(force: true));

  test('attaches a Bearer header when a token is stored', () async {
    storage.accessToken = 'access-token-123';

    await dio.get<dynamic>('/profile');

    expect(
      adapter.lastRequest.headers['Authorization'],
      'Bearer access-token-123',
    );
  });

  test('omits the header entirely when no token is stored', () async {
    await dio.get<dynamic>('/profile');

    expect(adapter.lastRequest.headers, isNot(contains('Authorization')));
  });

  test('omits the header when the stored token is an empty string', () async {
    // A blank token must not become `Authorization: Bearer ` — some gateways
    // reject that as malformed rather than treating it as anonymous.
    storage.accessToken = '';

    await dio.get<dynamic>('/profile');

    expect(adapter.lastRequest.headers, isNot(contains('Authorization')));
  });

  test('overwrites a stale Authorization header from the caller', () async {
    storage.accessToken = 'fresh-token';

    await dio.get<dynamic>(
      '/profile',
      options: Options(headers: {'Authorization': 'Bearer stale-token'}),
    );

    expect(adapter.lastRequest.headers['Authorization'], 'Bearer fresh-token');
  });

  test('reads the token per request, not once at construction', () async {
    await dio.get<dynamic>('/first');
    expect(adapter.lastRequest.headers, isNot(contains('Authorization')));

    // Simulates a login completing after the client was already built — the
    // header must appear on the very next request.
    storage.accessToken = 'token-after-login';
    await dio.get<dynamic>('/second');

    expect(
      adapter.lastRequest.headers['Authorization'],
      'Bearer token-after-login',
    );
  });
  test(
    'public authentication does not send a previous account bearer',
    () async {
      storage.accessToken = 'previous-account';
      await dio.post<dynamic>(
        '/auth/login',
        data: {'email': 'user@example.com'},
      );
      expect(adapter.lastRequest.headers, isNot(contains('Authorization')));
    },
  );
}

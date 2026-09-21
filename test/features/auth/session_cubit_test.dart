import 'package:bonde/core/models/session_state.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/storage/token_storage.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MemoryTokenStorage implements TokenStorage {
  String? _access;
  String? _refresh;
  DateTime? _expiry;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
    required DateTime expiry,
  }) async {
    _access = accessToken;
    _refresh = refreshToken;
    _expiry = expiry;
  }

  @override
  Future<String?> readAccessToken() async => _access;

  @override
  Future<String?> readRefreshToken() async => _refresh;

  @override
  Future<DateTime?> readExpiry() async => _expiry;

  @override
  Future<void> clearAll() async {
    _access = null;
    _refresh = null;
    _expiry = null;
  }
}

class _MockApiClient extends Mock implements ApiClient {}

void main() {
  late _MemoryTokenStorage storage;
  late _MockApiClient api;

  setUp(() {
    storage = _MemoryTokenStorage();
    api = _MockApiClient();
  });

  test('emits loggedOut when no tokens are stored', () async {
    final cubit = SessionCubit(tokenStorage: storage, apiClient: api);
    await pumpEventQueue();
    expect(cubit.state, const SessionState.loggedOut());
    await cubit.close();
  });

  test('emits authenticated when valid tokens are stored', () async {
    await storage.saveTokens(
      accessToken: 'access',
      refreshToken: 'refresh',
      expiry: DateTime.now().add(const Duration(minutes: 30)),
    );
    when(() => api.get<dynamic>(any())).thenAnswer(
      (_) async => Response<dynamic>(
        statusCode: 200,
        requestOptions: RequestOptions(path: '/auth/me'),
        data: <String, dynamic>{
          'id': 'u1',
          'email': 'a@b.co',
          'fullName': 'Ada',
          'isEmailVerified': true,
        },
      ),
    );

    final cubit = SessionCubit(tokenStorage: storage, apiClient: api);
    await pumpEventQueue();

    final state = cubit.state;
    expect(state, isA<SessionAuthenticated>());
    expect((state as SessionAuthenticated).user?.email, 'a@b.co');
    await cubit.close();
  });

  test('logout clears storage and emits loggedOut', () async {
    await storage.saveTokens(
      accessToken: 'access',
      refreshToken: 'refresh',
      expiry: DateTime.now().add(const Duration(minutes: 30)),
    );
    when(() => api.get<dynamic>(any())).thenAnswer(
      (_) async => Response<dynamic>(
        statusCode: 200,
        requestOptions: RequestOptions(path: '/auth/me'),
        data: <String, dynamic>{'id': 'u1', 'email': 'a@b.co'},
      ),
    );

    final cubit = SessionCubit(tokenStorage: storage, apiClient: api);
    await pumpEventQueue();
    await cubit.logout();

    expect(cubit.state, const SessionState.loggedOut());
    expect(await storage.readAccessToken(), isNull);
    await cubit.close();
  });

  test('onSessionExpired clears storage and emits sessionExpired', () async {
    final cubit = SessionCubit(tokenStorage: storage, apiClient: api);
    await pumpEventQueue();
    await cubit.onSessionExpired();
    expect(cubit.state, const SessionState.sessionExpired());
    await cubit.close();
  });
}

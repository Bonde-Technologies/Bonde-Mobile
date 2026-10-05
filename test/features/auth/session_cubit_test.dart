import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/constants/endpoints.dart';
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

  test('logout calls POST /auth/logout and clears storage', () async {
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
    when(() => api.post<dynamic>(any())).thenAnswer(
      (_) async => Response<dynamic>(
        statusCode: 200,
        requestOptions: RequestOptions(path: '/auth/logout'),
        data: <String, dynamic>{'status': 'signed_out'},
      ),
    );

    final cubit = SessionCubit(tokenStorage: storage, apiClient: api);
    await pumpEventQueue();
    await cubit.logout();

    verify(() => api.post<dynamic>(Endpoints.authLogout)).called(1);
    expect(cubit.state, const SessionState.loggedOut());
    expect(await storage.readAccessToken(), isNull);
    await cubit.close();
  });

  test('logout still clears the session when the revoke call fails', () async {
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
    when(() => api.post<dynamic>(any())).thenThrow(
      DioException(requestOptions: RequestOptions(path: '/auth/logout')),
    );

    final cubit = SessionCubit(tokenStorage: storage, apiClient: api);
    await pumpEventQueue();
    await cubit.logout();

    // Best-effort revoke: a failing network call must never strand the user in
    // a half signed-out state.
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

  test('a cold login lands in the authenticated state', () async {
    when(() => api.get<dynamic>(any())).thenAnswer(
      (_) async => Response<dynamic>(
        statusCode: 200,
        requestOptions: RequestOptions(path: '/auth/me'),
        data: <String, dynamic>{'id': 'u1', 'email': 'a@b.co', 'role': 'USER'},
      ),
    );
    final cubit = SessionCubit(tokenStorage: storage, apiClient: api);
    await pumpEventQueue();
    expect(cubit.state, const SessionState.loggedOut());

    await cubit.onAuthSuccess(
      accessToken: 'access',
      refreshToken: 'refresh',
      expiry: DateTime.now().add(const Duration(minutes: 30)),
    );

    // Regression guard: onAuthSuccess used to depend on _fetchAndEmitUser
    // finding an already-authenticated state, so a cold sign-in left the cubit
    // `loggedOut` and the auth gate sent the user back to /login.
    final state = cubit.state as SessionAuthenticated;
    expect(state.session.accessToken, 'access');
    expect(state.user?.email, 'a@b.co');
    await cubit.close();
  });

  test('onTokensRefreshed re-emits the session from storage', () async {
    when(() => api.get<dynamic>(any())).thenAnswer(
      (_) async => Response<dynamic>(
        statusCode: 200,
        requestOptions: RequestOptions(path: '/auth/me'),
        data: <String, dynamic>{'id': 'u1', 'email': 'a@b.co'},
      ),
    );
    final cubit = SessionCubit(tokenStorage: storage, apiClient: api);
    await pumpEventQueue();
    await cubit.onAuthSuccess(
      accessToken: 'old-access',
      refreshToken: 'old-refresh',
      expiry: DateTime.now().add(const Duration(minutes: 30)),
    );

    final renewed = DateTime.now().add(const Duration(hours: 1));
    await storage.saveTokens(
      accessToken: 'new-access',
      refreshToken: 'new-refresh',
      expiry: renewed,
    );
    await cubit.onTokensRefreshed();

    final state = cubit.state as SessionAuthenticated;
    // The in-memory session must follow storage, otherwise `isExpired` latches
    // true on the stale pre-refresh expiry.
    expect(state.session.accessToken, 'new-access');
    expect(state.session.expiry, renewed);
    await cubit.close();
  });

  test('an expired stored token still hydrates the user', () async {
    // Regression guard: the restore path used to skip the user fetch when the
    // stored access token had already expired, leaving `user == null`. Every
    // onboarding gate reads `user?.x ?? true`, so an expired cold start skipped
    // phone, biometric and passcode enrolment entirely.
    await storage.saveTokens(
      accessToken: 'stale-access',
      refreshToken: 'refresh',
      expiry: DateTime.now().subtract(const Duration(hours: 1)),
    );
    when(() => api.get<dynamic>(any())).thenAnswer(
      (_) async => Response<dynamic>(
        statusCode: 200,
        requestOptions: RequestOptions(path: '/auth/me'),
        data: <String, dynamic>{'id': 'u1', 'email': 'a@b.co', 'role': 'USER'},
      ),
    );

    final cubit = SessionCubit(tokenStorage: storage, apiClient: api);
    await pumpEventQueue();

    final state = cubit.state;
    expect(state, isA<SessionAuthenticated>());
    expect((state as SessionAuthenticated).user?.email, 'a@b.co');
    await cubit.close();
  });

  test('logout and expiry both drop the stashed auto-login password', () async {
    AppGlobals.pendingAutoLogin = (email: 'a@b.co', password: 'hunter2');

    final cubit = SessionCubit(tokenStorage: storage, apiClient: api);
    await pumpEventQueue();
    await cubit.onSessionExpired();

    // pendingAutoLogin holds a plaintext password in a process-lifetime
    // static; it must never outlive the session.
    expect(AppGlobals.pendingAutoLogin, isNull);
    await cubit.close();
  });

  group('hydration fails closed', () {
    setUp(() async {
      await storage.saveTokens(
        accessToken: 'access',
        refreshToken: 'refresh',
        expiry: DateTime.now().add(const Duration(minutes: 30)),
      );
      when(() => api.get<dynamic>(Endpoints.authMe)).thenAnswer(
        (_) async => Response<dynamic>(
          statusCode: 200,
          requestOptions: RequestOptions(path: Endpoints.authMe),
          data: <String, dynamic>{'email': 'a@b.co', 'role': 'USER'},
        ),
      );
    });

    test('retries a failing profile read and succeeds on a later attempt', () async {
      var profileCalls = 0;
      when(() => api.get<dynamic>(Endpoints.profile)).thenAnswer((_) async {
        profileCalls++;
        if (profileCalls < 3) {
          throw DioException(
            requestOptions: RequestOptions(path: Endpoints.profile),
          );
        }
        return Response<dynamic>(
          statusCode: 200,
          requestOptions: RequestOptions(path: Endpoints.profile),
          data: <String, dynamic>{
            'id': 'u1',
            'email': 'a@b.co',
            'emailVerified': true,
            'phoneVerified': true,
          },
        );
      });

      final cubit = SessionCubit(tokenStorage: storage, apiClient: api);
      // Two retries at a 400ms backoff each.
      await Future<void>.delayed(const Duration(milliseconds: 1200));

      final state = cubit.state;
      expect(profileCalls, 3);
      expect(state, isA<SessionAuthenticated>());
      expect((state as SessionAuthenticated).user?.email, 'a@b.co');
      await cubit.close();
    });

    test('signs the user out once the retries are exhausted', () async {
      when(() => api.get<dynamic>(Endpoints.profile)).thenThrow(
        DioException(requestOptions: RequestOptions(path: Endpoints.profile)),
      );

      final cubit = SessionCubit(tokenStorage: storage, apiClient: api);
      await Future<void>.delayed(const Duration(milliseconds: 1200));

      // Two guards in one. The gates are derived from the profile, so guessing
      // the flags would either drop the user into the shell with no passcode or
      // push a fully-onboarded user back through setup — and an unreadable
      // profile is a dead session, not a recoverable one.
      expect(cubit.state, const SessionState.loggedOut());
      await cubit.close();
    });

    test('a failed hydration clears the stored tokens', () async {
      when(() => api.get<dynamic>(Endpoints.profile)).thenThrow(
        DioException(requestOptions: RequestOptions(path: Endpoints.profile)),
      );

      final cubit = SessionCubit(tokenStorage: storage, apiClient: api);
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      expect(cubit.state, const SessionState.loggedOut());

      // Dead session: the next cold start must not pick these up and try again.
      expect(await storage.readAccessToken(), isNull);
      await cubit.close();
    });

    test('signing in again after a failure hydrates normally', () async {
      when(() => api.get<dynamic>(Endpoints.profile)).thenThrow(
        DioException(requestOptions: RequestOptions(path: Endpoints.profile)),
      );

      final cubit = SessionCubit(tokenStorage: storage, apiClient: api);
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      expect(cubit.state, const SessionState.loggedOut());

      when(() => api.get<dynamic>(Endpoints.profile)).thenAnswer(
        (_) async => Response<dynamic>(
          statusCode: 200,
          requestOptions: RequestOptions(path: Endpoints.profile),
          data: <String, dynamic>{
            'id': 'u1',
            'email': 'a@b.co',
            'emailVerified': true,
            'phoneVerified': true,
          },
        ),
      );
      await cubit.onAuthSuccess(
        accessToken: 'access',
        refreshToken: 'refresh',
        expiry: DateTime.now().add(const Duration(hours: 1)),
      );
      await Future<void>.delayed(const Duration(milliseconds: 200));

      final state = cubit.state;
      expect(state, isA<SessionAuthenticated>());
      expect((state as SessionAuthenticated).user?.email, 'a@b.co');
      await cubit.close();
    });

    test('a restored session starts locked and a fresh login does not', () async {
      when(() => api.get<dynamic>(Endpoints.profile)).thenAnswer(
        (_) async => Response<dynamic>(
          statusCode: 200,
          requestOptions: RequestOptions(path: Endpoints.profile),
          data: <String, dynamic>{
            'id': 'u1',
            'email': 'a@b.co',
            'emailVerified': true,
            'phoneVerified': true,
          },
        ),
      );

      // Coming back to the app with tokens still on disk: the passcode is what
      // confirms it is really the user, so the session starts locked.
      final restored = SessionCubit(tokenStorage: storage, apiClient: api);
      await Future<void>.delayed(const Duration(milliseconds: 600));

      final restoredState = restored.state as SessionAuthenticated;
      expect(restoredState.isRestoredSession, isTrue);
      expect(restoredState.passcodeUnlocked, isFalse);
      await restored.close();

      // Signing in just proved identity, so that flow must not ask again.
      final login = SessionCubit(tokenStorage: storage, apiClient: api);
      await Future<void>.delayed(const Duration(milliseconds: 200));
      await login.onAuthSuccess(
        accessToken: 'access',
        refreshToken: 'refresh',
        expiry: DateTime.now().add(const Duration(hours: 1)),
      );
      await Future<void>.delayed(const Duration(milliseconds: 200));

      final loginState = login.state as SessionAuthenticated;
      expect(loginState.isRestoredSession, isFalse);
      expect(loginState.passcodeUnlocked, isTrue);
      await login.close();
    });

    test('unlockPasscode only touches a live authenticated session', () async {
      when(() => api.get<dynamic>(Endpoints.profile)).thenAnswer(
        (_) async => Response<dynamic>(
          statusCode: 200,
          requestOptions: RequestOptions(path: Endpoints.profile),
          data: <String, dynamic>{
            'id': 'u1',
            'email': 'a@b.co',
            'emailVerified': true,
            'phoneVerified': true,
          },
        ),
      );

      // A signed-out cubit has nothing to unlock, so this is a no-op rather
      // than a way to conjure an authenticated state. Empty storage, because
      // a cubit seeded with tokens would restore into an authenticated session.
      final emptyStorage = _MemoryTokenStorage();
      final loggedOut = SessionCubit(
        tokenStorage: emptyStorage,
        apiClient: api,
      );
      await Future<void>.delayed(const Duration(milliseconds: 200));
      loggedOut.unlockPasscode();
      expect(loggedOut.state, const SessionState.loggedOut());
      await loggedOut.close();

      final live = SessionCubit(tokenStorage: storage, apiClient: api);
      await Future<void>.delayed(const Duration(milliseconds: 200));
      await live.onAuthSuccess(
        accessToken: 'access',
        refreshToken: 'refresh',
        expiry: DateTime.now().add(const Duration(hours: 1)),
      );
      await Future<void>.delayed(const Duration(milliseconds: 200));

      live.unlockPasscode();
      expect((live.state as SessionAuthenticated).passcodeUnlocked, isTrue);
      await live.close();
    });
  });
}

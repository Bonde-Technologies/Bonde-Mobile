import 'dart:async';

import 'package:bonde/core/config/app_config.dart';
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/constants/endpoints.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/models/session_state.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/storage/token_storage.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/passcode/data/passcode_repository.dart';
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

class _MockPasscodeRepository extends Mock implements PasscodeRepository {}

/// A well-formed `/profile` payload. The verification flags drive the
/// downstream gates, so a test overrides only the one it is about.
Map<String, dynamic> _profile({
  String email = 'a@b.co',
  bool emailVerified = true,
  bool phoneVerified = true,
}) => <String, dynamic>{
  'id': 'u1',
  'email': email,
  'emailVerified': emailVerified,
  'phoneVerified': phoneVerified,
};

Response<dynamic> _profileResponse(
  Map<String, dynamic> data, {
  String path = Endpoints.profile,
}) => Response<dynamic>(
  statusCode: 200,
  requestOptions: RequestOptions(path: path),
  data: data,
);

DioException _networkFailure([String path = Endpoints.profile]) =>
    DioException(requestOptions: RequestOptions(path: path));

void main() {
  late _MemoryTokenStorage storage;
  late _MockApiClient api;
  late _MockPasscodeRepository passcodes;

  setUp(() {
    storage = _MemoryTokenStorage();
    api = _MockApiClient();
    passcodes = _MockPasscodeRepository();
    // Passcode-free is the default: it is the case routing is most sensitive
    // to, and a test that wants the other branch says so explicitly.
    when(() => passcodes.hasPasscode()).thenAnswer((_) async => false);
    when(
      () => api.get<dynamic>(Endpoints.profile),
    ).thenAnswer((_) async => _profileResponse(_profile()));
  });

  SessionCubit build() => SessionCubit(
    tokenStorage: storage,
    apiClient: api,
    passcodeRepository: passcodes,
  );

  /// Stores a live session so the constructor's restore finds one.
  Future<void> storeLiveSession({
    Duration expiry = const Duration(minutes: 30),
  }) => storage.saveTokens(
    accessToken: 'access',
    refreshToken: 'refresh',
    expiry: DateTime.now().add(expiry),
  );

  /// Long enough for three attempts at a 400ms backoff.
  const settle = Duration(milliseconds: 1400);

  group('cold start with no stored session', () {
    test('emits loggedOut', () async {
      final cubit = build();
      await pumpEventQueue();

      expect(cubit.state, const SessionState.loggedOut());
      await cubit.close();
    });

    test('touches the network zero times', () async {
      final cubit = build();
      await pumpEventQueue();

      // Stage 0 answered there is no session, so there is nothing to ask. The
      // old code fetched `/auth/me` first and only then noticed.
      verifyNever(() => passcodes.hasPasscode());
      verifyNever(() => api.get<dynamic>(any()));
      await cubit.close();
    });
  });

  test(
    'an older profile response cannot overwrite a later account login',
    () async {
      await storeLiveSession();
      final old = Completer<Response<dynamic>>();
      var calls = 0;
      when(() => api.get<dynamic>(Endpoints.profile)).thenAnswer((_) async {
        calls++;
        return calls == 1
            ? old.future
            : _profileResponse({
                ..._profile(email: 'new@example.com'),
                'id': 'new-user',
              });
      });
      final cubit = build();
      await Future<void>.delayed(settle);
      await cubit.onAuthSuccess(
        accessToken: 'new-access',
        refreshToken: 'new-refresh',
        expiry: DateTime.now().add(const Duration(hours: 1)),
      );
      await Future<void>.delayed(settle);
      old.complete(_profileResponse(_profile(email: 'old@example.com')));
      await Future<void>.delayed(settle);
      expect(
        (cubit.state as SessionAuthenticated).user?.email,
        'new@example.com',
      );
      expect(
        (cubit.state as SessionAuthenticated).session.accessToken,
        'new-access',
      );
      await cubit.close();
    },
  );

  testWidgets('a nine-second successful cold start preserves the session', (
    tester,
  ) async {
    await storeLiveSession();
    when(() => passcodes.hasPasscode()).thenAnswer(
      (_) => Future<bool>.delayed(const Duration(seconds: 9), () => true),
    );
    final cubit = build();
    await tester.pump();
    await tester.pump(const Duration(seconds: 9));
    await tester.pump();
    expect(cubit.state, isA<SessionAuthenticated>());
    expect((cubit.state as SessionAuthenticated).passcodeSet, isTrue);
    expect((cubit.state as SessionAuthenticated).user?.email, 'a@b.co');
    expect(await storage.readAccessToken(), 'access');
    await cubit.close();
  });
  testWidgets(
    'an unanswered cold start remains bounded and a late reply cannot restore it',
    (tester) async {
      await storeLiveSession();
      final gate = Completer<bool>();
      when(() => passcodes.hasPasscode()).thenAnswer((_) => gate.future);
      final cubit = build();
      await tester.pump();
      await tester.pump(const Duration(seconds: 16));
      expect(cubit.state, const SessionState.loggedOut());
      expect(await storage.readAccessToken(), isNull);
      gate.complete(true);
      await tester.pump();
      expect(cubit.state, const SessionState.loggedOut());
      await cubit.close();
    },
  );
  group('restoring a live session', () {
    test('answers the passcode question before the profile', () async {
      await storeLiveSession();
      final order = <String>[];
      when(() => passcodes.hasPasscode()).thenAnswer((_) async {
        order.add('passcode');
        return true;
      });
      when(() => api.get<dynamic>(Endpoints.profile)).thenAnswer((_) async {
        order.add('profile');
        return _profileResponse(_profile());
      });

      final cubit = build();
      await Future<void>.delayed(settle);

      // Stage 1 gates the passcode screen; stage 2 only feeds verification.
      // Reversing them puts a spinner between the user and their passcode.
      expect(order, <String>['passcode', 'profile']);
      await cubit.close();
    });

    test('emits the passcode answer before the user is known', () async {
      await storeLiveSession();
      when(() => passcodes.hasPasscode()).thenAnswer((_) async => true);

      final seen = <SessionState>[];
      final cubit = build();
      final sub = cubit.stream.listen(seen.add);
      await Future<void>.delayed(settle);

      // The unlock gate must be able to act on `passcodeSet` while `user` is
      // still null. Resolving both at once reintroduces the wait.
      expect(
        seen.whereType<SessionAuthenticated>().any(
          (s) => s.passcodeSet == true && s.user == null,
        ),
        isTrue,
        reason: 'never emitted passcodeSet while the profile was pending',
      );

      final state = cubit.state as SessionAuthenticated;
      expect(state.passcodeSet, isTrue);
      expect(state.user?.email, 'a@b.co');
      await sub.cancel();
      await cubit.close();
    });

    test('a user with no passcode is recorded as passcodeSet false', () async {
      await storeLiveSession();

      final cubit = build();
      await Future<void>.delayed(settle);

      expect((cubit.state as SessionAuthenticated).passcodeSet, isFalse);
      await cubit.close();
    });

    test('a restored session starts locked', () async {
      await storeLiveSession();
      when(() => passcodes.hasPasscode()).thenAnswer((_) async => true);

      final cubit = build();
      await Future<void>.delayed(settle);

      final state = cubit.state as SessionAuthenticated;
      expect(state.isRestoredSession, isTrue);
      expect(state.passcodeUnlocked, isFalse);
      await cubit.close();
    });

    test('an expired stored token still hydrates', () async {
      // Regression guard: the restore used to skip the fetch when the stored
      // access token had already expired, leaving `user == null` forever — and
      // every gate read `user?.x ?? true`, so a cold start skipped onboarding
      // entirely.
      await storeLiveSession(expiry: const Duration(hours: -1));

      final cubit = build();
      await Future<void>.delayed(settle);

      expect((cubit.state as SessionAuthenticated).user?.email, 'a@b.co');
      await cubit.close();
    });

    test('a token refresh keeps the passcode answer', () async {
      await storeLiveSession();
      when(() => passcodes.hasPasscode()).thenAnswer((_) async => true);

      final cubit = build();
      await Future<void>.delayed(settle);

      final renewed = DateTime.now().add(const Duration(hours: 1));
      await storage.saveTokens(
        accessToken: 'new-access',
        refreshToken: 'new-refresh',
        expiry: renewed,
      );
      await cubit.onTokensRefreshed();

      final state = cubit.state as SessionAuthenticated;
      expect(state.session.accessToken, 'new-access');
      expect(state.session.expiry, renewed);
      // Dropping this would read as "unknown" and re-park the user on the
      // loading screen in the middle of a refresh.
      expect(state.passcodeSet, isTrue);
      expect(state.user?.email, 'a@b.co');
      await cubit.close();
    });
  });

  group('fresh sign-in', () {
    test('a fresh account without a PIN is marked for setup', () async {
      final cubit = build();
      await pumpEventQueue();
      await cubit.onAuthSuccess(
        accessToken: 'access',
        refreshToken: 'refresh',
        expiry: DateTime.now().add(const Duration(hours: 1)),
      );
      await Future<void>.delayed(settle);
      expect((cubit.state as SessionAuthenticated).passcodeSet, isFalse);
      await cubit.close();
    });

    test(
      'a fresh login with unreadable passcode status clears tokens',
      () async {
        when(() => passcodes.hasPasscode()).thenThrow(_networkFailure());
        final cubit = build();
        await pumpEventQueue();
        await cubit.onAuthSuccess(
          accessToken: 'access',
          refreshToken: 'refresh',
          expiry: DateTime.now().add(const Duration(hours: 1)),
        );
        await Future<void>.delayed(const Duration(milliseconds: 1100));
        expect(cubit.state, const SessionState.loggedOut());
        expect(await storage.readAccessToken(), isNull);
        await cubit.close();
      },
    );
    test('lands in the authenticated state', () async {
      final cubit = build();
      await pumpEventQueue();
      expect(cubit.state, const SessionState.loggedOut());

      await cubit.onAuthSuccess(
        accessToken: 'access',
        refreshToken: 'refresh',
        expiry: DateTime.now().add(const Duration(minutes: 30)),
      );
      await Future<void>.delayed(settle);

      // Regression guard: onAuthSuccess used to depend on a fetch finding an
      // already-authenticated state, so a cold sign-in left the cubit
      // `loggedOut` and the auth gate sent the user straight back to /login.
      final state = cubit.state as SessionAuthenticated;
      expect(state.session.accessToken, 'access');
      expect(state.user?.email, 'a@b.co');
      await cubit.close();
    });

    test('starts unlocked and is never a restore', () async {
      final cubit = build();
      await pumpEventQueue();
      await cubit.onAuthSuccess(
        accessToken: 'access',
        refreshToken: 'refresh',
        expiry: DateTime.now().add(const Duration(hours: 1)),
      );
      await Future<void>.delayed(settle);

      final state = cubit.state as SessionAuthenticated;
      expect(state.isRestoredSession, isFalse);
      expect(state.passcodeUnlocked, isTrue);
      await cubit.close();
    });

    test(
      'resolves the passcode question from the account, not a guess',
      () async {
        // Signing in proves nothing about the passcode: a new account has none,
        // a returning one usually does, and the auth response does not say.
        when(() => passcodes.hasPasscode()).thenAnswer((_) async => true);

        final cubit = build();
        await pumpEventQueue();
        await cubit.onAuthSuccess(
          accessToken: 'access',
          refreshToken: 'refresh',
          expiry: DateTime.now().add(const Duration(hours: 1)),
        );
        await Future<void>.delayed(settle);

        expect((cubit.state as SessionAuthenticated).passcodeSet, isTrue);
        await cubit.close();
      },
    );
  });

  group('hydration fails closed', () {
    setUp(() => storeLiveSession());

    test('retries a failing profile read and succeeds later', () async {
      var calls = 0;
      when(() => api.get<dynamic>(Endpoints.profile)).thenAnswer((_) async {
        calls++;
        if (calls < 3) throw _networkFailure();
        return _profileResponse(_profile());
      });

      final cubit = build();
      await Future<void>.delayed(settle);

      expect(calls, 3);
      final state = cubit.state;
      expect(state, isA<SessionAuthenticated>());
      expect((state as SessionAuthenticated).user?.email, 'a@b.co');
      await cubit.close();
    });

    test('retries an unreadable passcode answer', () async {
      var calls = 0;
      when(() => passcodes.hasPasscode()).thenAnswer((_) async {
        calls++;
        if (calls < 3) throw _networkFailure(Endpoints.passcode);
        return true;
      });

      final cubit = build();
      await Future<void>.delayed(settle);

      expect(calls, 3);
      expect((cubit.state as SessionAuthenticated).passcodeSet, isTrue);
      await cubit.close();
    });

    test(
      'signs the user out once the passcode retries are exhausted',
      () async {
        // An unreadable passcode answer is the worst possible guess: `false`
        // pushes a user with a passcode into setup, `true` drops a user without
        // one into the shell. Neither is defensible, so the session goes.
        when(() => passcodes.hasPasscode()).thenThrow(_networkFailure());

        final cubit = build();
        await Future<void>.delayed(settle);

        expect(cubit.state, const SessionState.loggedOut());
        await cubit.close();
      },
    );

    test('a failed profile hydration clears the stored tokens', () async {
      // Dead session: the next cold start must not pick these up and retry.
      when(
        () => api.get<dynamic>(Endpoints.profile),
      ).thenThrow(_networkFailure());

      final cubit = build();
      await Future<void>.delayed(settle);

      expect(cubit.state, const SessionState.loggedOut());
      expect(await storage.readAccessToken(), isNull);
      await cubit.close();
    });

    test('never parks on an unresolved profile', () async {
      // Stage 1 answers, so the user is on the passcode screen with nothing
      // else in flight. If stage 2 gave up quietly there is no pending work to
      // release the router and `/loading` becomes permanent.
      when(
        () => api.get<dynamic>(Endpoints.profile),
      ).thenThrow(_networkFailure());

      final cubit = build();
      await Future<void>.delayed(settle);

      final state = cubit.state;
      expect(state, isNot(isA<SessionAuthenticated>()));
      await cubit.close();
    });

    test('signing in again after a failure hydrates normally', () async {
      when(
        () => api.get<dynamic>(Endpoints.profile),
      ).thenThrow(_networkFailure());

      final cubit = build();
      await Future<void>.delayed(settle);
      expect(cubit.state, const SessionState.loggedOut());

      when(
        () => api.get<dynamic>(Endpoints.profile),
      ).thenAnswer((_) async => _profileResponse(_profile()));
      await cubit.onAuthSuccess(
        accessToken: 'access',
        refreshToken: 'refresh',
        expiry: DateTime.now().add(const Duration(hours: 1)),
      );
      await Future<void>.delayed(settle);

      expect((cubit.state as SessionAuthenticated).user?.email, 'a@b.co');
      await cubit.close();
    });

    test('a late passcode reply cannot resurrect a settled boot', () async {
      final gate = Completer<bool>();
      when(() => passcodes.hasPasscode()).thenAnswer((_) => gate.future);

      final cubit = build();
      await pumpEventQueue();
      await cubit.onSessionExpired();
      expect(cubit.state, const SessionState.sessionExpired());

      // The watchdog already tore the session down; this reply is stale.
      gate.complete(true);
      await Future<void>.delayed(const Duration(milliseconds: 200));

      expect(cubit.state, const SessionState.sessionExpired());
      await cubit.close();
    });
  });

  group('passcode commands', () {
    for (final flavor in AppFlavor.values) {
      test(
        'QA override only unlocks a dev session: ${flavor.name}',
        () async {
          getIt.registerSingleton<AppConfig>(
            AppConfig(
              apiBaseUrl: 'https://example.test/api',
              supabaseUrl: '',
              socketUrl: '',
              flavor: flavor,
              appName: 'Bonde',
            ),
          );
          addTearDown(() => getIt.unregister<AppConfig>());
          await storeLiveSession();
          when(() => passcodes.hasPasscode()).thenAnswer((_) async => true);
          final live = build();
          await Future<void>.delayed(settle);
          final expectedUnlocked = flavor == AppFlavor.dev;
          expect(
            (live.state as SessionAuthenticated).passcodeUnlocked,
            expectedUnlocked,
          );
          live.lockPasscodeForInactivity();
          expect(
            (live.state as SessionAuthenticated).passcodeUnlocked,
            expectedUnlocked,
          );
          verify(() => passcodes.hasPasscode()).called(1);
          await live.onSessionExpired();
          expect(live.state, const SessionState.sessionExpired());
          await live.close();
        },
        skip: !const bool.fromEnvironment('BONDE_TEST_DISABLE_APP_LOCK'),
      );
    }
    test(
      'inactivity locks an authenticated session without discarding tokens or profile',
      () async {
        await storeLiveSession();
        when(() => passcodes.hasPasscode()).thenAnswer((_) async => true);
        final live = build();
        await Future<void>.delayed(settle);
        live.unlockPasscode();
        final before = live.state as SessionAuthenticated;
        final enrollmentRevision = live.enrollmentRevision;
        live.lockPasscodeForInactivity();
        expect(live.enrollmentRevision, greaterThan(enrollmentRevision));
        final locked = live.state as SessionAuthenticated;
        expect(locked.passcodeUnlocked, isFalse);
        expect(locked.isRestoredSession, isTrue);
        expect(locked.session.accessToken, before.session.accessToken);
        expect(locked.user, before.user);
        await live.close();
      },
    );

    test('unlockPasscode only touches a live authenticated session', () async {
      // A signed-out cubit has nothing to unlock, so this is a no-op rather
      // than a way to conjure an authenticated state.
      final loggedOut = build();
      await pumpEventQueue();
      loggedOut.unlockPasscode();
      expect(loggedOut.state, const SessionState.loggedOut());
      await loggedOut.close();

      await storeLiveSession();
      when(() => passcodes.hasPasscode()).thenAnswer((_) async => true);

      final live = build();
      await Future<void>.delayed(settle);
      live.unlockPasscode();

      expect((live.state as SessionAuthenticated).passcodeUnlocked, isTrue);
      await live.close();
    });

    test('setPasscodeSet records a known answer without a round trip', () async {
      await storeLiveSession();
      var calls = 0;
      when(() => passcodes.hasPasscode()).thenAnswer((_) async {
        calls++;
        return true;
      });

      final cubit = build();
      await Future<void>.delayed(settle);
      expect(calls, 1);

      // The server just answered on the setup screen; re-asking would stall the
      // redirect on an answer we already hold.
      cubit.setPasscodeSet(false);

      expect((cubit.state as SessionAuthenticated).passcodeSet, isFalse);
      expect(calls, 1);
      await cubit.close();
    });
  });

  group('logout and expiry', () {
    test('logout calls POST /auth/logout and clears storage', () async {
      await storeLiveSession();
      when(() => api.post<dynamic>(any())).thenAnswer(
        (_) async => Response<dynamic>(
          statusCode: 200,
          requestOptions: RequestOptions(path: Endpoints.authLogout),
          data: <String, dynamic>{'status': 'signed_out'},
        ),
      );

      final cubit = build();
      await Future<void>.delayed(settle);
      await cubit.logout();

      verify(() => api.post<dynamic>(Endpoints.authLogout)).called(1);
      expect(cubit.state, const SessionState.loggedOut());
      expect(await storage.readAccessToken(), isNull);
      await cubit.close();
    });

    test(
      'logout still clears the session when the revoke call fails',
      () async {
        // A failing revoke must never strand the user half signed out.
        await storeLiveSession();
        when(
          () => api.post<dynamic>(Endpoints.authLogout),
        ).thenThrow(_networkFailure(Endpoints.authLogout));

        final cubit = build();
        await Future<void>.delayed(settle);
        await cubit.logout();

        expect(cubit.state, const SessionState.loggedOut());
        expect(await storage.readAccessToken(), isNull);
        await cubit.close();
      },
    );

    test('onSessionExpired clears storage and emits sessionExpired', () async {
      final cubit = build();
      await pumpEventQueue();
      await cubit.onSessionExpired();

      expect(cubit.state, const SessionState.sessionExpired());
      expect(await storage.readAccessToken(), isNull);
      await cubit.close();
    });

    test('both drop the stashed auto-login password', () async {
      // pendingAutoLogin holds a plaintext password in a process-lifetime
      // static. It must never outlive the session.
      AppGlobals.pendingAutoLogin = (email: 'a@b.co', password: 'hunter2');

      final cubit = build();
      await pumpEventQueue();
      await cubit.onSessionExpired();

      expect(AppGlobals.pendingAutoLogin, isNull);
      await cubit.close();
    });
  });
}

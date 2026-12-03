import 'dart:async';

import 'package:bonde/core/config/app_config.dart';
import 'package:bonde/core/constants/endpoints.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/network/auth_interceptor.dart';
import 'package:bonde/core/network/token_refresh_interceptor.dart';
import 'package:bonde/core/storage/token_storage.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/mock_adapter.dart';

const AppConfig _config = AppConfig(
  apiBaseUrl: 'http://localhost:3001/api',
  supabaseUrl: '',
  socketUrl: '',
  flavor: AppFlavor.dev,
  appName: 'Bonde',
);

const Map<String, dynamic> _refreshBody = {
  'accessToken': 'new-access',
  'refreshToken': 'new-refresh',
  'expiresIn': 900,
};

class _FakeTokenStorage implements TokenStorage {
  _FakeTokenStorage({this.accessToken, this.refreshToken});

  String? accessToken;
  String? refreshToken;
  DateTime? expiry;
  int clearCount = 0;

  @override
  Future<String?> readAccessToken() async => accessToken;

  @override
  Future<String?> readRefreshToken() async => refreshToken;

  @override
  Future<DateTime?> readExpiry() async => expiry;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
    required DateTime expiry,
  }) async {
    this.accessToken = accessToken;
    this.refreshToken = refreshToken;
    this.expiry = expiry;
  }

  @override
  Future<void> clearAll() async {
    clearCount++;
    accessToken = null;
    refreshToken = null;
    expiry = null;
  }
}

/// Wires an intercepted [Dio] in front of a second, unintercepted [Dio] that
/// serves the refresh endpoint — the same split the app uses.
class _Harness {
  _Harness({required this.refreshStatus, required this.firstStatus});

  final int refreshStatus;
  final int firstStatus;

  int apiCalls = 0;
  int refreshCalls = 0;

  late final _FakeTokenStorage storage;
  late final MockAdapter apiAdapter;
  late final MockAdapter refreshAdapter;
  late final Dio api;

  /// Builds the harness. [storage] is seeded with a live session unless
  /// [withRefreshToken] is false.
  static _Harness build({
    int refreshStatus = 200,
    int firstStatus = 401,
    bool withRefreshToken = true,
    Future<void> Function()? onSessionExpired,
    Future<void> Function()? onTokensRefreshed,
  }) {
    final h = _Harness(refreshStatus: refreshStatus, firstStatus: firstStatus);
    h.storage = _FakeTokenStorage(
      accessToken: 'old-access',
      refreshToken: withRefreshToken ? 'old-refresh' : null,
    );

    h.apiAdapter = MockAdapter((options) {
      h.apiCalls++;
      return h.apiCalls == 1 && h.firstStatus != 200
          ? jsonResponse({'message': 'Unauthorized'}, statusCode: h.firstStatus)
          : jsonResponse({'path': options.path});
    });

    // The replay of the original request also goes through this Dio, so the
    // adapter must answer by path rather than returning tokens for everything.
    h.refreshAdapter = MockAdapter((options) {
      if (!options.path.endsWith('/auth/refresh')) {
        return jsonResponse({'path': options.path});
      }
      h.refreshCalls++;
      return refreshStatus == 200
          ? jsonResponse(_refreshBody)
          : jsonResponse({
              'message': 'Invalid refresh token',
            }, statusCode: refreshStatus);
    });

    // Deliberately has no interceptors, so a refresh can never recurse.
    final refreshDio = Dio(BaseOptions(baseUrl: _config.apiBaseUrl))
      ..httpClientAdapter = h.refreshAdapter;

    h.api = Dio(BaseOptions(baseUrl: _config.apiBaseUrl))
      ..httpClientAdapter = h.apiAdapter
      ..interceptors.add(
        TokenRefreshInterceptor(
          refreshDio: refreshDio,
          tokenStorage: h.storage,
          onSessionExpired: onSessionExpired,
          onTokensRefreshed: onTokensRefreshed,
        ),
      );

    return h;
  }
}

/// Captures the [DioException] a request is expected to throw.
Future<DioException> captureDioError(Future<Response<dynamic>> request) async {
  try {
    await request;
    fail('expected the request to throw a DioException');
  } on DioException catch (e) {
    return e;
  }
}

void main() {
  for (final body in <Map<String, dynamic>>[
    {
      'code': 'PASSCODE_INVALID',
      'message': ['Invalid passcode'],
    },
    {
      'code': 'PASSCODE_LOCKED',
      'message': ['Too many failed attempts. Passcode locked for 15 minutes'],
    },
    {
      'message': ['Invalid passcode'],
    },
    {
      'message': ['Current passcode is incorrect'],
    },
    {
      'message': [
        'Too many failed attempts. Passcode locked for 2 more minutes',
      ],
    },
  ]) {
    test(
      'passcode rejection is shown once without refreshing or signing out: $body',
      () async {
        final storage = _FakeTokenStorage(
          accessToken: 'access',
          refreshToken: 'refresh',
        );
        var attempts = 0, refreshes = 0, expired = 0;
        final refresh = Dio()
          ..httpClientAdapter = MockAdapter((options) {
            if (options.path.endsWith('/auth/refresh')) {
              refreshes++;
              return jsonResponse(_refreshBody);
            }
            attempts++;
            return jsonResponse(body, statusCode: 401);
          });
        final api = Dio()
          ..httpClientAdapter = MockAdapter((_) {
            attempts++;
            return jsonResponse(body, statusCode: 401);
          });
        api.interceptors.add(
          TokenRefreshInterceptor(
            refreshDio: refresh,
            tokenStorage: storage,
            onSessionExpired: () async => expired++,
          ),
        );
        addTearDown(() {
          api.close(force: true);
          refresh.close(force: true);
        });
        final error = await captureDioError(
          api.post<dynamic>('/billing/orders/test/confirm'),
        );
        expect(error.response?.data, body);
        expect(attempts, 1);
        expect(refreshes, 0);
        expect(expired, 0);
        expect(storage.clearCount, 0);
      },
    );
  }
  test(
    'a passcode rejection after an expired-token refresh preserves the new session',
    () async {
      final storage = _FakeTokenStorage(
        accessToken: 'old',
        refreshToken: 'refresh',
      );
      var expired = 0, refreshes = 0, validations = 0;
      final refresh = Dio()
        ..httpClientAdapter = MockAdapter((options) {
          if (options.path.endsWith('/auth/refresh')) {
            refreshes++;
            return jsonResponse(_refreshBody);
          }
          validations++;
          return jsonResponse({
            'code': 'PASSCODE_INVALID',
            'message': ['Invalid passcode'],
          }, statusCode: 401);
        });
      final api = Dio()
        ..httpClientAdapter = MockAdapter(
          (_) => jsonResponse({
            'message': ['Invalid bearer token'],
          }, statusCode: 401),
        );
      api.interceptors.add(
        TokenRefreshInterceptor(
          refreshDio: refresh,
          tokenStorage: storage,
          onSessionExpired: () async => expired++,
        ),
      );
      addTearDown(() {
        api.close(force: true);
        refresh.close(force: true);
      });
      await captureDioError(api.post<dynamic>('/billing/orders/test/confirm'));
      expect(refreshes, 1);
      expect(validations, 1);
      expect(expired, 0);
      expect(storage.clearCount, 0);
      expect(storage.accessToken, 'new-access');
    },
  );
  test('a 401 refreshes once, then replays the request successfully', () async {
    final h = _Harness.build();
    addTearDown(() => h.api.close(force: true));

    final response = await h.api.get<dynamic>('/profile');

    // The caller gets the replayed /profile body, not the refresh payload.
    expect(response.data, containsPair('path', '/profile'));
    expect(h.refreshCalls, 1, reason: 'exactly one refresh');
    expect(h.apiCalls, 1, reason: 'only the original attempt hits this Dio');
    expect(h.storage.accessToken, 'new-access');
    expect(h.storage.refreshToken, 'new-refresh');
  });

  test(
    'the replay is issued on the refresh Dio with the new Bearer token',
    () async {
      // The replay deliberately bypasses the intercepted Dio — reusing it would
      // re-run this interceptor and, on a second 401, recurse. The cost is that
      // the replay skips AuthInterceptor, so _retry must re-attach the header
      // itself. This test pins both halves of that trade-off.
      final h = _Harness.build();
      addTearDown(() => h.api.close(force: true));

      await h.api.get<dynamic>('/profile');

      final replay = h.refreshAdapter.requests.last;
      expect(replay.path, endsWith('/profile'));
      expect(replay.headers['Authorization'], 'Bearer new-access');
      expect(
        replay.headers['Authorization'],
        isNot(contains('old-access')),
        reason: 'replaying with the stale token would 401 again',
      );
    },
  );

  test('a rejected refresh wipes storage and reports session expiry', () async {
    var expired = 0;
    var refreshed = 0;
    final h = _Harness.build(
      refreshStatus: 401,
      onSessionExpired: () async => expired++,
      onTokensRefreshed: () async => refreshed++,
    );
    addTearDown(() => h.api.close(force: true));

    await expectLater(
      h.api.get<dynamic>('/profile'),
      throwsA(isA<DioException>()),
    );

    expect(expired, 1, reason: 'the session must be reported dead');
    expect(refreshed, 0, reason: 'no tokens were rotated');
    expect(h.storage.clearCount, 1, reason: 'storage must be wiped');
    expect(h.storage.accessToken, isNull);
    expect(h.storage.refreshToken, isNull);
  });

  test('a missing refresh token fails without calling the endpoint', () async {
    var expired = 0;
    final h = _Harness.build(
      withRefreshToken: false,
      onSessionExpired: () async => expired++,
    );
    addTearDown(() => h.api.close(force: true));

    await expectLater(
      h.api.get<dynamic>('/profile'),
      throwsA(isA<DioException>()),
    );

    expect(h.refreshCalls, 0, reason: 'there is nothing to refresh with');
    expect(expired, 1);
    expect(h.storage.clearCount, 1);
  });

  test('a 500 is passed through and never spends the refresh token', () async {
    final h = _Harness.build(firstStatus: 500);
    addTearDown(() => h.api.close(force: true));

    await expectLater(
      h.api.get<dynamic>('/profile'),
      throwsA(
        isA<DioException>().having(
          (e) => e.response?.statusCode,
          'status',
          500,
        ),
      ),
    );

    expect(
      h.refreshCalls,
      0,
      reason: 'a server error must not invalidate the session',
    );
    expect(h.storage.clearCount, 0);
  });

  test('a 401 from the refresh endpoint is not retried, so no loop', () async {
    // The loop protection is structural: the refresh Dio carries no
    // interceptors, so a failing refresh can never re-enter this interceptor.
    // Verified by deleting the `isRefreshCall` backstop in the interceptor —
    // this test still passes, because that guard is unreachable. Do not read it
    // as covering that branch; it covers the wiring.
    final h = _Harness.build(refreshStatus: 401);
    addTearDown(() => h.api.close(force: true));

    await expectLater(
      h.api.get<dynamic>('/profile'),
      throwsA(isA<DioException>()),
    );

    expect(
      h.refreshCalls,
      1,
      reason: 'a failing refresh must not trigger another refresh',
    );
    expect(h.apiCalls, 1, reason: 'and must not re-issue the original call');
  });

  test('onTokensRefreshed fires after the new tokens are persisted', () async {
    var refreshed = 0;
    final h = _Harness.build(onTokensRefreshed: () async => refreshed++);
    addTearDown(() => h.api.close(force: true));

    await h.api.get<dynamic>('/profile');

    expect(refreshed, 1);
    expect(h.storage.accessToken, 'new-access');
  });

  test('expiry is computed from expiresIn', () async {
    final h = _Harness.build();
    addTearDown(() => h.api.close(force: true));

    final before = DateTime.now();
    await h.api.get<dynamic>('/profile');

    final expiry = h.storage.expiry!;
    // Wide bounds to survive clock jitter, but tight enough to catch a
    // wrong unit (e.g. milliseconds) or a missing offset.
    expect(expiry.difference(before).inSeconds, inInclusiveRange(880, 920));
  });

  test('concurrent expired requests share the rotated token', () async {
    final h = _Harness.build();
    addTearDown(() => h.api.close(force: true));
    h.api.httpClientAdapter = MockAdapter(
      (_) => jsonResponse({'message': 'Expired'}, statusCode: 401),
    );
    h.api.interceptors.insert(0, AuthInterceptor(h.storage));
    await Future.wait([
      h.api.get<dynamic>('/profile'),
      h.api.get<dynamic>('/wallet'),
    ]);
    expect(h.refreshCalls, 1);
    expect(h.storage.clearCount, 0);
  });

  test('a refresh service outage keeps the stored session for retry', () async {
    final h = _Harness.build(refreshStatus: 503);
    addTearDown(() => h.api.close(force: true));
    await captureDioError(h.api.get<dynamic>('/profile'));
    expect(h.storage.accessToken, 'old-access');
    expect(h.storage.clearCount, 0);
  });

  test(
    'incorrect login credentials never rotate or clear a stored session',
    () async {
      final h = _Harness.build();
      addTearDown(() => h.api.close(force: true));
      await captureDioError(h.api.post<dynamic>(Endpoints.authLogin));
      expect(h.refreshCalls, 0);
      expect(h.storage.clearCount, 0);
    },
  );

  test(
    'an independent replay failure does not clear freshly rotated tokens',
    () async {
      final storage = _FakeTokenStorage(
        accessToken: 'old',
        refreshToken: 'refresh',
      );
      final refresh = Dio(BaseOptions(baseUrl: _config.apiBaseUrl))
        ..httpClientAdapter = MockAdapter(
          (options) => options.path == Endpoints.authRefresh
              ? jsonResponse(_refreshBody)
              : jsonResponse({'message': 'Temporary outage'}, statusCode: 503),
        );
      final api = Dio(BaseOptions(baseUrl: _config.apiBaseUrl))
        ..httpClientAdapter = MockAdapter(
          (_) => jsonResponse({}, statusCode: 401),
        )
        ..interceptors.add(
          TokenRefreshInterceptor(refreshDio: refresh, tokenStorage: storage),
        );
      addTearDown(() {
        api.close(force: true);
        refresh.close(force: true);
      });
      final error = await captureDioError(api.get<dynamic>('/profile'));
      expect(error.response?.statusCode, 503);
      expect(storage.accessToken, 'new-access');
      expect(storage.clearCount, 0);
    },
  );

  test(
    'logout during refresh cannot restore the previous session tokens',
    () async {
      final storage = _FakeTokenStorage(
        accessToken: 'old',
        refreshToken: 'refresh',
      );
      final held = Completer<void>();
      final refresh = Dio(BaseOptions(baseUrl: _config.apiBaseUrl))
        ..httpClientAdapter = MockAdapter((_) => jsonResponse(_refreshBody));
      refresh.interceptors.add(
        InterceptorsWrapper(
          onResponse: (response, handler) async {
            await held.future;
            handler.next(response);
          },
        ),
      );
      final api = Dio(BaseOptions(baseUrl: _config.apiBaseUrl))
        ..httpClientAdapter = MockAdapter(
          (_) => jsonResponse({}, statusCode: 401),
        )
        ..interceptors.add(
          TokenRefreshInterceptor(refreshDio: refresh, tokenStorage: storage),
        );
      addTearDown(() {
        api.close(force: true);
        refresh.close(force: true);
      });
      final request = captureDioError(api.get<dynamic>('/profile'));
      await pumpEventQueue();
      await storage.clearAll();
      held.complete();
      await request;
      expect(storage.accessToken, isNull);
      expect(storage.refreshToken, isNull);
    },
  );

  group('the original failure survives a dead refresh', () {
    // Regression: the interceptor used to propagate the *refresh* error instead
    // of the request's own. With no refresh token nothing is ever sent, so what
    // reached the caller was a locally-thrown DioException with a null response
    // — which collapsed to FailureKind.unknown and threw away the server's
    // status and message. A sign-in with a wrong password reported a bare
    // "unknown" instead of "Invalid email or password".
    test('a rejected sign-in keeps the server 401 and its message', () async {
      final h = _Harness.build(withRefreshToken: false);
      addTearDown(() => h.api.close(force: true));

      final error = await captureDioError(
        h.api.post<dynamic>(Endpoints.authLogin, data: const {}),
      );

      expect(error.response?.statusCode, 401);
      expect(error.type, DioExceptionType.badResponse);
      expect(
        mapDioError(error).message,
        'Unauthorized',
        reason: "the server's message must reach the UI, not a generic default",
      );
      expect(mapDioError(error).kind, FailureKind.unauthorized);
    });

    test(
      'a rejected refresh still reports the original 401, not the refresh 401',
      () async {
        // Both endpoints answer 401 here, but they are different failures: the
        // caller's request was rejected, and the refresh is an internal recovery
        // attempt. The caller's request is the one worth reporting.
        final h = _Harness.build(refreshStatus: 401);
        addTearDown(() => h.api.close(force: true));

        final error = await captureDioError(h.api.get<dynamic>('/profile'));

        expect(error.response?.statusCode, 401);
        expect(
          mapDioError(error).message,
          'Unauthorized',
          reason: "must be the original request's body, not the refresh's",
        );
      },
    );

    test('the recovery side effects are unchanged', () async {
      // The fix is only about which error propagates — a dead session must
      // still be wiped and reported, otherwise the app would sit on a token
      // that can never be refreshed.
      var expired = 0;
      final h = _Harness.build(
        withRefreshToken: false,
        onSessionExpired: () async => expired++,
      );
      addTearDown(() => h.api.close(force: true));

      await captureDioError(h.api.get<dynamic>('/profile'));

      expect(expired, 1);
      expect(h.storage.clearCount, 1);
      expect(h.storage.accessToken, isNull);
      expect(h.storage.refreshToken, isNull);
    });
  });
}

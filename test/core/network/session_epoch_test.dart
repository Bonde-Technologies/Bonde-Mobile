import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:bonde/core/config/app_config.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/network/auth_interceptor.dart';
import 'package:bonde/core/network/dio_provider.dart';
import 'package:bonde/core/network/token_refresh_interceptor.dart';
import 'package:bonde/core/storage/token_storage.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class Tokens implements TokenStorage {
  String? access = 'old-access', refresh = 'old-refresh';
  int saves = 0, clears = 0;
  Completer<String?>? readGate;
  Completer<void>? clearGate;
  final clearStarted = Completer<void>();
  final readStarted = Completer<void>();
  @override
  Future<String?> readAccessToken() async {
    if (!readStarted.isCompleted) readStarted.complete();
    return readGate == null ? access : await readGate!.future;
  }

  @override
  Future<String?> readRefreshToken() async => refresh;
  @override
  Future<DateTime?> readExpiry() async => DateTime(2030);
  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
    required DateTime expiry,
  }) async {
    saves++;
    access = accessToken;
    refresh = refreshToken;
  }

  @override
  Future<void> clearAll() async {
    clears++;
    access = null;
    refresh = null;
    if (!clearStarted.isCompleted) clearStarted.complete();
    await clearGate?.future;
  }
}

class Adapter implements HttpClientAdapter {
  Adapter(this.reply);
  final FutureOr<ResponseBody> Function(RequestOptions) reply;
  final requests = <RequestOptions>[];
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return await reply(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody json(Object value, {int status = 200}) => ResponseBody.fromString(
  jsonEncode(value),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);
void main() {
  for (final failedRefresh in [true, false]) {
    test(
      'replacement during secure cleanup cannot expire next session (refresh=$failedRefresh)',
      () async {
        var epoch = 1, expired = 0;
        final tokens = Tokens()..clearGate = Completer<void>();
        final api = Adapter((_) => json({}, status: 401));
        final bare = Dio(BaseOptions(baseUrl: 'https://example.test'))
          ..httpClientAdapter = Adapter(
            (o) => o.path.endsWith('/auth/refresh') && !failedRefresh
                ? json({
                    'accessToken': 'rotated',
                    'refreshToken': 'rotated-refresh',
                  })
                : json({}, status: 401),
          );
        final dio = Dio()
          ..httpClientAdapter = api
          ..interceptors.add(AuthInterceptor(tokens, sessionEpoch: () => epoch))
          ..interceptors.add(
            TokenRefreshInterceptor(
              refreshDio: bare,
              tokenStorage: tokens,
              sessionEpoch: () => epoch,
              onSessionExpired: () async {
                expired++;
              },
            ),
          );
        addTearDown(() => dio.close(force: true));
        addTearDown(() => bare.close(force: true));
        final result = expectLater(
          dio.get<dynamic>('https://example.test/owned'),
          throwsA(
            isA<DioException>().having(
              (e) => e.type,
              'type',
              DioExceptionType.cancel,
            ),
          ),
        );
        await tokens.clearStarted.future;
        epoch++;
        tokens.access = 'replacement-access';
        tokens.clearGate!.complete();
        await result;
        expect(expired, 0);
        expect(tokens.access, 'replacement-access');
      },
    );
  }

  test(
    'API gateway captures the session before Dio schedules interceptors',
    () async {
      var epoch = 1;
      final tokens = Tokens();
      final provider = DioProvider(
        config: const AppConfig(
          apiBaseUrl: 'https://example.test',
          supabaseUrl: '',
          socketUrl: '',
          flavor: AppFlavor.dev,
          appName: 'Bonde',
        ),
        tokenStorage: tokens,
      )..sessionEpoch = () => epoch;
      final adapter = Adapter((_) => json({}));
      provider.apiDio.httpClientAdapter = adapter;
      addTearDown(() => provider.apiDio.close(force: true));
      final pending = ApiClient(provider).post<dynamic>('/owned');
      epoch++;
      await expectLater(
        pending,
        throwsA(
          isA<ApiFailure>().having(
            (e) => e.kind,
            'kind',
            FailureKind.cancelled,
          ),
        ),
      );
      expect(adapter.requests, isEmpty);
    },
  );

  test('account change during bearer read cannot send a request', () async {
    var epoch = 1;
    final tokens = Tokens()..readGate = Completer<String?>();
    final adapter = Adapter((_) => json({}));
    final dio = Dio()
      ..httpClientAdapter = adapter
      ..interceptors.add(AuthInterceptor(tokens, sessionEpoch: () => epoch));
    addTearDown(() => dio.close(force: true));
    final result = expectLater(
      dio.post<dynamic>('https://example.test/owned'),
      throwsA(
        isA<DioException>().having(
          (e) => e.type,
          'type',
          DioExceptionType.cancel,
        ),
      ),
    );
    await tokens.readStarted.future;
    epoch++;
    tokens.readGate!.complete('replacement-access');
    await result;
    expect(adapter.requests, isEmpty);
  });
  test('old 401 cannot replay an operation using another account', () async {
    var epoch = 1;
    final tokens = Tokens();
    final gate = Completer<void>();
    final api = Adapter((_) async {
      await gate.future;
      return json({}, status: 401);
    });
    final refresh = Adapter((_) => json({}));
    final bare = Dio()..httpClientAdapter = refresh;
    final dio = Dio()
      ..httpClientAdapter = api
      ..interceptors.add(AuthInterceptor(tokens, sessionEpoch: () => epoch))
      ..interceptors.add(
        TokenRefreshInterceptor(
          refreshDio: bare,
          tokenStorage: tokens,
          sessionEpoch: () => epoch,
        ),
      );
    addTearDown(() => dio.close(force: true));
    addTearDown(() => bare.close(force: true));
    final result = expectLater(
      dio.post<dynamic>(
        'https://example.test/owned',
        data: {'example': 'intent'},
      ),
      throwsA(
        isA<DioException>().having(
          (e) => e.type,
          'type',
          DioExceptionType.cancel,
        ),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 10));
    epoch++;
    tokens.access = 'replacement-access';
    gate.complete();
    await result;
    expect(refresh.requests, isEmpty);
    expect(tokens.clears, 0);
  });
  for (final status in [200, 401]) {
    test(
      'late refresh $status cannot replace or expire the next session',
      () async {
        var epoch = 1;
        var expired = 0, refreshed = 0;
        final tokens = Tokens();
        final started = Completer<void>(), gate = Completer<void>();
        final api = Adapter((_) => json({}, status: 401));
        final refresh = Adapter((_) async {
          started.complete();
          await gate.future;
          return json({
            'accessToken': 'stale-rotation',
            'refreshToken': 'stale-refresh',
          }, status: status);
        });
        final bare = Dio()..httpClientAdapter = refresh;
        final dio = Dio()
          ..httpClientAdapter = api
          ..interceptors.add(AuthInterceptor(tokens, sessionEpoch: () => epoch))
          ..interceptors.add(
            TokenRefreshInterceptor(
              refreshDio: bare,
              tokenStorage: tokens,
              sessionEpoch: () => epoch,
              onSessionExpired: () async {
                expired++;
              },
              onTokensRefreshed: () async {
                refreshed++;
              },
            ),
          );
        addTearDown(() => dio.close(force: true));
        addTearDown(() => bare.close(force: true));
        final result = expectLater(
          dio.get<dynamic>('https://example.test/owned'),
          throwsA(
            isA<DioException>().having(
              (e) => e.type,
              'type',
              DioExceptionType.cancel,
            ),
          ),
        );
        await started.future;
        epoch++;
        tokens.access = 'replacement-access';
        gate.complete();
        await result;
        expect(tokens.access, 'replacement-access');
        expect(tokens.saves, 0);
        expect(tokens.clears, 0);
        expect(expired, 0);
        expect(refreshed, 0);
        expect(refresh.requests.length, 1);
      },
    );
  }
  test(
    'a retry rejected after replacement cannot expire the new session',
    () async {
      var epoch = 1;
      var expired = 0;
      final tokens = Tokens();
      final started = Completer<void>(), gate = Completer<void>();
      final api = Adapter((_) => json({}, status: 401));
      final refresh = Adapter((o) async {
        if (o.path.endsWith('/auth/refresh')) {
          return json({
            'accessToken': 'rotated',
            'refreshToken': 'rotated-refresh',
          });
        }
        started.complete();
        await gate.future;
        return json({}, status: 401);
      });
      final bare = Dio(BaseOptions(baseUrl: 'https://example.test'))
        ..httpClientAdapter = refresh;
      final dio = Dio()
        ..httpClientAdapter = api
        ..interceptors.add(AuthInterceptor(tokens, sessionEpoch: () => epoch))
        ..interceptors.add(
          TokenRefreshInterceptor(
            refreshDio: bare,
            tokenStorage: tokens,
            sessionEpoch: () => epoch,
            onSessionExpired: () async {
              expired++;
            },
          ),
        );
      addTearDown(() => dio.close(force: true));
      addTearDown(() => bare.close(force: true));
      final result = expectLater(
        dio.get<dynamic>('https://example.test/owned'),
        throwsA(
          isA<DioException>().having(
            (e) => e.type,
            'type',
            DioExceptionType.cancel,
          ),
        ),
      );
      await started.future;
      epoch++;
      tokens.access = 'replacement-access';
      gate.complete();
      await result;
      expect(tokens.clears, 0);
      expect(expired, 0);
    },
  );
}

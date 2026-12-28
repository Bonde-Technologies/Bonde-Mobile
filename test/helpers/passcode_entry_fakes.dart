import 'dart:async';

import 'package:bonde/core/config/app_config.dart';
import 'package:bonde/core/models/session_state.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/network/dio_provider.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/storage/token_storage.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:dio/dio.dart';
import 'package:mocktail/mocktail.dart';

class EntryTokens implements TokenStorage {
  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
    required DateTime expiry,
  }) async {}
  @override
  Future<String?> readAccessToken() async => null;
  @override
  Future<String?> readRefreshToken() async => null;
  @override
  Future<DateTime?> readExpiry() async => null;
  @override
  Future<void> clearAll() async {}
}

class EntryApi extends ApiClient {
  EntryApi()
    : super(
        DioProvider(
          config: const AppConfig(
            apiBaseUrl: 'https://example.test/api',
            supabaseUrl: '',
            socketUrl: '',
            flavor: AppFlavor.dev,
            appName: 'Bonde',
          ),
          tokenStorage: EntryTokens(),
        ),
      );
  final bodies = <Object?>[];
  final paths = <String>[];
  Object? error;
  Object? result = const <String, dynamic>{'valid': true};
  Completer<void>? gate;
  CancelToken? lastCancel;
  @override
  Future<Response<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
    bool showProcessing = true,
  }) async {
    paths.add(path);
    bodies.add(data);
    lastCancel = cancelToken;
    await gate?.future;
    if (error != null) throw error!;
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
      data: result as T?,
    );
  }
}

class EntryBiometrics
    implements
        BiometricService,
        DetailedBiometricService,
        BiometricPromptService {
  bool enabled = true, available = true, failPreference = false;
  int checks = 0, reads = 0, stops = 0;
  BiometricIssue? issue;
  final replies = <Completer<BiometricOutcome>>[];
  Completer<BiometricCapability>? capabilityGate;
  @override
  Future<bool> isBiometricEnabled() async {
    reads++;
    if (failPreference) throw StateError('Storage unavailable');
    return enabled;
  }

  @override
  Future<bool> isBiometricAvailable() async => available;
  @override
  Future<void> setBiometricEnabled(bool value) async {
    enabled = value;
  }

  @override
  Future<BiometricCapability> checkCapability() async {
    checks++;
    return capabilityGate?.future ??
        Future.value(
          available
              ? const BiometricCapability(
                  modalities: {BiometricModality.device},
                )
              : const BiometricCapability(issue: BiometricIssue.notReady),
        );
  }

  @override
  Future<bool> authenticate({required String reason}) async =>
      (await verify(reason: reason)).succeeded;
  @override
  Future<BiometricOutcome> verify({required String reason}) {
    final reply = Completer<BiometricOutcome>();
    replies.add(reply);
    return reply.future;
  }

  @override
  BiometricPrompt beginPrompt({required String reason}) => BiometricPrompt(
    operation: () => verify(reason: reason),
    onCancel: () async {
      stops++;
    },
  );
  void complete([BiometricIssue? issue]) => replies.last.complete(
    issue == null
        ? const BiometricOutcome.success()
        : BiometricOutcome.failure(issue),
  );
  void finish() {
    for (final r in replies) {
      if (!r.isCompleted) {
        r.complete(const BiometricOutcome.failure(BiometricIssue.canceled));
      }
    }
  }
}

class EntrySessionMock extends Mock implements SessionCubit {}

class EntrySession {
  EntrySession({bool unlocked = false, String id = 'entry-test'}) {
    state = ready(unlocked: unlocked, id: id);
    when(() => cubit.state).thenAnswer((_) => state);
    when(() => cubit.stream).thenAnswer((_) => events.stream);
    when(() => cubit.enrollmentRevision).thenAnswer((_) => revision);
    when(() => cubit.isClosed).thenReturn(false);
    when(cubit.unlockPasscode).thenAnswer((_) {
      unlocks++;
      state = (state as SessionAuthenticated).copyWith(passcodeUnlocked: true);
      events.add(state);
    });
  }
  static SessionState ready({
    bool unlocked = false,
    String id = 'entry-test',
  }) => SessionState.authenticated(
    session: AuthSessionData(
      accessToken: 'dummy',
      refreshToken: 'dummy',
      expiry: DateTime(2030),
    ),
    user: AuthUserData(
      id: id,
      email: 'dummy@example.test',
      isEmailVerified: true,
      isPhoneVerified: true,
    ),
    passcodeSet: true,
    passcodeUnlocked: unlocked,
    isRestoredSession: true,
  );
  final cubit = EntrySessionMock();
  final events = StreamController<SessionState>.broadcast(sync: true);
  late SessionState state;
  int revision = 1, unlocks = 0;
  void replace({String id = 'entry-test'}) {
    revision++;
    state = ready(id: id);
    events.add(state);
  }

  Future<void> close() => events.close();
}

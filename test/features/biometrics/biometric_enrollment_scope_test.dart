import 'dart:async';

import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/models/session_state.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/biometric_enrollment_recovery.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/storage/token_storage.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/biometrics/presentation/biometric_enrollment_scope.dart';
import 'package:bonde/features/biometrics/presentation/biometric_recovery_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/services/biometric_enrollment_recovery_test.dart'
    show RecoveryService, RecoveryApi;

class TestSession extends Mock implements SessionCubit {}

SessionState ready({String id = 'account-a', bool unlocked = true}) =>
    SessionState.authenticated(
      session: AuthSessionData(
        accessToken: 'dummy',
        refreshToken: 'dummy',
        expiry: DateTime(2030),
      ),
      user: AuthUserData(id: id, email: 'dummy@example.test'),
      passcodeSet: true,
      passcodeUnlocked: unlocked,
      isRestoredSession: true,
    );
void main() {
  late TestSession session;
  late SessionState state;
  late int revision;
  late StreamController<SessionState> stream;
  late RecoveryService service;
  late RecoveryApi api;
  const storage = FlutterSecureStorage();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    session = TestSession();
    state = ready();
    revision = 1;
    stream = StreamController<SessionState>.broadcast(sync: true);
    when(() => session.state).thenAnswer((_) => state);
    when(() => session.stream).thenAnswer((_) => stream.stream);
    when(() => session.enrollmentRevision).thenAnswer((_) => revision);
    when(() => session.isClosed).thenReturn(false);
    service = RecoveryService();
    api = RecoveryApi();
    getIt.registerSingleton<FlutterSecureStorage>(storage);
    getIt.registerSingleton<BiometricService>(service);
    getIt.registerSingleton<ApiClient>(api);
  });
  tearDown(() async {
    await stream.close();
    await getIt.reset();
  });
  Future<BiometricEnrollmentRecovery> scoped(WidgetTester t) async {
    late BiometricEnrollmentRecovery result;
    await t.pumpWidget(
      BlocProvider<SessionCubit>.value(
        value: session,
        child: MaterialApp(
          home: Builder(
            builder: (context) {
              result = enrollmentFor(context, service, api);
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    return result;
  }

  for (final change in ['account', 'lock', 'same-account-login']) {
    testWidgets('native success cannot acquire a new lease after $change', (
      t,
    ) async {
      final r = await scoped(t);
      if (change == 'account') {
        state = ready(id: 'account-b');
      } else {
        revision++;
        state = ready();
      }
      stream.add(state);
      await expectLater(
        r.enable(const BiometricOutcome.success()),
        throwsA(isA<BiometricEnrollmentException>()),
      );
      expect(api.payloads, isEmpty);
      expect(service.writes, 0);
    });
  }
  testWidgets('locked session cannot consume a durable acknowledged record', (
    t,
  ) async {
    await storage.write(
      key: SecureBiometricEnrollmentStore.key,
      value: const BiometricEnrollmentPending(
        accountId: 'account-a',
        deviceId: 'installation',
        enabled: true,
        reported: true,
      ).encode(),
    );
    state = ready(unlocked: false);
    final r = await scoped(t);
    expect(await r.pending(), isNull);
    await expectLater(
      r.enable(const BiometricOutcome.success()),
      throwsA(isA<BiometricEnrollmentException>()),
    );
    expect(service.writes, 0);
  });
  testWidgets(
    'startup banner waits for unlock; explicit review navigates without replaying enrollment',
    (t) async {
      await storage.write(
        key: SecureBiometricEnrollmentStore.key,
        value: const BiometricEnrollmentPending(
          accountId: 'account-a',
          deviceId: 'installation',
          enabled: true,
          reported: true,
        ).encode(),
      );
      state = ready(unlocked: false);
      final router = GoRouter(
        initialLocation: AppRoutes.home,
        routes: [
          GoRoute(
            path: AppRoutes.home,
            builder: (_, _) => const Scaffold(body: Text('HOME')),
          ),
          GoRoute(
            path: AppRoutes.biometrics,
            builder: (_, _) => const Scaffold(body: Text('RESUME TARGET')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await t.pumpWidget(
        BlocProvider<SessionCubit>.value(
          value: session,
          child: MaterialApp.router(
            theme: BondeTheme.dark(),
            routerConfig: router,
            builder: (_, child) => BiometricRecoveryBanner(
              session: session,
              router: router,
              child: child!,
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Review Setup'), findsNothing);
      state = ready();
      stream.add(state);
      await t.pumpAndSettle();
      expect(find.text('Review Setup'), findsOneWidget);
      expect(service.writes, 0);
      expect(api.payloads, isEmpty);
      await t.tap(find.text('Review Setup'));
      await t.pumpAndSettle();
      expect(find.text('RESUME TARGET'), findsOneWidget);
      expect(find.text('Review Setup'), findsNothing);
      expect(service.writes, 0);
      expect(api.payloads, isEmpty);
    },
  );
  test(
    'logout removes recovery record and biometric preference from secure storage',
    () async {
      await storage.write(
        key: SecureBiometricEnrollmentStore.key,
        value: 'pending',
      );
      await storage.write(key: 'biometric.enabled', value: 'true');
      await SecureTokenStorage(storage).clearAll();
      expect(
        await storage.read(key: SecureBiometricEnrollmentStore.key),
        isNull,
      );
      expect(await service.isBiometricEnabled(), isFalse);
      expect(await storage.read(key: 'biometric.enabled'), isNull);
    },
  );
}

import 'dart:async';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/services/profile_preferences.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_processing_overlay.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/profile/presentation/security_screens.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../helpers/asset_mock.dart';
import '../../helpers/biometric_enrollment_fakes.dart';
import '../../helpers/finance_owner_fixture.dart';
import '../../helpers/passcode_entry_fakes.dart';
import '../../helpers/set_design_size.dart';

class _Api extends Mock implements ApiClient {}

class _Biometrics extends Mock implements BiometricService {}

void main() {
  late _Api api;
  late _Biometrics biometrics;
  var enabled = false;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await ProfilePreferences.instance.bind(null);
    await ProfilePreferences.instance.bind('security-test');
    enabled = false;
    api = _Api();
    biometrics = _Biometrics();
    getIt.registerSingleton<ApiClient>(api);
    getIt.registerSingleton<BiometricService>(biometrics);
    when(() => api.get<dynamic>('/profile/preferences')).thenAnswer(
      (_) async => Response<dynamic>(
        requestOptions: RequestOptions(),
        data: {'autoLockSeconds': 60},
      ),
    );
    when(
      () => api.post<dynamic>(
        '/biometric-devices/local',
        data: any(named: 'data'),
        cancelToken: any(named: 'cancelToken'),
      ),
    ).thenAnswer(
      (_) async => Response<dynamic>(
        requestOptions: RequestOptions(),
        data: <String, dynamic>{},
      ),
    );
    when(biometrics.isBiometricEnabled).thenAnswer((_) async => enabled);
    when(biometrics.isBiometricAvailable).thenAnswer((_) async => true);
    when(
      () => biometrics.authenticate(reason: any(named: 'reason')),
    ).thenAnswer((_) async => true);
    when(() => biometrics.setBiometricEnabled(any())).thenAnswer((call) async {
      enabled = call.positionalArguments.first as bool;
    });
  });
  tearDown(() async {
    await getIt.reset();
    await ProfilePreferences.instance.bind(null);
  });

  Future<void> pump(WidgetTester tester, [Widget? screen]) async {
    setDesignSize(tester);
    mockImageAssets(tester);
    await tester.pumpWidget(
      ownedFinance(
        MaterialApp(
          theme: BondeTheme.dark(),
          builder: (_, child) => BondeProcessingOverlay(child: child!),
          home:
              screen ??
              SecurityScreen(enrollment: testEnrollment(biometrics, api)),
        ),
        id: 'owner',
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('missing session records still explain the current device', (
    tester,
  ) async {
    when(() => api.get<dynamic>('/auth/sessions')).thenAnswer(
      (_) async => Response<dynamic>(
        requestOptions: RequestOptions(),
        data: {'sessions': <Map<String, dynamic>>[]},
      ),
    );
    await pump(tester, const SessionsScreen());
    expect(find.text('Current device'), findsOneWidget);
    expect(
      find.text('You’re signed in here. Device details are unavailable.'),
      findsOneWidget,
    );
    expect(find.text('No other signed-in devices'), findsOneWidget);
  });

  testWidgets(
    'unavailable biometrics explain device enrollment without changing preferences',
    (tester) async {
      when(biometrics.isBiometricAvailable).thenAnswer((_) async => false);
      await pump(tester);
      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Add Face ID or a fingerprint'),
        findsOneWidget,
      );
      verifyNever(() => biometrics.setBiometricEnabled(any()));
    },
  );

  testWidgets('cancelled biometric prompt leaves the switch unchanged', (
    tester,
  ) async {
    when(
      () => biometrics.authenticate(reason: any(named: 'reason')),
    ).thenAnswer((_) async => false);
    await pump(tester);
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Your setting has not changed'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch).first).value, isFalse);
    verifyNever(() => biometrics.setBiometricEnabled(any()));
  });

  testWidgets(
    'native confirmation shows overlay and updates access only after success',
    (tester) async {
      final authentication = Completer<bool>();
      when(
        () => biometrics.authenticate(reason: any(named: 'reason')),
      ).thenAnswer((_) => authentication.future);
      await pump(tester);
      await tester.tap(find.byType(Switch).first);
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      verifyNever(() => biometrics.setBiometricEnabled(any()));
      authentication.complete(true);
      await tester.pumpAndSettle();
      expect(tester.widget<Switch>(find.byType(Switch).first).value, isTrue);
      verify(() => biometrics.setBiometricEnabled(true)).called(1);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    },
  );

  testWidgets('failed auto-lock save keeps the picker open for retry', (
    tester,
  ) async {
    when(
      () =>
          api.patch<dynamic>('/profile/preferences', data: any(named: 'data')),
    ).thenThrow(
      const ApiFailure(kind: FailureKind.network, message: 'Connection lost'),
    );
    await pump(tester);
    await tester.tap(find.text('Auto-lock'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('30 seconds'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.text('Connection lost'), findsOneWidget);
    expect(ProfilePreferences.instance.value['autoLockSeconds'], isNull);
  });

  testWidgets('password recovery explains sign-out and can be cancelled', (
    tester,
  ) async {
    await pump(tester, const PasswordScreen());
    await tester.tap(find.text('Forgot current password?'));
    await tester.pumpAndSettle();
    expect(find.text('Reset your password?'), findsOneWidget);
    expect(
      find.textContaining('signed out to verify your email'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Current password'), findsOneWidget);
  });

  testWidgets(
    'biometric approvals require an enrolled device before authentication',
    (tester) async {
      when(biometrics.isBiometricAvailable).thenAnswer((_) async => false);
      await pump(tester);
      final approvals = find.byType(Switch).last;
      await tester.ensureVisible(approvals);
      await tester.tap(approvals);
      await tester.pumpAndSettle();
      expect(
        ProfilePreferences.instance.value['biometricApprovals'],
        isNot(true),
      );
      verifyNever(() => biometrics.authenticate(reason: any(named: 'reason')));
      expect(
        find.textContaining('Add Face ID or a fingerprint'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'confirmed password recovery signs out and opens the email reset flow',
    (tester) async {
      final fixture = EntrySession(unlocked: true, id: 'owner');
      addTearDown(fixture.close);
      final session = fixture.cubit;
      when(() => session.stream).thenAnswer((_) => const Stream.empty());
      when(session.logout).thenAnswer((_) async {});
      final router = GoRouter(
        initialLocation: '/password',
        routes: [
          GoRoute(path: '/password', builder: (_, _) => const PasswordScreen()),
          GoRoute(
            path: '/forgot-password',
            builder: (_, _) => const Scaffold(body: Text('Recovery email')),
          ),
        ],
      );
      addTearDown(router.dispose);
      setDesignSize(tester);
      mockImageAssets(tester);
      await tester.pumpWidget(
        BlocProvider<SessionCubit>.value(
          value: session,
          child: MaterialApp.router(
            theme: BondeTheme.dark(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Forgot current password?'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      verify(session.logout).called(1);
      expect(find.text('Recovery email'), findsOneWidget);
    },
  );
}

import 'package:bonde/core/config/app_config.dart';
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/models/session_state.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/network/dio_provider.dart';
import 'package:bonde/core/router/app_router.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/storage/token_storage.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

import '../../helpers/asset_mock.dart';
import '../../helpers/set_design_size.dart';

class _FakeTokenStorage implements TokenStorage {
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

class _StubApiClient extends ApiClient {
  _StubApiClient()
    : super(
        DioProvider(
          config: const AppConfig(
            apiBaseUrl: 'http://localhost:3001/api',
            supabaseUrl: '',
            socketUrl: '',
            flavor: AppFlavor.dev,
            appName: 'Bonde',
          ),
          tokenStorage: _FakeTokenStorage(),
        ),
      );
}

/// Exposes `emit` so a test can place the cubit in a specific state without
/// driving a real login. The router reads `state` synchronously at
/// redirect-time, so no network round trip is needed.
class _ControllableSessionCubit extends SessionCubit {
  _ControllableSessionCubit()
    : super(tokenStorage: _FakeTokenStorage(), apiClient: _StubApiClient());

  void forceState(SessionState next) => emit(next);
}

SessionState _authenticated({
  bool phoneVerified = true,
  bool biometricEnabled = true,
  bool passcodeSet = true,
}) => SessionState.authenticated(
  session: AuthSessionData(
    accessToken: 'access',
    refreshToken: 'refresh',
    expiry: DateTime.now().add(const Duration(hours: 1)),
  ),
  user: AuthUserData(
    id: 'u-1',
    email: 'amina@bonde.app',
    isPhoneVerified: phoneVerified,
    isBiometricEnabled: biometricEnabled,
    isPasscodeSet: passcodeSet,
  ),
);

void main() {
  setUpAll(() async {
    await dotenv.load();
    configureDependencies();
    final di = GetIt.instance;
    di.allowReassignment = true;
    di.registerLazySingleton<TokenStorage>(_FakeTokenStorage.new);
  });

  setUp(() {
    // The redirect consults these skip flags; the onboarding-gate tests depend
    // on them starting clear.
    AppGlobals.phoneVerificationSkipped = false;
    AppGlobals.biometricsSkipped = false;
  });

  /// Pumps the real router from [from] with the cubit pre-loaded to [state],
  /// and returns the location the gate settled on.
  Future<String> resolve(
    WidgetTester tester,
    SessionState state,
    String from,
  ) async {
    setDesignSize(tester);
    mockImageAssets(tester);

    final cubit = _ControllableSessionCubit();
    addTearDown(cubit.close);
    // The constructor starts a restore against empty storage. That restore
    // emits asynchronously and would land *after* a forced state, silently
    // reverting the test to loggedOut — so drain it first, then force.
    await tester.pump();
    cubit.forceState(state);
    // Guards against that race reappearing as a confusing redirect failure.
    expect(cubit.state, state, reason: 'the forced state did not stick');

    final router = createRouter(cubit);
    addTearDown(router.dispose);
    router.go(from);
    // BondeApp normally supplies this provider; the real screens read it, so
    // the gate tests have to as well.
    await tester.pumpWidget(
      BlocProvider<SessionCubit>.value(
        value: cubit,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    return router.routerDelegate.currentConfiguration.uri.toString();
  }

  group('AppRoutes.isAuthRoute', () {
    test('covers the sign-in flow and the password-reset prefix', () {
      expect(AppRoutes.isAuthRoute(AppRoutes.login), isTrue);
      expect(AppRoutes.isAuthRoute(AppRoutes.register), isTrue);
      expect(AppRoutes.isAuthRoute(AppRoutes.forgotPassword), isTrue);
      // Prefix-matched, so the per-email reset screen counts too.
      expect(
        AppRoutes.isAuthRoute('${AppRoutes.forgotPassword}/a@b.com'),
        isTrue,
      );
    });

    test('does not treat protected or onboarding routes as auth routes', () {
      expect(AppRoutes.isAuthRoute(AppRoutes.home), isFalse);
      expect(AppRoutes.isAuthRoute(AppRoutes.splash), isFalse);
      expect(AppRoutes.isAuthRoute(AppRoutes.onboarding), isFalse);
    });
  });

  group('logged out', () {
    testWidgets('a deep link into the shell is sent to login', (tester) async {
      final location = await resolve(
        tester,
        const SessionState.loggedOut(),
        AppRoutes.home,
      );

      expect(location, AppRoutes.login);
    });

    testWidgets('splash resolves to login rather than hanging', (tester) async {
      final location = await resolve(
        tester,
        const SessionState.loggedOut(),
        AppRoutes.splash,
      );

      expect(location, AppRoutes.login);
    });

    testWidgets('an expired session is treated as logged out', (tester) async {
      final location = await resolve(
        tester,
        const SessionState.sessionExpired(),
        AppRoutes.home,
      );

      expect(location, AppRoutes.login);
    });

    testWidgets('login itself is left alone', (tester) async {
      final location = await resolve(
        tester,
        const SessionState.loggedOut(),
        AppRoutes.login,
      );

      expect(location, AppRoutes.login);
    });
  });

  group('session still restoring', () {
    testWidgets(
      'any protected route holds on splash until the state is known',
      (tester) async {
        // The important property: a protected screen must not flash before we
        // know whether there is a session.
        for (final from in [
          AppRoutes.home,
          AppRoutes.profile,
          AppRoutes.wallet,
        ]) {
          final location = await resolve(
            tester,
            const SessionState.unknown(),
            from,
          );
          expect(location, AppRoutes.splash, reason: 'deep link to $from');
        }
      },
    );
  });

  group('authenticated', () {
    testWidgets('login is redirected to the shell', (tester) async {
      final location = await resolve(tester, _authenticated(), AppRoutes.login);

      expect(location, AppRoutes.home);
    });

    testWidgets('register is redirected to the shell', (tester) async {
      final location = await resolve(
        tester,
        _authenticated(),
        AppRoutes.register,
      );

      expect(location, AppRoutes.home);
    });

    testWidgets('the password-reset flow is redirected to the shell', (
      tester,
    ) async {
      final location = await resolve(
        tester,
        _authenticated(),
        '${AppRoutes.forgotPassword}/amina@bonde.app',
      );

      expect(location, AppRoutes.home);
    });

    testWidgets('splash is redirected to the shell', (tester) async {
      final location = await resolve(
        tester,
        _authenticated(),
        AppRoutes.splash,
      );

      expect(location, AppRoutes.home);
    });

    testWidgets('a protected route is left alone', (tester) async {
      final location = await resolve(
        tester,
        _authenticated(),
        AppRoutes.profile,
      );

      expect(location, AppRoutes.profile);
    });
  });

  group('onboarding gates', () {
    testWidgets('an unverified phone keeps the user on phone verification', (
      tester,
    ) async {
      final location = await resolve(
        tester,
        _authenticated(phoneVerified: false),
        AppRoutes.home,
      );

      expect(location, AppRoutes.phoneVerification);
    });

    testWidgets('a verified phone without biometrics goes to enrollment', (
      tester,
    ) async {
      final location = await resolve(
        tester,
        _authenticated(phoneVerified: true, biometricEnabled: false),
        AppRoutes.home,
      );

      expect(location, AppRoutes.biometrics);
    });

    testWidgets('a fully onboarded user reaches the shell', (tester) async {
      final location = await resolve(tester, _authenticated(), AppRoutes.home);

      expect(location, AppRoutes.home);
    });

    testWidgets(
      'a missing passcode blocks the shell even when biometrics are on',
      (tester) async {
        final location = await resolve(
          tester,
          _authenticated(
            phoneVerified: true,
            biometricEnabled: true,
            passcodeSet: false,
          ),
          AppRoutes.home,
        );

        expect(location, AppRoutes.passcodeSetup);
      },
    );
  });
}

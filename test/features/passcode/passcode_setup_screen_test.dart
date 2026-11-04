import 'package:bonde/core/config/app_config.dart';
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/models/session_state.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/network/dio_provider.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/storage/prefs_storage.dart';
import 'package:bonde/core/storage/token_storage.dart';
import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/passcode/data/passcode_repository.dart';
import 'package:bonde/features/passcode/presentation/passcode_setup_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_prefs_storage.dart';
import '../../helpers/set_design_size.dart';

final GetIt getIt = GetIt.instance;

const AppConfig _kConfig = AppConfig(
  apiBaseUrl: 'http://localhost:3001/api',
  supabaseUrl: '',
  socketUrl: '',
  flavor: AppFlavor.dev,
  appName: 'Bonde',
);

class _InMemoryTokenStorage implements TokenStorage {
  String? accessToken = 'access';
  String? refreshToken = 'refresh';
  DateTime? expiry = DateTime.now().add(const Duration(hours: 1));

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
  Future<String?> readAccessToken() async => accessToken;

  @override
  Future<String?> readRefreshToken() async => refreshToken;

  @override
  Future<DateTime?> readExpiry() async => expiry;

  @override
  Future<void> clearAll() async {
    accessToken = null;
    refreshToken = null;
    expiry = null;
  }
}

class _RecordingApiClient extends ApiClient {
  _RecordingApiClient(this.tokenStorage)
    : super(DioProvider(config: _kConfig, tokenStorage: tokenStorage));

  final _InMemoryTokenStorage tokenStorage;
  final List<Map<String, dynamic>> postedBodies = <Map<String, dynamic>>[];
  final List<String> postedPaths = <String>[];
  Object? nextError;

  @override
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) async {
    final result = Response<T>(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
      data:
          <String, dynamic>{
                'id': 'u-1',
                'email': 'amina@bonde.app',
                'phone': '+2348012345678',
                'emailVerified': true,
                'phoneVerified': true,
                'role': 'USER',
              }
              as T,
    );
    await null;
    return result;
  }

  @override
  Future<Response<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
    bool showProcessing = true,
  }) async {
    if (data is Map<String, dynamic>) {
      postedBodies.add(data);
      postedPaths.add(path);
    }
    final error = nextError;
    if (error != null) throw error;
    final result = Response<T>(
      requestOptions: RequestOptions(path: path),
      statusCode: 201,
      data: <String, dynamic>{'hasPasscode': true} as T,
    );
    await null;
    return result;
  }
}

/// Records whether the device could enrol at all. The offer must not be sent
/// to a device that cannot.
class _StubBiometricService implements BiometricService {
  /// Flipped directly by the tests that need a device that cannot enrol.
  bool available = true;

  @override
  Future<bool> isBiometricAvailable() async => available;

  @override
  Future<bool> authenticate({required String reason}) async => true;

  @override
  Future<bool> isBiometricEnabled() async => false;

  @override
  Future<void> setBiometricEnabled(bool enabled) async {}
}

class _Harness {
  _Harness() {
    tokenStorage = _InMemoryTokenStorage();
    apiClient = _RecordingApiClient(tokenStorage);
    session = SessionCubit(
      tokenStorage: tokenStorage,
      apiClient: apiClient,
      passcodeRepository: PasscodeRepository(apiClient),
    );
    prefs = FakePrefsStorage();
    biometrics = _StubBiometricService();
  }

  late _InMemoryTokenStorage tokenStorage;
  late _RecordingApiClient apiClient;
  late SessionCubit session;
  late FakePrefsStorage prefs;
  late _StubBiometricService biometrics;

  late final GoRouter router;

  void build() {
    router = GoRouter(
      initialLocation: AppRoutes.passcodeSetup,
      routes: [
        GoRoute(
          path: AppRoutes.passcodeSetup,
          builder: (_, _) => const PasscodeSetupScreen(),
        ),
        GoRoute(
          path: AppRoutes.biometrics,
          builder: (_, _) =>
              const Scaffold(body: Center(child: Text('Biometrics Offer'))),
        ),
        GoRoute(
          path: AppRoutes.home,
          builder: (_, _) => const Scaffold(body: Center(child: Text('Home'))),
        ),
      ],
    );
  }
}

void main() {
  Future<_Harness> pumpScreen(WidgetTester tester) async {
    setDesignSize(tester);

    if (!getIt.isRegistered<UiFeedbackService>()) {
      getIt.registerLazySingleton<UiFeedbackService>(UiFeedbackService.new);
    }
    final harness = _Harness();
    getIt.registerLazySingleton<ApiClient>(() => harness.apiClient);
    getIt.registerLazySingleton<PasscodeRepository>(
      () => PasscodeRepository(harness.apiClient),
    );
    getIt.registerLazySingleton<PrefsStorage>(() => harness.prefs);
    getIt.registerLazySingleton<BiometricService>(() => harness.biometrics);
    harness.build();
    addTearDown(() {
      getIt.unregister<ApiClient>();
      getIt.unregister<PasscodeRepository>();
      getIt.unregister<PrefsStorage>();
      getIt.unregister<BiometricService>();
      harness.session.close();
    });

    await tester.pumpWidget(
      BlocProvider<SessionCubit>(
        create: (_) => harness.session,
        child: MaterialApp.router(
          theme: BondeTheme.dark(),
          scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
          routerConfig: harness.router,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    return harness;
  }

  Future<void> fillDigits(WidgetTester tester, String digits) async {
    for (int i = 0; i < digits.length; i++) {
      await tester.enterText(find.byType(TextField).at(i), digits[i]);
    }
    await tester.pump();
  }

  testWidgets('renders the create step with a disabled Continue', (
    tester,
  ) async {
    await pumpScreen(tester);

    expect(find.text('Create Passcode'), findsOneWidget);
    expect(
      find.text('Choose a 4-digit passcode to secure your account'),
      findsOneWidget,
    );
    expect(find.byType(TextField), findsNWidgets(4));

    await tester.tap(find.text('Continue'));
    await tester.pump();
    expect(harnessApiPosts(tester), isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('entering 4 digits advances to the confirm step', (tester) async {
    await pumpScreen(tester);

    await fillDigits(tester, '1234');

    // Title + the confirm button both read "Confirm Passcode".
    expect(find.text('Confirm Passcode'), findsNWidgets(2));
    expect(find.text('Re-enter your 4-digit passcode'), findsOneWidget);
    expect(find.text('Create Passcode'), findsNothing);
  });

  testWidgets('back arrow on the confirm step returns to create', (
    tester,
  ) async {
    await pumpScreen(tester);

    await fillDigits(tester, '1234');
    expect(find.text('Confirm Passcode'), findsNWidgets(2));

    await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
    await tester.pump();

    expect(find.text('Create Passcode'), findsOneWidget);
  });

  testWidgets('a mismatched confirm flags the error and resets', (
    tester,
  ) async {
    await pumpScreen(tester);

    await fillDigits(tester, '1234'); // create
    await fillDigits(tester, '5555'); // confirm (mismatch)

    final subtitle = tester.widget<Text>(
      find.text('Re-enter your 4-digit passcode'),
    );
    expect(subtitle.style?.color, Brand.error);

    await tester.pump(const Duration(milliseconds: 700));
    expect(
      tester
          .widget<Text>(find.text('Re-enter your 4-digit passcode'))
          .style
          ?.color,
      isNot(Brand.error),
    );
    expect(harnessApiPosts(tester), isEmpty);
  });

  testWidgets('a matching confirm creates the passcode and lands on success', (
    tester,
  ) async {
    final harness = await pumpScreen(tester);

    await fillDigits(tester, '1234'); // create
    await fillDigits(tester, '1234'); // confirm (match)
    await settleSheet(tester);

    expect(harness.apiClient.postedPaths, contains('/passcode'));
    expect(harness.apiClient.postedBodies.last['passcode'], '1234');

    // Success sheet appears over the setup screen.
    expect(find.text("You're All Set"), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);

    // On a device that has never been offered biometrics, Continue leads to the
    // offer rather than the shell — see the group below.
    await tester.tap(find.text('Continue'));
    await settleSheet(tester);
    expect(find.text('Biometrics Offer'), findsOneWidget);
  });

  testWidgets(
    'dismissing the success sheet via the close X continues the same way',
    (tester) async {
      await pumpScreen(tester);

      await fillDigits(tester, '1234'); // create
      await fillDigits(tester, '1234'); // confirm (match)
      await settleSheet(tester);

      expect(find.text("You're All Set"), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('passcode-sheet-close')));
      await settleSheet(tester);
      expect(find.text('Biometrics Offer'), findsOneWidget);
    },
  );

  testWidgets('a device already offered biometrics lands home', (tester) async {
    final harness = await pumpScreen(tester);
    harness.prefs.biometricsPrompted = true;

    await fillDigits(tester, '1234'); // create
    await fillDigits(tester, '1234'); // confirm (match)
    await settleSheet(tester);
    await tester.tap(find.text('Continue'));
    await settleSheet(tester);

    expect(find.text('Home'), findsOneWidget);
  });

  // The offer is the whole reason this screen changed. It fires once per device,
  // not once per session, so it lives in prefs rather than in the session or an
  // in-memory flag that logout wipes.
  group('the biometric offer', () {
    testWidgets('is shown on the first passcode', (tester) async {
      final harness = await pumpScreen(tester);

      await fillDigits(tester, '1234');
      await fillDigits(tester, '1234');
      await settleSheet(tester);
      await tester.tap(find.text('Continue'));
      await settleSheet(tester);

      expect(find.text('Biometrics Offer'), findsOneWidget);
      expect(harness.prefs.biometricsPrompted, isTrue);
    });

    testWidgets('is recorded before navigating, so a crash cannot replay it', (
      tester,
    ) async {
      final harness = await pumpScreen(tester);

      await fillDigits(tester, '1234');
      await fillDigits(tester, '1234');
      await settleSheet(tester);
      await tester.tap(find.text('Continue'));
      await settleSheet(tester);

      // Writing on the way *out* of the offer screen instead would leave this
      // false if the process died between the two steps, and it would return
      // on the next launch.
      expect(harness.prefs.biometricsPrompted, isTrue);
    });

    testWidgets('is skipped on a later passcode for the same device', (
      tester,
    ) async {
      final harness = await pumpScreen(tester);
      harness.prefs.biometricsPrompted = true;

      await fillDigits(tester, '1234');
      await fillDigits(tester, '1234');
      await settleSheet(tester);
      await tester.tap(find.text('Continue'));
      await settleSheet(tester);

      expect(find.text('Biometrics Offer'), findsNothing);
      expect(find.text('Home'), findsOneWidget);
      // Already true, so nothing needed writing.
      expect(harness.prefs.writes, isNot(contains('biometricsPrompted')));
    });

    testWidgets('is skipped on a device that cannot enrol', (tester) async {
      final harness = await pumpScreen(tester);
      harness.biometrics.available = false;

      await fillDigits(tester, '1234');
      await fillDigits(tester, '1234');
      await settleSheet(tester);
      await tester.tap(find.text('Continue'));
      await settleSheet(tester);

      // Sending a device with no biometrics to a screen that can only tell it
      // to give up is worse than not offering at all.
      expect(find.text('Biometrics Offer'), findsNothing);
      expect(find.text('Home'), findsOneWidget);
      expect(harness.prefs.biometricsPrompted, isTrue);
    });
  });

  group('the passcode gate state', () {
    testWidgets('is released on success without re-asking the server', (
      tester,
    ) async {
      final harness = await pumpScreen(tester);

      await fillDigits(tester, '1234');
      await fillDigits(tester, '1234');
      await settleSheet(tester);

      final state = harness.session.state as SessionAuthenticated;
      // Left unanswered, the router parks on the loading screen the moment it
      // re-evaluates, and the user is asked to type a passcode they just typed.
      expect(state.passcodeSet, isTrue);
      // Same reason: they have just proved they know it.
      expect(state.passcodeUnlocked, isTrue);
    });

    testWidgets('is released on the 409 already-set path', (tester) async {
      final harness = await pumpScreen(tester);
      harness.apiClient.nextError = const ApiFailure(
        kind: FailureKind.business,
        message: 'Passcode already set',
        statusCode: 409,
      );

      await fillDigits(tester, '1234');
      await fillDigits(tester, '1234');
      await settleSheet(tester);

      final state = harness.session.state as SessionAuthenticated;
      expect(state.passcodeSet, isTrue);
      expect(state.passcodeUnlocked, isTrue);
    });
  });
}

/// Bounded pumps for the modal sheet animations. `pumpAndSettle` is unusable
/// here: the setup screen keeps a focused OTP caret blinking behind the sheet,
/// so frames are scheduled forever.
Future<void> settleSheet(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
}

/// Resolves the current [PasscodeRepository] to inspect posted requests.
List<String> harnessApiPosts(WidgetTester _) =>
    (getIt<ApiClient>() as _RecordingApiClient).postedPaths;

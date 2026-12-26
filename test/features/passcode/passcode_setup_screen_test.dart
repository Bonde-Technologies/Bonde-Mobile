import 'dart:async';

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
import 'package:flutter/services.dart';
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
  Object? nextError, getError;
  Completer<void>? postGate;
  CancelToken? lastCancel;
  bool hasPasscodeResponse = false;
  final getPaths = <String>[];

  @override
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) async {
    getPaths.add(path);
    if (getError != null) throw getError!;
    if (path == '/passcode') {
      return Response<T>(
        requestOptions: RequestOptions(path: path),
        statusCode: 200,
        data: <String, dynamic>{'hasPasscode': hasPasscodeResponse} as T,
      );
    }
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
    if (path == '/passcode') {
      lastCancel = cancelToken;
      await postGate?.future;
    }
    final error = nextError;
    if (error != null) throw error;
    if (path == '/passcode') hasPasscodeResponse = true;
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
  Completer<bool>? capabilityGate;
  bool capabilityFails = false;

  @override
  Future<bool> isBiometricAvailable() async {
    if (capabilityFails) throw StateError('Controlled capability failure');
    return await capabilityGate?.future ?? available;
  }

  @override
  Future<bool> authenticate({required String reason}) async => true;

  @override
  Future<bool> isBiometricEnabled() async => false;

  @override
  Future<void> setBiometricEnabled(bool enabled) async {}
}

class _FailingPrefs extends FakePrefsStorage {
  bool fail = true;
  @override
  Future<void> setBiometricsPrompted(bool value) async {
    if (fail) throw StateError('Simulated offer storage failure');
    await super.setBiometricsPrompted(value);
  }
}

class _DelayedPrefs extends FakePrefsStorage {
  Completer<void>? readGate, writeGate;
  bool failRead = false;
  @override
  Future<bool> getBiometricsPrompted() async {
    await readGate?.future;
    if (failRead) throw StateError('Controlled read failure');
    return super.getBiometricsPrompted();
  }

  @override
  Future<void> setBiometricsPrompted(bool value) async {
    await writeGate?.future;
    await super.setBiometricsPrompted(value);
  }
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
          path: '/cover',
          builder: (_, _) => const Scaffold(body: Text('COVER')),
        ),
        GoRoute(
          path: AppRoutes.enterPasscode,
          builder: (_, _) =>
              const Scaffold(body: Text('Existing Passcode Verification')),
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
    for (final digit in digits.split('')) {
      final key = find.byKey(ValueKey('passcode-key-$digit'));
      await tester.ensureVisible(key);
      await tester.tap(key);
      await tester.pump();
    }
  }

  testWidgets(
    'renders masked indicators and keypad without editable fields or extra CTA',
    (tester) async {
      await pumpScreen(tester);

      expect(find.text('Create Passcode'), findsOneWidget);
      expect(
        find.text('Choose a 4-digit passcode to secure your account'),
        findsOneWidget,
      );
      expect(find.byType(TextField), findsNothing);
      expect(find.byType(EditableText), findsNothing);
      expect(find.text('Continue'), findsNothing);
      expect(find.byKey(const ValueKey('passcode-key-8')), findsOneWidget);

      await tester.pump();
      expect(harnessApiPosts(tester), isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('entering 4 digits advances to the confirm step', (tester) async {
    await pumpScreen(tester);

    await fillDigits(tester, '1234');

    // Four digits advance once, without a redundant confirmation button.
    expect(find.text('Confirm Passcode'), findsOneWidget);
    expect(find.text('Re-enter your 4-digit passcode'), findsOneWidget);
    expect(find.text('Create Passcode'), findsNothing);
  });

  testWidgets('back arrow on the confirm step returns to create', (
    tester,
  ) async {
    await pumpScreen(tester);

    await fillDigits(tester, '1234');
    expect(find.text('Confirm Passcode'), findsOneWidget);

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

    final feedback = find.text(
      'Passcodes don’t match. Re-enter your passcode.',
    );
    expect(tester.widget<Text>(feedback).style?.color, Brand.error);
    await tester.pump(const Duration(milliseconds: 700));
    expect(feedback, findsOneWidget);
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

  Future<void> press(WidgetTester t, String digit) async {
    final f = find.byKey(ValueKey('passcode-key-$digit'));
    await t.ensureVisible(f);
    await t.tap(f);
    await t.pump();
  }

  Future<void> retry(WidgetTester t) async {
    final f = find.widgetWithText(TextButton, 'Retry Setup');
    await t.ensureVisible(f);
    await t.tap(f);
    await t.pumpAndSettle();
  }

  testWidgets('delete edits masked input; correct digits include8 and0', (
    t,
  ) async {
    await pumpScreen(t);
    await fillDigits(t, '280');
    expect(
      t.getSemantics(find.bySemanticsLabel('Passcode entry')).value,
      '3 of 4 digits entered',
    );
    await press(t, 'delete');
    expect(
      t.getSemantics(find.bySemanticsLabel('Passcode entry')).value,
      '2 of 4 digits entered',
    );
    expect(find.text('280'), findsNothing);
    expect(find.bySemanticsLabel('Delete last digit'), findsOneWidget);
  });
  testWidgets(
    'hardware keyboard enters and deletes without a system text field',
    (t) async {
      await pumpScreen(t);
      await t.sendKeyEvent(LogicalKeyboardKey.digit2, character: '2');
      await t.sendKeyEvent(LogicalKeyboardKey.digit4, character: '4');
      await t.pump();
      expect(
        t.getSemantics(find.bySemanticsLabel('Passcode entry')).value,
        '2 of 4 digits entered',
      );
      await t.sendKeyEvent(LogicalKeyboardKey.backspace);
      await t.pump();
      expect(
        t.getSemantics(find.bySemanticsLabel('Passcode entry')).value,
        '1 of 4 digits entered',
      );
      expect(find.byType(EditableText), findsNothing);
    },
  );
  testWidgets(
    'stale key callbacks cannot populate the next step or bypass mismatch reset',
    (t) async {
      await pumpScreen(t);
      final old = t
          .widget<InkWell>(find.byKey(const ValueKey('passcode-key-2')))
          .onTap!;
      old();
      old();
      old();
      old();
      old();
      await t.pump();
      expect(find.text('Confirm Passcode'), findsOneWidget);
      expect(
        t.getSemantics(find.bySemanticsLabel('Passcode entry')).value,
        '0 of 4 digits entered',
      );
      await fillDigits(t, '3333');
      final error = find.text('Passcodes don’t match. Re-enter your passcode.');
      expect(error, findsOneWidget);
      old();
      await t.pump();
      expect(error, findsOneWidget);
      expect(harnessApiPosts(t), isEmpty);
    },
  );
  testWidgets(
    'mismatch persists until new input then a correct retry saves once',
    (t) async {
      final h = await pumpScreen(t);
      await fillDigits(t, '2468');
      await fillDigits(t, '1357');
      await t.pump(const Duration(seconds: 2));
      expect(
        find.text('Passcodes don’t match. Re-enter your passcode.'),
        findsOneWidget,
      );
      await press(t, '2');
      expect(
        find.text('Passcodes don’t match. Re-enter your passcode.'),
        findsNothing,
      );
      await fillDigits(t, '468');
      await settleSheet(t);
      expect(
        h.apiClient.postedPaths.where((p) => p == '/passcode'),
        hasLength(1),
      );
      expect(h.apiClient.postedBodies.last['passcode'], '2468');
    },
  );
  testWidgets('system Back clears confirm; root cannot bypass required setup', (
    t,
  ) async {
    final h = await pumpScreen(t);
    await fillDigits(t, '2468');
    await t.binding.handlePopRoute();
    await t.pump();
    expect(find.text('Create Passcode'), findsOneWidget);
    expect(
      t.getSemantics(find.bySemanticsLabel('Passcode entry')).value,
      '0 of 4 digits entered',
    );
    await t.binding.handlePopRoute();
    await t.pump();
    expect(find.text('Home'), findsNothing);
    expect(h.apiClient.postedPaths, isEmpty);
  });
  testWidgets(
    'saving rejects duplicate keys, delete and Back until actual server success',
    (t) async {
      final h = await pumpScreen(t);
      h.apiClient.postGate = Completer<void>();
      await fillDigits(t, '2468');
      await fillDigits(t, '2468');
      expect(find.text('Saving passcode…'), findsOneWidget);
      expect(find.text("You're All Set"), findsNothing);
      expect(
        t.widget<InkWell>(find.byKey(const ValueKey('passcode-key-2'))).onTap,
        isNull,
      );
      await t.binding.handlePopRoute();
      await t.pump();
      expect(find.text('Confirm Passcode'), findsOneWidget);
      h.apiClient.postGate!.complete();
      await settleSheet(t);
      expect(
        h.apiClient.postedPaths.where((p) => p == '/passcode'),
        hasLength(1),
      );
      expect(find.text("You're All Set"), findsOneWidget);
    },
  );
  for (final error in <Object>[
    const ApiFailure(kind: FailureKind.timeout, message: 'Simulated timeout'),
    const ApiFailure(
      kind: FailureKind.validation,
      statusCode: 422,
      message: 'Simulated rejection',
    ),
    StateError('Unexpected test transport error'),
  ]) {
    testWidgets(
      'save failure is recoverable and never releases the gate: ${error.runtimeType} ${error is ApiFailure ? error.kind.name : 'unknown'}',
      (t) async {
        final h = await pumpScreen(t);
        h.apiClient.nextError = error;
        await fillDigits(t, '2468');
        await fillDigits(t, '2468');
        await t.pumpAndSettle();
        expect(find.text('Retry Setup'), findsOneWidget);
        expect(find.text("You're All Set"), findsNothing);
        expect((h.session.state as SessionAuthenticated).passcodeSet, isFalse);
        expect(h.prefs.biometricsPrompted, isFalse);
        h.apiClient.nextError = null;
        h.apiClient.hasPasscodeResponse = false;
        await retry(t);
        expect(find.text('Create Passcode'), findsOneWidget);
        expect(
          t.getSemantics(find.bySemanticsLabel('Passcode entry')).value,
          '0 of 4 digits entered',
        );
        await fillDigits(t, '1357');
        await fillDigits(t, '1357');
        await settleSheet(t);
        expect(h.apiClient.postedBodies.last['passcode'], '1357');
        expect(find.text("You're All Set"), findsOneWidget);
      },
    );
  }
  testWidgets(
    'uncertain save retry checks existence and locks instead of blindly resubmitting',
    (t) async {
      final h = await pumpScreen(t);
      h.apiClient.nextError = const ApiFailure(
        kind: FailureKind.timeout,
        message: 'Simulated timeout',
      );
      await fillDigits(t, '2468');
      await fillDigits(t, '2468');
      await t.pumpAndSettle();
      h.apiClient.hasPasscodeResponse = true;
      h.apiClient.nextError = null;
      await retry(t);
      expect(
        h.apiClient.postedPaths.where((p) => p == '/passcode'),
        hasLength(1),
      );
      expect(
        h.apiClient.getPaths.where((p) => p == '/passcode').length,
        greaterThan(1),
      );
      expect(find.text('Existing Passcode Verification'), findsOneWidget);
      expect(
        (h.session.state as SessionAuthenticated).passcodeUnlocked,
        isFalse,
      );
      expect(h.prefs.biometricsPrompted, isFalse);
    },
  );
  testWidgets(
    'offline status retry remains actionable with no new creation request',
    (t) async {
      final h = await pumpScreen(t);
      h.apiClient.nextError = const ApiFailure(
        kind: FailureKind.network,
        message: 'Offline',
      );
      await fillDigits(t, '2468');
      await fillDigits(t, '2468');
      await t.pumpAndSettle();
      h.apiClient.getError = StateError('Still offline');
      await retry(t);
      expect(find.text('Retry Setup'), findsOneWidget);
      expect(
        h.apiClient.postedPaths.where((p) => p == '/passcode'),
        hasLength(1),
      );
      expect((h.session.state as SessionAuthenticated).passcodeSet, isFalse);
    },
  );
  testWidgets(
    'background clears unsaved digits and confirmation; resume does not submit',
    (t) async {
      final h = await pumpScreen(t);
      await fillDigits(t, '2468');
      await fillDigits(t, '24');
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await t.pump();
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pump();
      expect(find.text('Create Passcode'), findsOneWidget);
      expect(
        t.getSemantics(find.bySemanticsLabel('Passcode entry')).value,
        '0 of 4 digits entered',
      );
      expect(h.apiClient.postedPaths, isEmpty);
    },
  );
  testWidgets(
    'background success waits for resume before releasing session and presenting result',
    (t) async {
      final h = await pumpScreen(t);
      h.apiClient.postGate = Completer<void>();
      await fillDigits(t, '2468');
      await fillDigits(t, '2468');
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await t.pump();
      h.apiClient.postGate!.complete();
      await t.pump();
      expect((h.session.state as SessionAuthenticated).passcodeSet, isFalse);
      expect(find.text("You're All Set"), findsNothing);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settleSheet(t);
      expect(find.text("You're All Set"), findsOneWidget);
    },
  );
  testWidgets(
    'covering setup clears unsaved entry without altering the cover route',
    (t) async {
      final h = await pumpScreen(t);
      await fillDigits(t, '2468');
      await fillDigits(t, '24');
      unawaited(h.router.push('/cover'));
      await t.pumpAndSettle();
      expect(find.text('COVER'), findsOneWidget);
      h.router.pop();
      await t.pumpAndSettle();
      expect(find.text('Create Passcode'), findsOneWidget);
      expect(h.apiClient.postedPaths, isEmpty);
    },
  );
  testWidgets(
    'disposal during save cancels transport and ignores late success',
    (t) async {
      final h = await pumpScreen(t);
      h.apiClient.postGate = Completer<void>();
      await fillDigits(t, '2468');
      await fillDigits(t, '2468');
      h.router.go(AppRoutes.home);
      await t.pumpAndSettle();
      expect(h.apiClient.lastCancel!.isCancelled, isTrue);
      h.apiClient.postGate!.complete();
      await t.pumpAndSettle();
      expect((h.session.state as SessionAuthenticated).passcodeSet, isFalse);
      expect(h.prefs.biometricsPrompted, isFalse);
      expect(find.text("You're All Set"), findsNothing);
    },
  );
  testWidgets(
    'same-account new login invalidates an older in-flight setup result',
    (t) async {
      final h = await pumpScreen(t);
      h.apiClient.postGate = Completer<void>();
      await fillDigits(t, '2468');
      await fillDigits(t, '2468');
      await h.session.onAuthSuccess(
        accessToken: 'dummy-new-access',
        refreshToken: 'dummy-new-refresh',
        expiry: DateTime.now().add(const Duration(hours: 1)),
      );
      await t.pump();
      h.apiClient.postGate!.complete();
      await t.pumpAndSettle();
      expect(h.apiClient.lastCancel!.isCancelled, isTrue);
      expect(find.text("You're All Set"), findsNothing);
      expect(h.prefs.biometricsPrompted, isFalse);
    },
  );
  testWidgets(
    'saved passcode with offer-write failure retries handoff without another POST',
    (t) async {
      final h = await pumpScreen(t);
      final prefs = _FailingPrefs();
      h.prefs = prefs;
      await fillDigits(t, '2468');
      await fillDigits(t, '2468');
      await settleSheet(t);
      await t.tap(find.text('Continue'));
      await t.pumpAndSettle();
      expect(find.textContaining('Your passcode is saved.'), findsOneWidget);
      prefs.fail = false;
      final next = find.widgetWithText(TextButton, 'Continue');
      await t.ensureVisible(next);
      await t.tap(next);
      await t.pumpAndSettle();
      expect(find.text('Biometrics Offer'), findsOneWidget);
      expect(
        h.apiClient.postedPaths.where((p) => p == '/passcode'),
        hasLength(1),
      );
      expect(prefs.biometricsPrompted, isTrue);
    },
  );

  for (final interruption in ['background', 'cover', 'account', 'dispose']) {
    testWidgets('delayed post-save capability discards $interruption handoff', (
      t,
    ) async {
      final h = await pumpScreen(t);
      final gate = Completer<bool>();
      h.biometrics.capabilityGate = gate;
      await fillDigits(t, '2468');
      await fillDigits(t, '2468');
      await settleSheet(t);
      await t.tap(find.text('Continue'));
      await t.pumpAndSettle();
      if (interruption == 'background') {
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await t.pump();
      } else if (interruption == 'cover') {
        unawaited(h.router.push('/cover'));
        await t.pumpAndSettle();
      } else if (interruption == 'account') {
        await h.session.onAuthSuccess(
          accessToken: 'dummy-new',
          refreshToken: 'dummy-new',
          expiry: DateTime.now().add(const Duration(hours: 1)),
        );
        await t.pump();
      } else {
        await t.pumpWidget(const SizedBox());
      }
      gate.complete(true);
      await t.pumpAndSettle();
      expect(h.prefs.biometricsPrompted, isFalse);
      expect(find.text('Biometrics Offer'), findsNothing);
      if (interruption == 'background') {
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await t.pumpAndSettle();
      }
      if (interruption == 'cover') {
        h.router.pop();
        await t.pumpAndSettle();
      }
      expect(find.text('Biometrics Offer'), findsNothing);
      if (['background', 'cover'].contains(interruption)) {
        expect(find.textContaining('Your passcode is saved.'), findsOneWidget);
        h.biometrics.capabilityGate = null;
        final retry = find.widgetWithText(TextButton, 'Continue');
        await t.ensureVisible(retry);
        await t.tap(retry);
        await t.pumpAndSettle();
        expect(find.text('Biometrics Offer'), findsOneWidget);
      }
      expect(
        h.apiClient.postedPaths.where((p) => p == '/passcode'),
        hasLength(1),
      );
    });
  }
  testWidgets(
    'capability exception leaves offer unconsumed and saved PIN retryable',
    (t) async {
      final h = await pumpScreen(t);
      h.biometrics.capabilityFails = true;
      await fillDigits(t, '2468');
      await fillDigits(t, '2468');
      await settleSheet(t);
      await t.tap(find.text('Continue'));
      await t.pumpAndSettle();
      expect(find.textContaining('Your passcode is saved.'), findsOneWidget);
      expect(h.prefs.biometricsPrompted, isFalse);
      h.biometrics.capabilityFails = false;
      final retry = find.widgetWithText(TextButton, 'Continue');
      await t.ensureVisible(retry);
      await t.tap(retry);
      await t.pumpAndSettle();
      expect(find.text('Biometrics Offer'), findsOneWidget);
      expect(
        h.apiClient.postedPaths.where((p) => p == '/passcode'),
        hasLength(1),
      );
    },
  );

  for (final step in ['read', 'write']) {
    testWidgets(
      'delayed offer $step cannot navigate after background and retry never recreates PIN',
      (t) async {
        final h = await pumpScreen(t);
        final prefs = _DelayedPrefs();
        h.prefs = prefs;
        final gate = Completer<void>();
        if (step == 'read') {
          prefs.readGate = gate;
        } else {
          prefs.writeGate = gate;
        }
        await fillDigits(t, '2468');
        await fillDigits(t, '2468');
        await settleSheet(t);
        await t.tap(find.text('Continue'));
        await t.pumpAndSettle();
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await t.pump();
        gate.complete();
        await t.pump();
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await t.pumpAndSettle();
        expect(find.text('Biometrics Offer'), findsNothing);
        expect(find.text('Home'), findsNothing);
        final retry = find.widgetWithText(TextButton, 'Continue');
        await t.ensureVisible(retry);
        await t.tap(retry);
        await t.pumpAndSettle();
        expect(
          find.text(step == 'read' ? 'Biometrics Offer' : 'Home'),
          findsOneWidget,
        );
        expect(
          h.apiClient.postedPaths.where((p) => p == '/passcode'),
          hasLength(1),
        );
      },
    );
  }
  testWidgets('offer read failure is distinct from saved passcode failure', (
    t,
  ) async {
    final h = await pumpScreen(t);
    final prefs = _DelayedPrefs()..failRead = true;
    h.prefs = prefs;
    await fillDigits(t, '2468');
    await fillDigits(t, '2468');
    await settleSheet(t);
    await t.tap(find.text('Continue'));
    await t.pumpAndSettle();
    expect(find.textContaining('Your passcode is saved.'), findsOneWidget);
    prefs.failRead = false;
    final retry = find.widgetWithText(TextButton, 'Continue');
    await t.ensureVisible(retry);
    await t.tap(retry);
    await t.pumpAndSettle();
    expect(find.text('Biometrics Offer'), findsOneWidget);
    expect(
      h.apiClient.postedPaths.where((p) => p == '/passcode'),
      hasLength(1),
    );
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

    testWidgets('requires existing passcode verification on a409 response', (
      tester,
    ) async {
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
      expect(state.passcodeUnlocked, isFalse);
      expect(state.isRestoredSession, isTrue);
      expect(find.text('Existing Passcode Verification'), findsOneWidget);
      expect(find.text("You're All Set"), findsNothing);
      expect(harness.prefs.biometricsPrompted, isFalse);
    });
  });
}

/// Include the reverse transition and the subsequent destination transition.
Future<void> settleSheet(WidgetTester tester) async {
  await tester.pumpAndSettle();
}

/// Resolves the current [PasscodeRepository] to inspect posted requests.
List<String> harnessApiPosts(WidgetTester _) =>
    (getIt<ApiClient>() as _RecordingApiClient).postedPaths;

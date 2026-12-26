import 'dart:io';

import 'package:bonde/core/config/app_config.dart';
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/network/dio_provider.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/storage/prefs_storage.dart';
import 'package:bonde/core/storage/token_storage.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/biometrics/presentation/enable_biometrics_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/asset_mock.dart';
import '../../helpers/biometric_enrollment_fakes.dart';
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
  String? accessToken;
  String? refreshToken;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
    required DateTime expiry,
  }) async {
    this.accessToken = accessToken;
    this.refreshToken = refreshToken;
  }

  @override
  Future<String?> readAccessToken() async => accessToken;

  @override
  Future<String?> readRefreshToken() async => refreshToken;

  @override
  Future<DateTime?> readExpiry() async => null;

  @override
  Future<void> clearAll() async {
    accessToken = null;
    refreshToken = null;
  }
}

/// [ApiClient] that never touches the network: records POST payloads and
/// returns canned responses.
class _RecordingApiClient extends ApiClient {
  _RecordingApiClient(this.tokenStorage)
    : super(DioProvider(config: _kConfig, tokenStorage: tokenStorage));

  final _InMemoryTokenStorage tokenStorage;
  final List<Map<String, dynamic>> postedBodies = <Map<String, dynamic>>[];
  final List<String> postedPaths = <String>[];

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
    final result = Response<T>(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
      data: <String, dynamic>{'status': 'ok'} as T,
    );
    await null;
    return result;
  }
}

class _FakeBiometricService
    implements BiometricService, DetailedBiometricService {
  @override
  Future<BiometricCapability> checkCapability() async => available
      ? const BiometricCapability(
          modalities: {BiometricModality.face, BiometricModality.fingerprint},
        )
      : const BiometricCapability(issue: BiometricIssue.unavailable);
  @override
  Future<BiometricOutcome> verify({required String reason}) async =>
      await authenticate(reason: reason)
      ? const BiometricOutcome.success()
      : const BiometricOutcome.failure(BiometricIssue.notRecognized);
  bool available = true;
  bool allowAuth = true;
  bool enabled = false;
  int authCalls = 0;
  String? lastReason;

  @override
  Future<bool> isBiometricAvailable() async => available;

  @override
  Future<bool> authenticate({required String reason}) async {
    authCalls += 1;
    lastReason = reason;
    return allowAuth;
  }

  @override
  Future<bool> isBiometricEnabled() async => enabled;

  @override
  Future<void> setBiometricEnabled(bool value) async => enabled = value;
}

class _Harness {
  _Harness() {
    binding = getIt<BiometricService>() as _FakeBiometricService;
    apiClient = getIt<ApiClient>() as _RecordingApiClient;
    prefs = getIt<PrefsStorage>() as FakePrefsStorage;
  }

  late final _FakeBiometricService binding;
  late final _RecordingApiClient apiClient;
  late final FakePrefsStorage prefs;

  late final GoRouter router;

  void build() {
    router = GoRouter(
      initialLocation: AppRoutes.biometrics,
      routes: <RouteBase>[
        GoRoute(
          path: AppRoutes.biometrics,
          builder: (_, _) => EnableBiometricsScreen(
            enrollment: testEnrollment(
              getIt<BiometricService>(),
              getIt<ApiClient>(),
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.faceRecognition,
          builder: (_, _) =>
              const Scaffold(body: Center(child: Text('Face Scan'))),
        ),
        GoRoute(
          path: AppRoutes.fingerprintScan,
          builder: (_, _) => const Scaffold(
            body: Center(child: Text('Fingerprint Scan Stub')),
          ),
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
  Future<_Harness> pumpScreen(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    double scale = 1,
    double sideInset = 0,
  }) async {
    setDesignSize(tester);
    tester.view.physicalSize = size;
    tester.view.padding = FakeViewPadding(
      top: 47,
      bottom: 34,
      left: sideInset,
      right: sideInset,
    );
    for (final family in ['Geist', 'Inter']) {
      final bytes = File('assets/fonts/$family-Variable.ttf').readAsBytesSync();
      await (FontLoader(
        family,
      )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
    mockImageAssets(tester);

    final biometric = _FakeBiometricService();
    getIt.registerLazySingleton<BiometricService>(() => biometric);
    getIt.registerLazySingleton<ApiClient>(
      () => _RecordingApiClient(_InMemoryTokenStorage()),
    );
    getIt.registerLazySingleton<PrefsStorage>(FakePrefsStorage.new);
    if (!getIt.isRegistered<UiFeedbackService>()) {
      getIt.registerLazySingleton<UiFeedbackService>(UiFeedbackService.new);
    }

    final harness = _Harness();
    harness.build();
    addTearDown(() {
      getIt.unregister<BiometricService>();
      getIt.unregister<ApiClient>();
      getIt.unregister<PrefsStorage>();
    });

    await tester.pumpWidget(
      MaterialApp.router(
        theme: BondeTheme.dark(),
        scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
        routerConfig: harness.router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    return harness;
  }

  testWidgets('renders title, subtitle, both options and actions', (
    tester,
  ) async {
    await pumpScreen(tester);

    expect(find.text('Enable Biometrics'), findsOneWidget);
    expect(
      find.text(
        'Use biometrics enrolled on your device to secure your account. Your device controls the verification method.',
      ),
      findsOneWidget,
    );
    expect(find.text('Face Recognition'), findsOneWidget);
    expect(find.text('Fingerprint Scan'), findsOneWidget);
    expect(find.text('Recommended'), findsNothing);
    expect(find.text('Continue'), findsOneWidget);
    expect(find.text('Not Right Now'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('tapping a card only selects the method', (tester) async {
    final harness = await pumpScreen(tester);

    await tester.tap(find.text('Fingerprint Scan'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(harness.binding.authCalls, 0);
    expect(harness.binding.enabled, isFalse);
    expect(harness.apiClient.postedPaths, isEmpty);
    expect(find.text('Enable Biometrics'), findsOneWidget);
    expect(find.text('Home'), findsNothing);
  });

  testWidgets('Continue with Fingerprint selected opens the scan screen', (
    tester,
  ) async {
    final harness = await pumpScreen(tester);

    await tester.tap(find.text('Fingerprint Scan'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await tester.pumpAndSettle();

    // Fingerprint delegates to the scan screen; no OS prompt here.
    expect(harness.binding.authCalls, 0);
    expect(harness.binding.enabled, isFalse);
    expect(find.text('Fingerprint Scan Stub'), findsOneWidget);
  });

  testWidgets('Continue with Face selected opens the Face Recognition screen', (
    tester,
  ) async {
    final harness = await pumpScreen(tester);

    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await tester.pumpAndSettle();

    // Face delegates to the scan screen; no OS prompt here.
    expect(harness.binding.authCalls, 0);
    expect(harness.binding.enabled, isFalse);
    expect(find.text('Face Scan'), findsOneWidget);
  });

  testWidgets('Not Right Now routes home without enrolling', (tester) async {
    final harness = await pumpScreen(tester);

    await tester.ensureVisible(find.text('Not Right Now'));
    await tester.tap(find.text('Not Right Now'));
    await tester.pumpAndSettle();

    expect(harness.binding.authCalls, 0);
    expect(harness.binding.enabled, isFalse);
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets(
    'rapid Continue taps push one scan and return preserves selection',
    (tester) async {
      final h = await pumpScreen(tester);
      await tester.tap(find.text('Fingerprint Scan'));
      await tester.pump();
      final callback = tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue'))
          .onPressed!;
      callback();
      callback();
      await tester.pumpAndSettle();
      expect(find.text('Fingerprint Scan Stub'), findsOneWidget);
      h.router.pop();
      await tester.pumpAndSettle();
      expect(find.text('Enable Biometrics'), findsOneWidget);
      expect(
        tester
            .widget<Semantics>(
              find.byKey(const ValueKey('biometric-choice-fingerprint')),
            )
            .properties
            .checked,
        isTrue,
      );
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue'))
            .onPressed,
        isNotNull,
      );
      expect(h.binding.authCalls, 0);
      expect(h.apiClient.postedPaths, isEmpty);
      expect(h.prefs.writes, isEmpty);
    },
  );

  testWidgets(
    'system Back declines the optional offer without enrolling or writing preferences',
    (tester) async {
      final h = await pumpScreen(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Home'), findsOneWidget);
      expect(h.binding.authCalls, 0);
      expect(h.binding.enabled, isFalse);
      expect(h.apiClient.postedPaths, isEmpty);
      expect(h.prefs.writes, isEmpty);
    },
  );

  testWidgets(
    'cards expose mutually exclusive selected semantics and keyboard activation',
    (tester) async {
      await pumpScreen(tester);
      final semantics = tester.ensureSemantics();
      final face = find.byKey(const ValueKey('biometric-choice-face'));
      final finger = find.byKey(const ValueKey('biometric-choice-fingerprint'));
      expect(tester.widget<Semantics>(face).properties.checked, isTrue);
      expect(tester.widget<Semantics>(finger).properties.checked, isFalse);
      expect(
        tester.widget<Semantics>(finger).properties.inMutuallyExclusiveGroup,
        isTrue,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(tester.widget<Semantics>(finger).properties.checked, isTrue);
      expect(tester.widget<Semantics>(face).properties.checked, isFalse);
      semantics.dispose();
    },
  );

  for (final config in [
    (const Size(320, 568), 2.0, 0.0),
    (const Size(844, 390), 2.0, 44.0),
    (const Size(600, 960), 1.5, 0.0),
  ]) {
    testWidgets(
      'setup controls remain reachable at ${config.$1} text ${config.$2}',
      (tester) async {
        final h = await pumpScreen(
          tester,
          size: config.$1,
          scale: config.$2,
          sideInset: config.$3,
        );
        final finger = find.byKey(
          const ValueKey('biometric-choice-fingerprint'),
        );
        await tester.ensureVisible(find.text('Fingerprint Scan'));
        await tester.tap(find.text('Fingerprint Scan'));
        await tester.pump();
        expect(tester.widget<Semantics>(finger).properties.checked, isTrue);
        expect(find.byType(FittedBox), findsNothing);
        final rect = tester.getRect(finger);
        expect(rect.left, greaterThanOrEqualTo(config.$3 + 16));
        expect(rect.right, lessThanOrEqualTo(config.$1.width - config.$3 - 16));
        final title = tester.widget<Text>(find.text('Face Recognition'));
        expect(title.style!.fontSize, 18);
        await tester.ensureVisible(find.text('Continue'));
        await tester.pump();
        expect(
          tester.getRect(find.widgetWithText(FilledButton, 'Continue')).height,
          greaterThanOrEqualTo(56),
        );
        await tester.ensureVisible(find.text('Not Right Now'));
        await tester.tap(find.text('Not Right Now'));
        await tester.pumpAndSettle();
        expect(find.text('Home'), findsOneWidget);
        expect(h.binding.authCalls, 0);
        expect(h.prefs.writes, isEmpty);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('reference geometry matches the setup frame', (tester) async {
    await pumpScreen(tester);
    final face = find.byKey(const ValueKey('biometric-choice-face'));
    final finger = find.byKey(const ValueKey('biometric-choice-fingerprint'));
    expect(tester.getSize(face).width, closeTo(357.6, .1));
    expect(tester.getSize(face).height, closeTo(170, 1));
    expect(tester.getRect(finger).top - tester.getRect(face).bottom, 18);
    final button = find.widgetWithText(FilledButton, 'Continue');
    expect(tester.getSize(button).height, 56);
    expect(tester.getRect(button).top - tester.getRect(finger).bottom, 46);
    expect(
      tester.widget<Text>(find.text('Enable Biometrics')).style!.fontSize,
      28,
    );
    expect(
      tester.widget<Text>(find.text('Face Recognition')).style!.fontFamily,
      'Inter',
    );
  });

  // The screen writes nothing on the way out, and that is the whole point.
  //
  // "Offered" is recorded by the passcode screen before it navigates here, in
  // prefs. When the skip was an in-memory flag cleared on logout, declining
  // meant nothing and the offer returned on the next login. Asserting the
  // screen performs no persistence keeps that split honest: if someone later
  // adds a write here it will not quietly become the source of truth again.
  testWidgets('skipping writes no persistence of its own', (tester) async {
    final harness = await pumpScreen(tester);

    await tester.ensureVisible(find.text('Not Right Now'));
    await tester.tap(find.text('Not Right Now'));
    await tester.pumpAndSettle();

    expect(harness.prefs.writes, isEmpty);
  });
}

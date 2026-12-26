import 'dart:async';

import 'package:bonde/core/config/app_config.dart';
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/network/dio_provider.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/storage/token_storage.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/biometrics/presentation/fingerprint_scan_screen.dart';
import 'package:bonde/features/biometrics/presentation/widgets/biometric_result_bottom_sheet.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/asset_mock.dart';
import '../../helpers/biometric_enrollment_fakes.dart';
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

class _FakeBiometricService implements BiometricService {
  bool available = true;
  bool allowAuth = true;
  bool enabled = false;
  bool pending = false;
  int authCalls = 0;
  String? lastReason;

  @override
  Future<bool> isBiometricAvailable() async => available;

  @override
  Future<bool> authenticate({required String reason}) async {
    authCalls += 1;
    lastReason = reason;
    if (pending) return Completer<bool>().future;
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
  }

  late final _FakeBiometricService binding;
  late final _RecordingApiClient apiClient;

  late final GoRouter router;

  /// Start on the scan screen; when [push] is true the scan screen is pushed
  /// on top of the biometrics stub (pop must return to the stub).
  void build({
    bool push = false,
    bool allowAuth = true,
    bool available = true,
    bool pending = false,
  }) {
    router = GoRouter(
      initialLocation: push ? AppRoutes.biometrics : AppRoutes.fingerprintScan,
      routes: <RouteBase>[
        GoRoute(
          path: AppRoutes.biometrics,
          builder: (_, _) =>
              const Scaffold(body: Center(child: Text('Biometrics Stub'))),
        ),
        GoRoute(
          path: AppRoutes.fingerprintScan,
          builder: (_, _) => FingerprintScanScreen(
            enrollment: testEnrollment(
              getIt<BiometricService>(),
              getIt<ApiClient>(),
            ),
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
  setUp(() => SharedPreferences.setMockInitialValues({}));
  Future<_Harness> pumpScreen(
    WidgetTester tester, {
    bool push = false,
    bool allowAuth = true,
    bool available = true,
    bool pending = false,
  }) async {
    setDesignSize(tester);
    mockImageAssets(tester);

    final biometric = _FakeBiometricService()
      ..allowAuth = allowAuth
      ..available = available
      ..pending = pending;
    getIt.registerLazySingleton<BiometricService>(() => biometric);
    getIt.registerLazySingleton<ApiClient>(
      () => _RecordingApiClient(_InMemoryTokenStorage()),
    );
    if (!getIt.isRegistered<UiFeedbackService>()) {
      getIt.registerLazySingleton<UiFeedbackService>(UiFeedbackService.new);
    }

    final harness = _Harness();
    harness.build(push: push);
    addTearDown(() {
      getIt.unregister<BiometricService>();
      getIt.unregister<ApiClient>();
    });

    await tester.pumpWidget(
      MaterialApp.router(
        theme: BondeTheme.dark(),
        scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
        routerConfig: harness.router,
      ),
    );
    if (push) {
      // The push future only completes when the route is popped; don't await.
      unawaited(harness.router.push(AppRoutes.fingerprintScan));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    } else {
      await tester.pump(const Duration(milliseconds: 300));
    }
    return harness;
  }

  testWidgets('renders title, subtitle, sensor viewport and instruction', (
    tester,
  ) async {
    await pumpScreen(tester, pending: true);

    expect(find.text('Fingerprint Scan'), findsOneWidget);
    expect(
      find.text('Follow your device’s biometric prompt\nto continue.'),
      findsOneWidget,
    );
    expect(
      find.text('Complete verification in\nyour device’s prompt.'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.arrow_back_ios_new), findsOneWidget);
    expect(
      find.byKey(const ValueKey('biometric-fingerprint-inner')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'first frame prompts, confirmed verification enrolls and shows success before Home',
    (tester) async {
      final harness = await pumpScreen(tester);

      await tester.pumpAndSettle();

      expect(harness.binding.authCalls, 1);
      expect(harness.binding.lastReason, contains('Confirm biometric sign-in'));
      expect(harness.binding.enabled, isTrue);
      expect(
        harness.apiClient.postedPaths,
        contains('/biometric-devices/local'),
      );
      expect(
        harness.apiClient.postedBodies.single,
        containsPair('biometricType', 'DEVICE'),
      );
      expect(
        harness.apiClient.postedBodies.single,
        containsPair('isActive', true),
      );
      expect(harness.apiClient.postedBodies.single['deviceId'], isNotEmpty);
      expect(harness.apiClient.postedBodies.single['deviceName'], isNotEmpty);
      expect(
        harness.apiClient.postedBodies.single,
        isNot(contains('publicKey')),
      );
      // Green ring + check badge over the viewport.
      expect(find.text('Device verification successful'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(FingerprintScanScreen),
          matching: find.byIcon(Icons.check),
        ),
        findsOneWidget,
      );
      expect(find.text('Biometrics Enabled'), findsOneWidget);
      expect(find.text('Home'), findsNothing);

      await tester.tap(
        find.descendant(
          of: find.byType(BiometricResultBottomSheet),
          matching: find.text('Continue'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Home'), findsOneWidget);
    },
  );

  testWidgets(
    'denied fingerprint prompt shows the failure sheet and Retry re-scans',
    (tester) async {
      final harness = await pumpScreen(tester, allowAuth: false);

      await tester.pumpAndSettle();

      expect(harness.binding.authCalls, 1);
      expect(harness.binding.enabled, isFalse);
      expect(harness.apiClient.postedPaths, isEmpty);
      expect(find.text('Fingerprint Scan'), findsOneWidget);
      // Red ring + close badge over the viewport.
      expect(find.text(BiometricIssue.notRecognized.message), findsNWidgets(2));
      expect(
        find.descendant(
          of: find.byType(FingerprintScanScreen),
          matching: find.byIcon(Icons.close),
        ),
        findsOneWidget,
      );
      expect(find.text('Verification Not Completed'), findsOneWidget);
      expect(find.text('Home'), findsNothing);

      await tester.tap(
        find.descendant(
          of: find.byType(BiometricResultBottomSheet),
          matching: find.text('Retry'),
        ),
      );
      await tester.pumpAndSettle();

      expect(harness.binding.authCalls, 2);
      expect(find.text('Verification Not Completed'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('unavailable device shows the failure sheet', (tester) async {
    final harness = await pumpScreen(tester, available: false);

    await tester.pumpAndSettle();

    expect(harness.binding.authCalls, 0);
    expect(find.text('Biometrics Unavailable'), findsOneWidget);
    expect(find.text('Home'), findsNothing);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('back arrow pops to the previous screen', (tester) async {
    final harness = await pumpScreen(tester, push: true, allowAuth: false);
    // Don't let the scan finish and navigate home.
    harness.binding.allowAuth = false;
    await tester.pumpAndSettle();

    expect(find.text('Biometrics Stub'), findsNothing);
    expect(find.text('Fingerprint Scan'), findsOneWidget);

    // Close the failure sheet so the back arrow is reachable.
    await tester.tap(find.byKey(const ValueKey('biometric-sheet-close')));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
    await tester.pumpAndSettle();

    expect(find.text('Biometrics Stub'), findsOneWidget);
    expect(find.text('Fingerprint Scan'), findsNothing);
  });
}

import 'package:bonde/core/config/app_config.dart';
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/network/dio_provider.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/storage/token_storage.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/biometrics/presentation/enable_biometrics_screen.dart';
import 'package:bonde/features/biometrics/presentation/widgets/biometric_result_bottom_sheet.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/asset_mock.dart';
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
  }

  late final _FakeBiometricService binding;
  late final _RecordingApiClient apiClient;

  late final GoRouter router;

  void build() {
    router = GoRouter(
      initialLocation: AppRoutes.biometrics,
      routes: <RouteBase>[
        GoRoute(
          path: AppRoutes.biometrics,
          builder: (_, _) => const EnableBiometricsScreen(),
        ),
        GoRoute(
          path: AppRoutes.faceRecognition,
          builder: (_, _) =>
              const Scaffold(body: Center(child: Text('Face Scan'))),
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
    mockImageAssets(tester);

    final biometric = _FakeBiometricService();
    getIt.registerLazySingleton<BiometricService>(() => biometric);
    getIt.registerLazySingleton<ApiClient>(
      () => _RecordingApiClient(_InMemoryTokenStorage()),
    );
    if (!getIt.isRegistered<UiFeedbackService>()) {
      getIt.registerLazySingleton<UiFeedbackService>(UiFeedbackService.new);
    }

    final harness = _Harness();
    harness.build();
    addTearDown(() {
      getIt.unregister<BiometricService>();
      getIt.unregister<ApiClient>();
      AppGlobals.biometricsSkipped = false;
    });

    await tester.pumpWidget(
      MaterialApp.router(
        theme: BondeTheme.dark(),
        scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
        routerConfig: harness.router,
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
        'Choose your preferred method of biometric authentication to secure your account.',
      ),
      findsOneWidget,
    );
    expect(find.text('Face Recognition'), findsOneWidget);
    expect(find.text('Fingerprint Scan'), findsOneWidget);
    expect(find.text('Recommended'), findsOneWidget);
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

  testWidgets(
    'tapping a card then Continue prompts the OS and on acceptance shows the success sheet then routes home',
    (tester) async {
      final harness = await pumpScreen(tester);

      await tester.tap(find.text('Fingerprint Scan'));
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
      await tester.pumpAndSettle();

      expect(harness.binding.authCalls, 1);
      expect(harness.binding.lastReason, contains('Fingerprint Scan'));
      expect(harness.binding.enabled, isTrue);
      expect(harness.apiClient.postedPaths, contains('/biometric-devices'));
      expect(harness.apiClient.postedBodies.single, <String, dynamic>{
        'biometricType': 'FINGERPRINT',
      });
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

  testWidgets('denied prompt shows the failure sheet and Retry re-prompts', (
    tester,
  ) async {
    final harness = await pumpScreen(tester);
    harness.binding.allowAuth = false;

    await tester.tap(find.text('Fingerprint Scan'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await tester.pumpAndSettle();

    expect(harness.binding.authCalls, 1);
    expect(harness.binding.enabled, isFalse);
    expect(harness.apiClient.postedPaths, isEmpty);
    expect(find.text('Biometrics Failed'), findsOneWidget);
    expect(find.text('Home'), findsNothing);

    await tester.tap(
      find.descendant(
        of: find.byType(BiometricResultBottomSheet),
        matching: find.text('Retry'),
      ),
    );
    await tester.pumpAndSettle();

    expect(harness.binding.authCalls, 2);
    expect(find.text('Biometrics Failed'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('unavailable device shows the failure sheet', (tester) async {
    final harness = await pumpScreen(tester);
    harness.binding.available = false;

    await tester.tap(find.text('Fingerprint Scan'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await tester.pumpAndSettle();

    expect(harness.binding.authCalls, 0);
    expect(find.text('Biometrics Failed'), findsOneWidget);
    expect(find.text('Home'), findsNothing);

    await tester.pumpWidget(const SizedBox());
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

  testWidgets('Not Right Now defers enrollment and routes home', (
    tester,
  ) async {
    final harness = await pumpScreen(tester);

    await tester.tap(find.text('Not Right Now'));
    await tester.pumpAndSettle();

    expect(AppGlobals.biometricsSkipped, isTrue);
    expect(harness.binding.authCalls, 0);
    expect(find.text('Home'), findsOneWidget);
  });
}

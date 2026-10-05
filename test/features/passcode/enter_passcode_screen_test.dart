import 'package:bonde/core/config/app_config.dart';
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/network/dio_provider.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/storage/token_storage.dart';
import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/passcode/data/passcode_repository.dart';
import 'package:bonde/features/passcode/presentation/enter_passcode_screen.dart';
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

class _RecordingApiClient extends ApiClient {
  _RecordingApiClient(TokenStorage tokenStorage)
    : super(DioProvider(config: _kConfig, tokenStorage: tokenStorage));

  final List<Map<String, dynamic>> postedBodies = <Map<String, dynamic>>[];
  final List<String> postedPaths = <String>[];
  Object? nextError;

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
    final error = nextError;
    if (error != null) throw error;
    final result = Response<T>(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
      data: <String, dynamic>{'valid': true} as T,
    );
    await null;
    return result;
  }
}

ApiFailure _serverLockout() => const ApiFailure(
  kind: FailureKind.unauthorized,
  statusCode: 401,
  message: 'Passcode is incorrect',
);

class _FakeBiometricService implements BiometricService {
  bool allowScan = false;
  int authCalls = 0;
  String? lastReason;

  @override
  Future<bool> isBiometricAvailable() async => allowScan;

  @override
  Future<bool> authenticate({required String reason}) async {
    authCalls += 1;
    lastReason = reason;
    return allowScan;
  }

  @override
  Future<bool> isBiometricEnabled() async => allowScan;

  @override
  Future<void> setBiometricEnabled(bool enabled) async {}
}

class _Harness {
  _Harness() {
    tokenStorage = _InMemoryTokenStorage();
    apiClient = _RecordingApiClient(tokenStorage);
    biometric = _FakeBiometricService();
  }

  late final _InMemoryTokenStorage tokenStorage;
  late final _RecordingApiClient apiClient;
  late final _FakeBiometricService biometric;

  String? validated;

  late final GoRouter router;

  void build({void Function(String)? onValidated}) {
    router = GoRouter(
      initialLocation: AppRoutes.enterPasscode,
      routes: [
        GoRoute(
          path: AppRoutes.enterPasscode,
          builder: (_, _) => EnterPasscodeScreen(
            onValidated:
                onValidated ??
                (code) {
                  validated = code;
                },
          ),
        ),
      ],
    );
  }
}

void main() {
  Future<_Harness> pumpScreen(WidgetTester tester) async {
    setDesignSize(tester);
    mockImageAssets(tester);
    if (!getIt.isRegistered<UiFeedbackService>()) {
      getIt.registerLazySingleton<UiFeedbackService>(UiFeedbackService.new);
    }
    final harness = _Harness();
    getIt.registerLazySingleton<ApiClient>(() => harness.apiClient);
    getIt.registerLazySingleton<PasscodeRepository>(
      () => PasscodeRepository(harness.apiClient),
    );
    getIt.registerLazySingleton<BiometricService>(() => harness.biometric);
    harness.build();
    addTearDown(() {
      getIt.unregister<ApiClient>();
      getIt.unregister<PasscodeRepository>();
      getIt.unregister<BiometricService>();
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

  Future<void> tapDigits(WidgetTester tester, String digits) async {
    for (int i = 0; i < digits.length; i++) {
      await tester.tap(find.text(digits[i]));
      await tester.pump();
    }
  }

  Future<void> tapScan(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('passcode-scan-button')));
    await tester.pump();
  }

  BoxDecoration dotDecoration(WidgetTester tester, int index) =>
      tester
              .widget<AnimatedContainer>(
                find.byType(AnimatedContainer).at(index),
              )
              .decoration
          as BoxDecoration;

  testWidgets('renders title, reason, keypad, scan asset and back button', (
    tester,
  ) async {
    await pumpScreen(tester);

    expect(find.text('Enter Passcode'), findsOneWidget);
    expect(
      find.text('Passcode is required to complete the transaction'),
      findsOneWidget,
    );
    for (final digit in ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9']) {
      expect(find.text(digit), findsOneWidget);
    }
    final image = tester.widget<Image>(
      find.byWidgetPredicate((w) => w is Image && w.image is AssetImage),
    );
    expect(
      (image.image as AssetImage).assetName,
      'assets/icons/passcode/scan.png',
    );
    expect(find.byIcon(Icons.backspace_outlined), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back_ios_new), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a completed passcode calls the validate endpoint', (
    tester,
  ) async {
    final harness = await pumpScreen(tester);

    await tapDigits(tester, '1234');
    await tester.pump();

    expect(harness.apiClient.postedPaths, contains('/passcode/validate'));
    expect(harness.apiClient.postedBodies.last['passcode'], '1234');
    expect(
      harness.apiClient.postedPaths
          .where((p) => p == '/passcode/validate')
          .length,
      1,
    );
  });

  testWidgets(
    'a valid passcode shows a green flash then resets without navigating',
    (tester) async {
      final harness = await pumpScreen(tester);

      await tapDigits(tester, '1234');
      await tester.pump();

      // Green confirmation flash while the digits are still entered.
      for (int i = 0; i < 4; i++) {
        expect(dotDecoration(tester, i).color, Brand.success);
      }
      expect(find.text('Enter Passcode'), findsOneWidget);
      expect(harness.validated, '1234');

      // After the flash the dots reset for another attempt.
      await tester.pump(const Duration(milliseconds: 700));
      for (int i = 0; i < 4; i++) {
        expect(dotDecoration(tester, i).color, Colors.transparent);
      }
      expect(find.text('Enter Passcode'), findsOneWidget);
      // Still the passcode that was just verified. Resetting before invoking
      // the callback used to hand the transaction flow an empty string.
      expect(harness.validated, '1234');
    },
  );

  testWidgets(
    'an invalid passcode flags the error and surfaces the server message',
    (tester) async {
      final harness = await pumpScreen(tester);
      harness.apiClient.nextError = _serverLockout();

      await tapDigits(tester, '1234');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Passcode is incorrect'), findsOneWidget);
      for (int i = 0; i < 4; i++) {
        expect(dotDecoration(tester, i).color, Brand.error);
      }

      // Error clears and the dots reset after a beat.
      await tester.pump(const Duration(milliseconds: 700));
      for (int i = 0; i < 4; i++) {
        expect(dotDecoration(tester, i).color, Colors.transparent);
      }
      // Let the snackbar's auto-dismiss timer elapse.
      await tester.pump(const Duration(seconds: 4));
    },
  );

  testWidgets('a passed biometric scan confirms without calling validate', (
    tester,
  ) async {
    final harness = await pumpScreen(tester);
    harness.biometric.allowScan = true;

    await tapScan(tester);
    await tester.pump(const Duration(milliseconds: 300));

    expect(harness.biometric.authCalls, 1);
    expect(harness.biometric.lastReason, 'Confirm your identity to continue');
    expect(harness.apiClient.postedPaths, isEmpty);
    for (int i = 0; i < 4; i++) {
      expect(dotDecoration(tester, i).color, Brand.success);
    }
    await tester.pump(const Duration(milliseconds: 700));
  });

  testWidgets('a failed scan shows the error state and never navigates', (
    tester,
  ) async {
    final harness = await pumpScreen(tester);
    harness.biometric.allowScan = false;

    await tapScan(tester);
    await tester.pump(const Duration(milliseconds: 300));

    expect(harness.biometric.authCalls, 1);
    expect(
      find.text('Biometric authentication failed. Please try again.'),
      findsOneWidget,
    );
    for (int i = 0; i < 4; i++) {
      expect(dotDecoration(tester, i).color, Brand.error);
    }
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(seconds: 4));
  });
}

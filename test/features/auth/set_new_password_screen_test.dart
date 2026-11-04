import 'package:bonde/core/config/app_config.dart';
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/network/dio_provider.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/storage/token_storage.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/features/auth/data/auth_bloc.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/auth/presentation/set_new_password_screen.dart';
import 'package:bonde/features/passcode/data/passcode_repository.dart';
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

/// [ApiClient] that never touches the network: records the reset-password
/// payload and returns the canned 200 `{ status: 'success' }` response.
class _RecordingApiClient extends ApiClient {
  _RecordingApiClient(this.tokenStorage)
    : super(DioProvider(config: _kConfig, tokenStorage: tokenStorage));

  final _InMemoryTokenStorage tokenStorage;
  final List<Map<String, dynamic>> patchBodies = <Map<String, dynamic>>[];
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
      data: <String, dynamic>{'userId': 'u-1', 'email': 'a@b.co'} as T,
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
    final result = Response<T>(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
      data: <String, dynamic>{'status': 'sent'} as T,
    );
    await null;
    return result;
  }

  @override
  Future<Response<T>> patch<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
    bool showProcessing = true,
  }) async {
    if (data is Map<String, dynamic>) patchBodies.add(data);
    final error = nextError;
    if (error != null) throw error;
    final result = Response<T>(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
      data: <String, dynamic>{'status': 'success'} as T,
    );
    await null;
    return result;
  }
}

class _Harness {
  _Harness() {
    tokenStorage = _InMemoryTokenStorage();
    apiClient = _RecordingApiClient(tokenStorage);
    session = // A sign-in now settles the same two stages a cold start does, so the
        // passcode answer has to be answerable.
        session = SessionCubit(
          tokenStorage: tokenStorage,
          apiClient: apiClient,
          passcodeRepository: PasscodeRepository(apiClient),
        );
    bloc = AuthBloc(api: apiClient, session: session);
  }

  late _InMemoryTokenStorage tokenStorage;
  late _RecordingApiClient apiClient;
  late SessionCubit session;
  late AuthBloc bloc;

  late final GoRouter router;

  void build(WidgetTester tester) {
    router = GoRouter(
      initialLocation:
          '${AppRoutes.resetPassword}/${Uri.encodeComponent('reset-token-123')}',
      routes: [
        GoRoute(
          path: '${AppRoutes.resetPassword}/:resetToken',
          builder: (_, state) => SetNewPasswordScreen(
            resetToken: Uri.decodeComponent(
              state.pathParameters['resetToken']!,
            ),
            bloc: bloc,
          ),
        ),
        GoRoute(
          path: AppRoutes.login,
          builder: (_, _) => const Scaffold(body: Center(child: Text('Login'))),
        ),
      ],
    );
  }
}

void main() {
  Future<_Harness> pumpSetNewPassword(WidgetTester tester) async {
    setDesignSize(tester);
    mockImageAssets(tester);
    if (!getIt.isRegistered<UiFeedbackService>()) {
      getIt.registerLazySingleton<UiFeedbackService>(UiFeedbackService.new);
    }
    final _Harness harness = _Harness();
    harness.build(tester);
    addTearDown(() {
      harness.session.close();
      harness.bloc.close();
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

  FilledButton changePasswordButton(WidgetTester tester) =>
      tester.widget<FilledButton>(find.byType(FilledButton));

  Future<void> fillPasswords(
    WidgetTester tester, {
    required String password,
    required String confirm,
  }) async {
    await tester.enterText(find.byType(TextField).at(0), password);
    await tester.enterText(find.byType(TextField).at(1), confirm);
    await tester.pump();
  }

  testWidgets('renders title, subtitle, password fields and button', (
    tester,
  ) async {
    await pumpSetNewPassword(tester);

    expect(find.byType(Image), findsWidgets);
    expect(find.text('Set New Password'), findsOneWidget);
    expect(
      find.text('Choose a password with at least 8 characters.'),
      findsOneWidget,
    );
    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.text('Change Password'), findsOneWidget);
    expect(find.byIcon(Icons.visibility_off_outlined), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('password visibility toggles work per field', (tester) async {
    await pumpSetNewPassword(tester);

    TextField passwordField() =>
        tester.widget<TextField>(find.byType(TextField).at(0));
    TextField confirmField() =>
        tester.widget<TextField>(find.byType(TextField).at(1));

    expect(passwordField().obscureText, isTrue);
    expect(confirmField().obscureText, isTrue);

    await tester.tap(find.byIcon(Icons.visibility_off_outlined).first);
    await tester.pump();
    expect(passwordField().obscureText, isFalse);
    expect(confirmField().obscureText, isTrue);

    await tester.tap(find.byIcon(Icons.visibility_outlined).first);
    await tester.pump();
    expect(passwordField().obscureText, isTrue);

    await tester.tap(find.byIcon(Icons.visibility_off_outlined).last);
    await tester.pump();
    expect(confirmField().obscureText, isFalse);
  });

  testWidgets('mismatched passwords show error and never patch', (
    tester,
  ) async {
    final harness = await pumpSetNewPassword(tester);
    await fillPasswords(tester, password: 'newpass123', confirm: 'different99');
    expect(changePasswordButton(tester).enabled, isFalse);

    await tester.tap(find.widgetWithText(BondeButton, 'Change Password'));
    await tester.pump();
    expect(find.text('Passwords do not match'), findsOneWidget);
    expect(harness.apiClient.patchBodies, isEmpty);
  });

  testWidgets('short password shows strength error and never patches', (
    tester,
  ) async {
    final harness = await pumpSetNewPassword(tester);
    await fillPasswords(tester, password: 'short', confirm: 'short');
    expect(changePasswordButton(tester).enabled, isFalse);

    await tester.tap(find.widgetWithText(BondeButton, 'Change Password'));
    await tester.pump();
    expect(find.text('Password must be at least 8 characters'), findsWidgets);
    expect(harness.apiClient.patchBodies, isEmpty);
  });

  testWidgets(
    'valid matching passwords patch reset-password and route to login',
    (tester) async {
      final harness = await pumpSetNewPassword(tester);
      await fillPasswords(
        tester,
        password: 'newpass123',
        confirm: 'newpass123',
      );
      expect(changePasswordButton(tester).enabled, isTrue);

      await tester.tap(find.widgetWithText(BondeButton, 'Change Password'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 600));

      expect(harness.apiClient.patchBodies, hasLength(1));
      expect(harness.apiClient.patchBodies.single, <String, dynamic>{
        'token': 'reset-token-123',
        'newPassword': 'newpass123',
      });
      expect(find.text('Login'), findsOneWidget);
    },
  );

  testWidgets('server failure surfaces the message', (tester) async {
    final harness = await pumpSetNewPassword(tester);
    harness.apiClient.nextError = const ApiFailure(
      kind: FailureKind.validation,
      message: 'Invalid or expired token',
    );
    await fillPasswords(tester, password: 'newpass123', confirm: 'newpass123');

    await tester.tap(find.widgetWithText(BondeButton, 'Change Password'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Invalid or expired token'), findsOneWidget);
    expect(find.text('Login'), findsNothing);
  });
}

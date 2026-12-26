import 'package:bonde/core/config/app_config.dart';
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/network/dio_provider.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/storage/token_storage.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/data/auth_bloc.dart';
import 'package:bonde/features/auth/presentation/forgot_password_screen.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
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

/// [ApiClient] that never touches the network: records payloads and returns
/// the canned 200 `{ status: 'sent' }` response for forgot-password.
class _RecordingApiClient extends ApiClient {
  _RecordingApiClient(this.tokenStorage)
    : super(DioProvider(config: _kConfig, tokenStorage: tokenStorage));

  final _InMemoryTokenStorage tokenStorage;
  final List<Map<String, dynamic>> postedBodies = <Map<String, dynamic>>[];
  Object? nextError;
  Object? responseBody = <String, dynamic>{'status': 'sent'};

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
    if (data is Map<String, dynamic>) postedBodies.add(data);
    final error = nextError;
    if (error != null) throw error;
    final result = Response<T>(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
      data: responseBody as T,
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
      initialLocation: AppRoutes.forgotPassword,
      routes: [
        GoRoute(
          path: AppRoutes.forgotPassword,
          builder: (_, _) => ForgotPasswordScreen(bloc: bloc),
        ),
        GoRoute(
          path: AppRoutes.login,
          builder: (_, _) => const Scaffold(body: Center(child: Text('Login'))),
        ),
        GoRoute(
          path: '${AppRoutes.verifyResetOtp}/:email',
          builder: (_, state) => Scaffold(
            body: Center(
              child: Text('Enter Code ${state.pathParameters['email']}'),
            ),
          ),
        ),
      ],
    );
  }
}

void main() {
  Future<_Harness> pumpForgotPassword(WidgetTester tester) async {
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

  testWidgets('renders title, subtitle, email field, button and footer', (
    tester,
  ) async {
    await pumpForgotPassword(tester);

    expect(find.byType(Image), findsWidgets);
    expect(find.text('Reset Password'), findsOneWidget);
    expect(
      find.text(
        'Enter your registered email. We will send you a code to reset your password.',
      ),
      findsOneWidget,
    );
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Send Code'), findsOneWidget);
    expect(find.text('Back to '), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('invalid email shows inline error and never posts', (
    tester,
  ) async {
    final harness = await pumpForgotPassword(tester);
    await tester.enterText(find.byType(TextField), 'not-an-email');
    await tester.pump();

    expect(find.text('Enter a valid email'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Send Code'));
    await tester.pump();
    expect(harness.apiClient.postedBodies, isEmpty);
  });

  testWidgets('valid email posts forgot-password and routes to OTP screen', (
    tester,
  ) async {
    final harness = await pumpForgotPassword(tester);
    await tester.enterText(find.byType(TextField), 'amina@bonde.app');
    await tester.pump();

    await tester.tap(find.widgetWithText(FilledButton, 'Send Code'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 600));

    expect(harness.apiClient.postedBodies, hasLength(1));
    expect(harness.apiClient.postedBodies.single, <String, dynamic>{
      'email': 'amina@bonde.app',
    });
    expect(find.text('Enter Code amina@bonde.app'), findsOneWidget);
  });

  testWidgets('failure surfaces the server message', (tester) async {
    final harness = await pumpForgotPassword(tester);
    harness.apiClient.nextError = const ApiFailure(
      kind: FailureKind.validation,
      message: 'Something went wrong',
    );

    await tester.enterText(find.byType(TextField), 'amina@bonde.app');
    await tester.pump();

    await tester.tap(find.widgetWithText(FilledButton, 'Send Code'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Something went wrong'), findsOneWidget);
    expect(find.text('Enter Code amina@bonde.app'), findsNothing);
  });

  testWidgets('Back to Login navigates to login', (tester) async {
    await pumpForgotPassword(tester);

    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    expect(find.text('Login'), findsOneWidget);
  });
  testWidgets('unconfirmed reset request is retryable and does not navigate', (
    tester,
  ) async {
    final harness = await pumpForgotPassword(tester);
    harness.apiClient.responseBody = <String, dynamic>{};
    await tester.enterText(find.byType(TextField), 'audit@example.com');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Send Code'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'We could not confirm that a reset code was sent. Please try again.',
      ),
      findsOneWidget,
    );
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Send Code'))
          .onPressed,
      isNotNull,
    );
    expect(harness.apiClient.postedBodies, hasLength(1));
  });
}

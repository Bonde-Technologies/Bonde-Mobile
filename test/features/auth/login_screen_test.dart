import 'package:bonde/core/config/app_config.dart';
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/constants/endpoints.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/models/session_state.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/network/dio_provider.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/storage/token_storage.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/core/widgets/bonde_text_field.dart';
import 'package:bonde/features/auth/data/auth_bloc.dart';
import 'package:bonde/features/auth/presentation/login_screen.dart';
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

/// [ApiClient] that never touches the network: records login payloads and
/// returns the canned 200 `{ accessToken, refreshToken, expiresIn }` response.
class _RecordingApiClient extends ApiClient {
  _RecordingApiClient(this.tokenStorage)
    : super(DioProvider(config: _kConfig, tokenStorage: tokenStorage));

  final _InMemoryTokenStorage tokenStorage;
  final List<Map<String, dynamic>> postedBodies = <Map<String, dynamic>>[];
  Object? nextError;

  /// When false (default) the canned `/profile` reports an unverified phone.
  /// A login must reach home regardless; the dashboard banner is what asks.
  bool phoneVerified = false;

  /// When true, `/auth/login` answers 200 with an MFA challenge and no tokens,
  /// exactly as the backend does for a second-factor account.
  bool mfaRequired = false;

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
          (path == Endpoints.passcode
                  ? <String, dynamic>{'hasPasscode': true}
                  : <String, dynamic>{
                      'id': 'u-1',
                      'email': 'amina@bonde.app',
                      'phone': '0800111222',
                      'emailVerified': true,
                      'phoneVerified': phoneVerified,
                      'role': 'USER',
                    })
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
    if (data is Map<String, dynamic>) postedBodies.add(data);
    final error = nextError;
    if (error != null) throw error;
    final body = mfaRequired && path != Endpoints.authLoginMfa
        ? <String, dynamic>{
            'mfaRequired': true,
            'challengeId': 'challenge-1',
            'expiresIn': 300,
          }
        : <String, dynamic>{
            'accessToken': 'access-token-123',
            'refreshToken': 'refresh-token-123',
            'expiresIn': 900,
          };
    final result = Response<T>(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
      data: body as T,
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
      initialLocation: AppRoutes.login,
      routes: [
        GoRoute(
          path: AppRoutes.login,
          builder: (_, _) => LoginScreen(bloc: bloc),
        ),
        GoRoute(
          path: AppRoutes.register,
          builder: (_, _) =>
              const Scaffold(body: Center(child: Text('Sign Up'))),
        ),
        GoRoute(
          path: AppRoutes.forgotPassword,
          builder: (_, _) =>
              const Scaffold(body: Center(child: Text('Forgot Password'))),
        ),
        GoRoute(
          path: AppRoutes.verifyEmail,
          builder: (_, _) =>
              const Scaffold(body: Center(child: Text('Email Verification'))),
        ),
        GoRoute(
          path: AppRoutes.phoneVerification,
          builder: (_, _) =>
              const Scaffold(body: Center(child: Text('Phone Verification'))),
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
  Future<_Harness> pumpLogin(WidgetTester tester) async {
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

  Future<void> fillValidForm(WidgetTester tester) async {
    await tester.enterText(find.byType(TextField).at(0), 'amina@bonde.app');
    await tester.enterText(find.byType(TextField).at(1), 'hunter2.secure');
    await tester.pump();
  }

  testWidgets('renders title, subtitle, fields, login button and footer', (
    tester,
  ) async {
    await pumpLogin(tester);

    expect(find.byType(Image), findsWidgets);
    expect(find.text('Welcome Back'), findsOneWidget);
    expect(
      find.text('Sign in to manage your AI finance agents'),
      findsOneWidget,
    );
    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.text('Forgot Password?'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
    expect(find.text("Don't have an account? "), findsOneWidget);
    expect(find.text('Sign Up'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('password visibility toggle works', (tester) async {
    await pumpLogin(tester);

    TextField passwordField() =>
        tester.widget<TextField>(find.byType(TextField).at(1));
    expect(passwordField().obscureText, isTrue);

    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(passwordField().obscureText, isFalse);
    expect(find.byTooltip('Hide password'), findsOneWidget);
  });

  testWidgets('an unverified phone does not redirect the login away from home', (
    tester,
  ) async {
    final harness = await pumpLogin(tester);
    // The profile reports an unverified phone. Signing in must still land on
    // the dashboard: only registration asks for a phone, and from there on the
    // banner is the trigger.
    expect(harness.apiClient.phoneVerified, isFalse);

    await fillValidForm(tester);

    await tester.tap(find.widgetWithText(FilledButton, 'Login'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 600));

    expect(harness.apiClient.postedBodies, hasLength(1));
    expect(harness.apiClient.postedBodies.single, <String, dynamic>{
      'email': 'amina@bonde.app',
      'password': 'hunter2.secure',
    });
    expect(find.text('Phone Verification'), findsNothing);
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('valid login with a verified phone routes straight to home', (
    tester,
  ) async {
    final harness = await pumpLogin(tester);
    harness.apiClient.phoneVerified = true;
    await fillValidForm(tester);

    await tester.tap(find.widgetWithText(FilledButton, 'Login'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 600));

    expect(harness.apiClient.postedBodies, hasLength(1));
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('unverified email (403) routes to email verification', (
    tester,
  ) async {
    final harness = await pumpLogin(tester);
    harness.apiClient.nextError = const ApiFailure(
      kind: FailureKind.unauthorized,
      statusCode: 403,
      message: 'Email not verified',
    );
    await fillValidForm(tester);

    await tester.tap(find.widgetWithText(FilledButton, 'Login'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Email Verification'), findsOneWidget);
    // Credentials are stashed so verify-email auto-logins (no second login).
    expect(AppGlobals.pendingAutoLogin?.email, 'amina@bonde.app');
    expect(AppGlobals.pendingAutoLogin?.password, 'hunter2.secure');
    addTearDown(() => AppGlobals.pendingAutoLogin = null);
  });

  testWidgets('invalid fields show inline errors and never posts', (
    tester,
  ) async {
    final harness = await pumpLogin(tester);
    await tester.enterText(find.byType(TextField).at(0), 'not-an-email');
    await tester.pump();

    expect(find.text('Enter a valid email'), findsOneWidget);
    expect(harness.apiClient.postedBodies, isEmpty);

    await tester.enterText(find.byType(TextField).at(1), 'hunter2.secure');
    await tester.pump();

    expect(find.text('Enter a valid email'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Login'));
    await tester.pump();
    expect(harness.apiClient.postedBodies, isEmpty);
  });

  testWidgets('login failure surfaces the server message', (tester) async {
    final harness = await pumpLogin(tester);
    harness.apiClient.nextError = const ApiFailure(
      kind: FailureKind.unauthorized,
      message: 'Invalid credentials',
    );

    await fillValidForm(tester);

    await tester.tap(find.widgetWithText(FilledButton, 'Login'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Invalid credentials'), findsOneWidget);
    expect(find.text('Home'), findsNothing);
  });

  testWidgets('2FA challenge accepts a code before creating a session', (
    tester,
  ) async {
    final harness = await pumpLogin(tester);
    harness.apiClient.mfaRequired = true;
    await fillValidForm(tester);

    await tester.tap(find.widgetWithText(FilledButton, 'Login'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 600));

    // The password was accepted — the app must not imply it was wrong.
    expect(find.text('Two-factor authentication'), findsOneWidget);
    expect(find.text('Invalid credentials'), findsNothing);

    // No tokens were issued, so nothing may be treated as a session...
    expect(harness.tokenStorage.accessToken, isNull);
    expect(harness.tokenStorage.refreshToken, isNull);
    // ...and no route change or stashed credentials for a flow that will
    // never complete.
    expect(find.text('Home'), findsNothing);
    expect(find.text('Email Verification'), findsNothing);
    expect(AppGlobals.pendingAutoLogin, isNull);

    expect(harness.bloc.state, isA<AuthTwoFactorRequired>());
    await tester.enterText(
      find.descendant(
        of: find.widgetWithText(BondeTextField, 'Authentication code'),
        matching: find.byType(TextField),
      ),
      '123456',
    );
    await tester.tap(find.widgetWithText(BondeButton, 'Verify'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(harness.apiClient.postedBodies.last, {
      'challengeId': 'challenge-1',
      'code': '123456',
    });
    expect(harness.tokenStorage.accessToken, 'access-token-123');
    expect(harness.session.state, isA<SessionAuthenticated>());
    expect((harness.session.state as SessionAuthenticated).passcodeSet, isTrue);
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('forgot password links to forgot-password route', (tester) async {
    await pumpLogin(tester);

    await tester.tap(find.text('Forgot Password?'));
    await tester.pumpAndSettle();

    expect(find.text('Forgot Password'), findsOneWidget);
  });

  testWidgets('tap on Sign Up navigates to register', (tester) async {
    await pumpLogin(tester);

    await tester.tap(find.text('Sign Up'));
    await tester.pumpAndSettle();

    expect(find.text('Sign Up'), findsWidgets);
  });
}

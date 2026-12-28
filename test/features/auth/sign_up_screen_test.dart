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
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/auth/presentation/sign_up_screen.dart';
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

/// [ApiClient] that never touches the network: records register payloads and
/// returns the canned 201 `{ status, registrationToken }` response.
class _RecordingApiClient extends ApiClient {
  _RecordingApiClient(this.tokenStorage)
    : super(DioProvider(config: _kConfig, tokenStorage: tokenStorage));

  final _InMemoryTokenStorage tokenStorage;
  final List<Map<String, dynamic>> postedBodies = <Map<String, dynamic>>[];
  Object? nextError;
  bool missingToken = false;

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
      statusCode: 201,
      data:
          <String, dynamic>{
                'status': 'pending',
                'registrationToken': missingToken ? '   ' : 'reg-token-123',
              }
              as T,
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
      initialLocation: AppRoutes.register,
      routes: [
        GoRoute(
          path: AppRoutes.register,
          builder: (_, _) => SignUpScreen(bloc: bloc),
        ),
        GoRoute(
          path: AppRoutes.verifyEmail,
          builder: (_, _) =>
              const Scaffold(body: Center(child: Text('Verify Email'))),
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
  Future<_Harness> pumpSignUp(WidgetTester tester) async {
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
    await tester.enterText(find.byType(TextField).at(0), 'Amina Sule');
    await tester.enterText(find.byType(TextField).at(1), 'amina@bonde.app');
    await tester.enterText(find.byType(TextField).at(2), 'hunter2.secure');
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
  }

  testWidgets('renders logo, fields, submit button and sign-in footer', (
    tester,
  ) async {
    await pumpSignUp(tester);

    expect(find.byType(Image), findsWidgets);
    expect(find.text('Sign Up'), findsNWidgets(2)); // headline + button label
    expect(find.text("Let's Create your account"), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(3));
    expect(find.text('Already have an account? '), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('password visibility toggle works', (tester) async {
    await pumpSignUp(tester);

    TextField passwordField() =>
        tester.widget<TextField>(find.byType(TextField).at(2));
    expect(passwordField().obscureText, isTrue);

    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(passwordField().obscureText, isFalse);
    expect(find.byTooltip('Hide password'), findsOneWidget);
  });

  testWidgets(
    'valid + agreed submit posts register and routes to verify-email',
    (tester) async {
      final harness = await pumpSignUp(tester);
      await fillValidForm(tester);

      await tester.tap(find.widgetWithText(FilledButton, 'Sign Up'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 600));

      expect(harness.apiClient.postedBodies, hasLength(1));
      expect(harness.apiClient.postedBodies.single, <String, dynamic>{
        'fullName': 'Amina Sule',
        'email': 'amina@bonde.app',
        'password': 'hunter2.secure',
      });
      expect(find.text('Verify Email'), findsOneWidget);
    },
  );

  testWidgets('invalid fields show inline errors and never posts', (
    tester,
  ) async {
    final harness = await pumpSignUp(tester);
    await tester.enterText(find.byType(TextField).at(0), ' ');
    await tester.enterText(find.byType(TextField).at(1), 'not-an-email');
    await tester.enterText(find.byType(TextField).at(2), 'short');
    await tester.pump();

    expect(find.text('Name is required'), findsOneWidget);
    expect(find.text('Enter a valid email'), findsOneWidget);
    expect(find.text('Password must be at least 8 characters'), findsOneWidget);
    expect(harness.apiClient.postedBodies, isEmpty);
  });

  testWidgets('submitting without terms agreement is blocked', (tester) async {
    final harness = await pumpSignUp(tester);
    await tester.enterText(find.byType(TextField).at(0), 'Amina Sule');
    await tester.enterText(find.byType(TextField).at(1), 'amina@bonde.app');
    await tester.enterText(find.byType(TextField).at(2), 'hunter2.secure');
    await tester.pump();

    expect(find.text('Please accept the terms to continue'), findsOneWidget);
    expect(harness.apiClient.postedBodies, isEmpty);
  });

  testWidgets('register failure surfaces the server message', (tester) async {
    final harness = await pumpSignUp(tester);
    harness.apiClient.nextError = const ApiFailure(
      kind: FailureKind.validation,
      message: 'Email already registered',
    );

    await fillValidForm(tester);

    await tester.tap(find.widgetWithText(FilledButton, 'Sign Up'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Email already registered'), findsOneWidget);
    expect(find.text('Verify Email'), findsNothing);
  });

  testWidgets(
    'missing registration token shows error and permits a successful retry',
    (tester) async {
      final harness = await pumpSignUp(tester);
      harness.apiClient.missingToken = true;
      await fillValidForm(tester);
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Sign Up'));
      await tester.tap(find.widgetWithText(FilledButton, 'Sign Up'));
      await tester.pumpAndSettle();
      expect(
        find.text('We could not start verification. Please try again.'),
        findsOneWidget,
      );
      expect(find.text('Verify Email'), findsNothing);
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Sign Up'))
            .onPressed,
        isNotNull,
      );
      harness.apiClient.missingToken = false;
      await tester.tap(find.widgetWithText(FilledButton, 'Sign Up'));
      await tester.pumpAndSettle();
      expect(harness.apiClient.postedBodies, hasLength(2));
      expect(find.text('Verify Email'), findsOneWidget);
    },
  );

  testWidgets('tap on Sign In navigates to login', (tester) async {
    await pumpSignUp(tester);

    await tester.ensureVisible(find.text('Sign In'));
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Login'), findsOneWidget);
  });
}

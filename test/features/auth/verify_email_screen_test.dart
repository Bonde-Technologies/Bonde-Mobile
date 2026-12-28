import 'package:bonde/core/config/app_config.dart';
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/constants/endpoints.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/network/dio_provider.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/storage/token_storage.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/data/auth_bloc.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/auth/presentation/verify_email_screen.dart';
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
/// canned responses — `{ status: 'verified' }` for verify-email, a fresh
/// `{ status: 'sent', registrationToken }` for resend-verification-otp and a
/// token bundle for login.
class _RecordingApiClient extends ApiClient {
  _RecordingApiClient(this.tokenStorage)
    : super(DioProvider(config: _kConfig, tokenStorage: tokenStorage));

  final _InMemoryTokenStorage tokenStorage;
  final List<Map<String, dynamic>> postedBodies = <Map<String, dynamic>>[];
  final List<String> postedPaths = <String>[];
  Object? nextError;
  Object? resendToken = 'reg-token-123';
  bool verifiedReply = true;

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
                'phoneVerified': false,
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
    final Map<String, dynamic> body = switch (path) {
      Endpoints.authResendVerificationOtp => <String, dynamic>{
        'status': 'sent',
        'registrationToken': resendToken,
      },
      Endpoints.authLogin => <String, dynamic>{
        'accessToken': 'access-token-123',
        'refreshToken': 'refresh-token-123',
        'expiresIn': 900,
      },
      _ => <String, dynamic>{'verified': verifiedReply},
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

  void build(WidgetTester tester, {String? registrationToken}) {
    final tokenParam = registrationToken == null
        ? ''
        : '&token=${Uri.encodeQueryComponent(registrationToken)}';
    router = GoRouter(
      initialLocation:
          '${AppRoutes.verifyEmail}?email=amina@bonde.app$tokenParam',
      routes: [
        GoRoute(
          path: AppRoutes.verifyEmail,
          builder: (_, state) => VerifyEmailScreen(
            clock: tester.binding.clock.now,
            email: state.uri.queryParameters['email'] ?? '',
            registrationToken: state.uri.queryParameters['token'],
            bloc: bloc,
          ),
        ),
        GoRoute(
          path: AppRoutes.login,
          builder: (_, _) => const Scaffold(body: Center(child: Text('Login'))),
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
  Future<_Harness> pumpScreen(
    WidgetTester tester, {
    String? registrationToken,
  }) async {
    setDesignSize(tester);
    mockImageAssets(tester);
    if (!getIt.isRegistered<UiFeedbackService>()) {
      getIt.registerLazySingleton<UiFeedbackService>(UiFeedbackService.new);
    }
    AppGlobals.pendingAutoLogin = null;
    final _Harness harness = _Harness();
    harness.build(tester, registrationToken: registrationToken);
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

  Future<void> fillDigits(WidgetTester tester, String digits) async {
    for (int i = 0; i < digits.length; i++) {
      await tester.enterText(find.byType(TextField).at(i), digits[i]);
    }
    await tester.pump();
  }

  testWidgets(
    'renders title, subtitle with email, fields, button and countdown',
    (tester) async {
      await pumpScreen(tester, registrationToken: 'reg-token');
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(Image), findsWidgets);
      expect(find.text('Verify Your Email'), findsOneWidget);
      expect(
        find.textContaining('amina@bonde.app', findRichText: true),
        findsOneWidget,
      );
      expect(find.byType(TextField), findsNWidgets(4));
      expect(find.text('Verify'), findsOneWidget);
      expect(
        find.textContaining('Resend code in 0:59', findRichText: true),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('no registration token auto-requests the OTP on arrival', (
    tester,
  ) async {
    final harness = await pumpScreen(tester);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 600));

    expect(
      harness.apiClient.postedPaths,
      contains(Endpoints.authResendVerificationOtp),
    );
    expect(harness.apiClient.postedBodies.first, <String, dynamic>{
      'email': 'amina@bonde.app',
    });
    // The one-time token from the resend response unblocks the Verify button.
    await fillDigits(tester, '8201');
    FilledButton verifyButton() =>
        tester.widget<FilledButton>(find.byType(FilledButton));
    expect(verifyButton().enabled, isTrue);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Verify stays disabled until all digits are entered', (
    tester,
  ) async {
    final harness = await pumpScreen(tester, registrationToken: 'reg-token');

    FilledButton verifyButton() =>
        tester.widget<FilledButton>(find.byType(FilledButton));
    expect(verifyButton().enabled, isFalse);

    await tester.tap(find.widgetWithText(FilledButton, 'Verify'));
    await tester.pump();
    expect(harness.apiClient.postedBodies, isEmpty);

    await fillDigits(tester, '8201');
    expect(verifyButton().enabled, isTrue);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'valid submit posts token and code then routes to login without creds',
    (tester) async {
      final harness = await pumpScreen(tester, registrationToken: 'reg-token');
      await fillDigits(tester, '8201');

      await tester.tap(find.widgetWithText(FilledButton, 'Verify'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 600));

      expect(harness.apiClient.postedPaths, hasLength(1));
      expect(harness.apiClient.postedPaths.single, Endpoints.authVerifyEmail);
      expect(harness.apiClient.postedBodies.single, <String, dynamic>{
        'token': 'reg-token',
        'code': '8201',
      });
      // No stashed register credentials → land on login to sign back in.
      expect(find.text('Login'), findsOneWidget);
      expect(find.text('Home'), findsNothing);
    },
  );

  testWidgets('with stashed creds auto-logs-in and continues the phone gate', (
    tester,
  ) async {
    final harness = await pumpScreen(tester, registrationToken: 'reg-token');
    AppGlobals.pendingAutoLogin = (
      email: 'amina@bonde.app',
      password: 'hunter2.secure',
    );
    await fillDigits(tester, '8201');

    await tester.tap(find.widgetWithText(FilledButton, 'Verify'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 600));

    // Email verified, then auto-login is issued with the stashed credentials.
    expect(harness.apiClient.postedPaths, [
      Endpoints.authVerifyEmail,
      Endpoints.authLogin,
    ]);
    expect(harness.apiClient.postedBodies.last, <String, dynamic>{
      'email': 'amina@bonde.app',
      'password': 'hunter2.secure',
    });
    expect(AppGlobals.pendingAutoLogin, isNull);
    // Post-login profile still has an unverified phone → onboarding gate.
    expect(find.text('Phone Verification'), findsOneWidget);
    expect(find.text('Home'), findsNothing);
  });

  testWidgets('invalid code surfaces the server message', (tester) async {
    final harness = await pumpScreen(tester, registrationToken: 'reg-token');
    harness.apiClient.nextError = const ApiFailure(
      kind: FailureKind.validation,
      message: 'Invalid verification code',
    );
    await fillDigits(tester, '9999');

    await tester.tap(find.widgetWithText(FilledButton, 'Verify'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Invalid verification code'), findsOneWidget);
    expect(find.text('Verify Your Email'), findsOneWidget);
    expect(find.text('Login'), findsNothing);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'resend after countdown requests a fresh OTP and restarts countdown',
    (tester) async {
      final harness = await pumpScreen(tester, registrationToken: 'reg-token');

      await tester.pump(const Duration(seconds: 61));
      await tester.pump();

      expect(find.text('Resend code'), findsOneWidget);

      await tester.tap(find.text('Resend code'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 200));

      expect(
        harness.apiClient.postedPaths.last,
        Endpoints.authResendVerificationOtp,
      );
      expect(harness.apiClient.postedBodies.last, <String, dynamic>{
        'email': 'amina@bonde.app',
      });
      expect(
        find.textContaining('Resend code in 0:59', findRichText: true),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox());
    },
  );
  for (final malformed in [null, ' ', 42]) {
    testWidgets(
      'malformed resend token $malformed never enables verification and remains retryable',
      (tester) async {
        final harness = await pumpScreen(
          tester,
          registrationToken: 'reg-token',
        );
        harness.apiClient.resendToken = malformed;
        await tester.pump(const Duration(seconds: 60));
        await tester.tap(find.text('Resend code'));
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Could not prepare email verification. Please request a new code.',
          ),
          findsOneWidget,
        );
        expect(
          tester
              .widget<FilledButton>(find.widgetWithText(FilledButton, 'Verify'))
              .onPressed,
          isNull,
        );
        expect(
          tester
              .widget<TextButton>(find.widgetWithText(TextButton, 'Send code'))
              .onPressed,
          isNotNull,
        );
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
  testWidgets('unconfirmed email verification response does not advance', (
    tester,
  ) async {
    final harness = await pumpScreen(tester, registrationToken: 'reg-token');
    harness.apiClient.verifiedReply = false;
    await fillDigits(tester, '8201');
    await tester.tap(find.widgetWithText(FilledButton, 'Verify'));
    await tester.pumpAndSettle();
    expect(
      find.text('Could not confirm email verification. Please try again.'),
      findsOneWidget,
    );
    expect(find.text('Verify Your Email'), findsOneWidget);
    expect(
      harness.apiClient.postedPaths.where((x) => x == Endpoints.authLogin),
      isEmpty,
    );
    await tester.pumpWidget(const SizedBox());
  });
}

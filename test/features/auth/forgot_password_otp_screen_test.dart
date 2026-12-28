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
import 'package:bonde/features/auth/presentation/forgot_password_otp_screen.dart';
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
/// a canned `{ resetToken }` for verify-reset-otp or `{ status: 'sent' }`
/// otherwise (forgot-password resend).
class _RecordingApiClient extends ApiClient {
  _RecordingApiClient(this.tokenStorage)
    : super(DioProvider(config: _kConfig, tokenStorage: tokenStorage));

  final _InMemoryTokenStorage tokenStorage;
  final List<Map<String, dynamic>> postedBodies = <Map<String, dynamic>>[];
  final List<String> postedPaths = <String>[];
  Object? nextError;
  Object? resetTokenResponse = 'reset-token-123';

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
    if (data is Map<String, dynamic>) {
      postedBodies.add(data);
      postedPaths.add(path);
    }
    final error = nextError;
    if (error != null) throw error;
    final Map<String, dynamic> body = path == Endpoints.authVerifyResetOtp
        ? <String, dynamic>{'resetToken': resetTokenResponse}
        : <String, dynamic>{'status': 'sent'};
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
      initialLocation: '${AppRoutes.verifyResetOtp}/amina@bonde.app',
      routes: [
        GoRoute(
          path: '${AppRoutes.verifyResetOtp}/:email',
          builder: (_, state) => ForgotPasswordOtpScreen(
            clock: tester.binding.clock.now,
            email: state.pathParameters['email']!,
            bloc: bloc,
          ),
        ),
        GoRoute(
          path: '${AppRoutes.resetPassword}/:resetToken',
          builder: (_, _) =>
              const Scaffold(body: Center(child: Text('Reset Password'))),
        ),
      ],
    );
  }
}

void main() {
  Future<_Harness> pumpOtpScreen(WidgetTester tester) async {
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

  Future<void> fillDigits(WidgetTester tester, String digits) async {
    for (int i = 0; i < digits.length; i++) {
      await tester.enterText(find.byType(TextField).at(i), digits[i]);
    }
    await tester.pump();
  }

  testWidgets(
    'renders title, subtitle with email, fields, button and countdown',
    (tester) async {
      await pumpOtpScreen(tester);

      expect(find.byType(Image), findsWidgets);
      expect(find.text('Enter Code'), findsOneWidget);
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

  testWidgets('Verify stays disabled until all digits are entered', (
    tester,
  ) async {
    final harness = await pumpOtpScreen(tester);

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

  testWidgets('digits auto-advance to the next box and move back on empty', (
    tester,
  ) async {
    await pumpOtpScreen(tester);

    await tester.enterText(find.byType(TextField).at(0), '8');
    await tester.pump();
    expect(
      tester
          .widget<TextField>(find.byType(TextField).at(1))
          .focusNode
          ?.hasFocus,
      isTrue,
    );

    await tester.enterText(find.byType(TextField).at(1), '2');
    await tester.pump();
    expect(
      tester
          .widget<TextField>(find.byType(TextField).at(2))
          .focusNode
          ?.hasFocus,
      isTrue,
    );

    await tester.enterText(find.byType(TextField).at(1), '');
    await tester.pump();
    expect(
      tester
          .widget<TextField>(find.byType(TextField).at(0))
          .focusNode
          ?.hasFocus,
      isTrue,
    );

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'valid submit posts email and code then routes to reset-password',
    (tester) async {
      final harness = await pumpOtpScreen(tester);
      await fillDigits(tester, '8201');

      await tester.tap(find.widgetWithText(FilledButton, 'Verify'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 600));

      expect(harness.apiClient.postedPaths, hasLength(1));
      expect(
        harness.apiClient.postedPaths.single,
        Endpoints.authVerifyResetOtp,
      );
      expect(harness.apiClient.postedBodies.single, <String, dynamic>{
        'email': 'amina@bonde.app',
        'code': '8201',
      });
      expect(find.text('Reset Password'), findsOneWidget);
    },
  );

  testWidgets('invalid code surfaces the server message', (tester) async {
    final harness = await pumpOtpScreen(tester);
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
    expect(find.text('Enter Code'), findsOneWidget);
    expect(find.text('Reset Password'), findsNothing);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'resend after countdown posts forgot-password and restarts countdown',
    (tester) async {
      final harness = await pumpOtpScreen(tester);

      await tester.pump(const Duration(seconds: 61));
      await tester.pump();

      expect(find.text('Resend code'), findsOneWidget);

      await tester.tap(find.text('Resend code'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 200));

      expect(harness.apiClient.postedPaths.last, Endpoints.authForgotPassword);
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
  for (final malformedToken in [null, ' ', 42]) {
    testWidgets(
      'malformed reset token $malformedToken fails safely and allows retry',
      (tester) async {
        final harness = await pumpOtpScreen(tester);
        harness.apiClient.resetTokenResponse = malformedToken;
        await fillDigits(tester, '8201');
        await tester.tap(find.widgetWithText(FilledButton, 'Verify'));
        await tester.pumpAndSettle();
        expect(
          find.text('Could not verify the code. Please try again.'),
          findsOneWidget,
        );
        expect(find.text('Enter Code'), findsOneWidget);
        expect(
          tester
              .widget<FilledButton>(find.widgetWithText(FilledButton, 'Verify'))
              .onPressed,
          isNotNull,
        );
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
}

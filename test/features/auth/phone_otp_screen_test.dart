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
import 'package:bonde/features/auth/presentation/phone_otp_screen.dart';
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
/// canned `{ status }` responses for otp/send and otp/verify.
class _RecordingApiClient extends ApiClient {
  _RecordingApiClient(this.tokenStorage)
    : super(DioProvider(config: _kConfig, tokenStorage: tokenStorage));

  final _InMemoryTokenStorage tokenStorage;
  final List<Map<String, dynamic>> postedBodies = <Map<String, dynamic>>[];
  final List<String> postedPaths = <String>[];
  Object? nextError;
  bool verifiedReply = true;
  bool deliveryConfirmed = true;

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
                'phoneVerified': true,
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
    final result = Response<T>(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
      data:
          (path == Endpoints.otpSend
                  ? <String, dynamic>{
                      'status': deliveryConfirmed ? 'sent' : 'failed',
                    }
                  : <String, dynamic>{'verified': verifiedReply})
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
      initialLocation:
          '${AppRoutes.phoneOtp}?phone=${Uri.encodeQueryComponent('+2348012345678')}',
      routes: [
        GoRoute(
          path: AppRoutes.phoneOtp,
          builder: (_, state) => PhoneOtpScreen(
            clock: tester.binding.clock.now,
            phone: state.uri.queryParameters['phone'] ?? '',
            bloc: bloc,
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
  Future<_Harness> pumpScreen(WidgetTester tester) async {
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
    'renders title, subtitle with phone, fields, button and countdown',
    (tester) async {
      await pumpScreen(tester);

      expect(find.byType(Image), findsWidgets);
      expect(find.text('Verify Your Phone'), findsOneWidget);
      expect(
        find.textContaining('+2348 ••••••• 78', findRichText: true),
        findsOneWidget,
      );
      expect(find.byType(TextField), findsNWidgets(6));
      expect(find.text('Verify'), findsOneWidget);
      expect(
        find.textContaining('Resend code in 0:59', findRichText: true),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('six phone code fields fit a narrow screen with large text', (
    tester,
  ) async {
    await pumpScreen(tester);
    tester.view.physicalSize = const Size(320, 700);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pump();
    expect(find.byType(TextField), findsNWidgets(6));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Verify stays disabled until all digits are entered', (
    tester,
  ) async {
    final harness = await pumpScreen(tester);

    FilledButton verifyButton() =>
        tester.widget<FilledButton>(find.byType(FilledButton));
    expect(verifyButton().enabled, isFalse);

    await tester.tap(find.widgetWithText(FilledButton, 'Verify'));
    await tester.pump();
    expect(harness.apiClient.postedBodies, isEmpty);

    await fillDigits(tester, '48210');
    expect(verifyButton().enabled, isFalse);
    await fillDigits(tester, '482103');
    expect(verifyButton().enabled, isTrue);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('valid submit posts the phone code then routes to home', (
    tester,
  ) async {
    final harness = await pumpScreen(tester);
    await fillDigits(tester, '482103');

    await tester.tap(find.widgetWithText(FilledButton, 'Verify'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 600));

    expect(harness.apiClient.postedPaths, hasLength(1));
    expect(harness.apiClient.postedPaths.single, Endpoints.otpVerify);
    expect(harness.apiClient.postedBodies.single, <String, dynamic>{
      'channel': 'PHONE',
      'target': '+2348012345678',
      'code': '482103',
    });
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('invalid code surfaces the server message', (tester) async {
    final harness = await pumpScreen(tester);
    harness.apiClient.nextError = const ApiFailure(
      kind: FailureKind.validation,
      message: 'Invalid verification code',
    );
    await fillDigits(tester, '999999');

    await tester.tap(find.widgetWithText(FilledButton, 'Verify'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Invalid verification code'), findsOneWidget);
    expect(find.text('Verify Your Phone'), findsOneWidget);
    expect(find.text('Home'), findsNothing);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('resend after countdown posts otp/send and restarts countdown', (
    tester,
  ) async {
    final harness = await pumpScreen(tester);

    await tester.pump(const Duration(seconds: 61));
    await tester.pump();

    expect(find.text('Resend code'), findsOneWidget);

    await tester.tap(find.text('Resend code'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));

    expect(harness.apiClient.postedPaths.last, Endpoints.otpSend);
    expect(harness.apiClient.postedBodies.last, <String, dynamic>{
      'channel': 'PHONE',
      'target': '+2348012345678',
    });
    expect(
      find.textContaining('Resend code in 0:59', findRichText: true),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('unconfirmed phone verification response does not advance', (
    tester,
  ) async {
    final harness = await pumpScreen(tester);
    harness.apiClient.verifiedReply = false;
    await fillDigits(tester, '820156');
    await tester.tap(find.widgetWithText(FilledButton, 'Verify'));
    await tester.pumpAndSettle();
    expect(
      find.text('Could not confirm phone verification. Please try again.'),
      findsOneWidget,
    );
    expect(find.text('Verify Your Phone'), findsOneWidget);
    expect(find.text('Home'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets(
    'unconfirmed SMS resend allows immediate retry without clearing code',
    (tester) async {
      final harness = await pumpScreen(tester);
      harness.apiClient.deliveryConfirmed = false;
      await fillDigits(tester, '820156');
      await tester.pump(const Duration(seconds: 60));
      await tester.tap(find.text('Resend code'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining(
          'We could not confirm that a verification code was sent.',
        ),
        findsOneWidget,
      );
      expect(
        tester
            .widget<TextButton>(find.widgetWithText(TextButton, 'Resend code'))
            .onPressed,
        isNotNull,
      );
      expect(
        tester
            .widgetList<TextField>(find.byType(TextField))
            .map((x) => x.controller!.text)
            .join(),
        '820156',
      );
      await tester.pumpWidget(const SizedBox());
    },
  );
}

import 'dart:async';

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
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/core/widgets/bonde_text_field.dart';
import 'package:bonde/features/auth/data/auth_bloc.dart';
import 'package:bonde/features/auth/presentation/phone_verification_screen.dart';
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

/// [ApiClient] that never touches the network: records PATCH/POST payloads and
/// returns canned `{ status: 'sent' }` responses.
class _RecordingApiClient extends ApiClient {
  _RecordingApiClient(this.tokenStorage)
    : super(DioProvider(config: _kConfig, tokenStorage: tokenStorage));

  final _InMemoryTokenStorage tokenStorage;
  final List<Map<String, dynamic>> patchedBodies = <Map<String, dynamic>>[];
  final List<String> patchedPaths = <String>[];
  final List<Map<String, dynamic>> postedBodies = <Map<String, dynamic>>[];
  final List<String> postedPaths = <String>[];
  Object? nextError;
  Object? sendError;
  Completer<void>? sendGate;
  String sendStatus = 'sent';

  @override
  Future<Response<T>> patch<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
    bool showProcessing = true,
  }) async {
    if (data is Map<String, dynamic>) {
      patchedBodies.add(data);
      patchedPaths.add(path);
    }
    final error = nextError;
    if (error != null) throw error;
    final result = Response<T>(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
      data: <String, dynamic>{'status': 'ok'} as T,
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
    if (sendGate != null) await sendGate!.future;
    if (sendError != null) throw sendError!;
    final result = Response<T>(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
      data: <String, dynamic>{'status': sendStatus} as T,
    );
    await null;
    return result;
  }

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
      initialLocation: AppRoutes.phoneVerification,
      routes: [
        GoRoute(
          path: AppRoutes.phoneVerification,
          builder: (_, _) => PhoneVerificationScreen(bloc: bloc),
        ),
        GoRoute(
          path: AppRoutes.phoneOtp,
          builder: (_, _) =>
              const Scaffold(body: Center(child: Text('Phone OTP'))),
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

  Future<void> enterPhone(WidgetTester tester, String phone) async {
    await tester.enterText(find.byType(BondeTextField).first, phone);
    await tester.pump();
  }

  testWidgets('renders title, subtitle, phone field and send button', (
    tester,
  ) async {
    await pumpScreen(tester);

    expect(find.byType(Image), findsWidgets);
    expect(find.text('Verify Your Phone Number'), findsOneWidget);
    expect(find.byType(BondeTextField), findsOneWidget);
    expect(find.text('Send Code'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'Send stays disabled for an invalid phone and shows an inline error',
    (tester) async {
      final harness = await pumpScreen(tester);

      FilledButton sendButton() =>
          tester.widget<FilledButton>(find.byType(FilledButton));
      expect(sendButton().enabled, isFalse);

      await enterPhone(tester, '0800111222');
      expect(
        find.text(
          'Enter a valid international phone number, e.g. +2348012345678',
        ),
        findsOneWidget,
      );
      expect(sendButton().enabled, isFalse);

      await tester.tap(find.widgetWithText(BondeButton, 'Send Code'));
      await tester.pump();
      expect(harness.apiClient.patchedBodies, isEmpty);

      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'valid submit saves phone, dispatches SMS and routes to phone OTP',
    (tester) async {
      final harness = await pumpScreen(tester);
      await enterPhone(tester, '+2348012345678');

      await tester.tap(find.widgetWithText(BondeButton, 'Send Code'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 600));

      expect(harness.apiClient.patchedPaths, hasLength(1));
      expect(harness.apiClient.patchedPaths.single, Endpoints.profile);
      expect(harness.apiClient.patchedBodies.single, <String, dynamic>{
        'phone': '+2348012345678',
      });
      expect(harness.apiClient.postedPaths, hasLength(1));
      expect(harness.apiClient.postedPaths.single, Endpoints.otpSend);
      expect(harness.apiClient.postedBodies.single, <String, dynamic>{
        'channel': 'PHONE',
        'target': '+2348012345678',
      });
      expect(find.text('Phone OTP'), findsOneWidget);
    },
  );

  testWidgets(
    'saving a number does not advance before code dispatch finishes',
    (tester) async {
      final harness = await pumpScreen(tester);
      harness.apiClient.sendGate = Completer<void>();
      await enterPhone(tester, '+2348012345678');
      await tester.tap(find.widgetWithText(BondeButton, 'Send Code'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(harness.apiClient.patchedPaths, hasLength(1));
      expect(find.text('Phone OTP'), findsNothing);
      expect(find.textContaining('updated successfully'), findsNothing);
      harness.apiClient.sendGate!.complete();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Phone OTP'), findsOneWidget);
    },
  );
  testWidgets(
    'code dispatch failure remains on the form with an unverified warning',
    (tester) async {
      final harness = await pumpScreen(tester);
      harness.apiClient.sendError = const ApiFailure(
        kind: FailureKind.server,
        message: 'Unable to send verification code',
      );
      await enterPhone(tester, '+2348012345678');
      await tester.tap(find.widgetWithText(BondeButton, 'Send Code'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Phone OTP'), findsNothing);
      expect(
        find.textContaining('Your phone number is still unverified.'),
        findsOneWidget,
      );
      expect(find.textContaining('updated successfully'), findsNothing);
      expect(harness.apiClient.postedPaths, [Endpoints.otpSend]);
      harness.apiClient.sendError = null;
      await tester.tap(find.widgetWithText(BondeButton, 'Send Code'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Phone OTP'), findsOneWidget);
    },
  );
  testWidgets(
    'an unexpected successful response cannot claim a code was sent',
    (tester) async {
      final harness = await pumpScreen(tester);
      harness.apiClient.sendStatus = 'ok';
      await enterPhone(tester, '+2348012345678');
      await tester.tap(find.widgetWithText(BondeButton, 'Send Code'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Phone OTP'), findsNothing);
      expect(
        find.textContaining(
          'could not confirm that a verification code was sent',
        ),
        findsOneWidget,
      );
    },
  );
  testWidgets('Skip routes home without recording anything', (tester) async {
    await pumpScreen(tester);

    await tester.tap(find.text('Skip'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // There is no skip flag to set any more. The phone is simply still
    // unverified, so the dashboard banner keeps asking — which is the point:
    // skipping must not buy a permanent exemption, and it must not strand the
    // user in a redirect loop either.
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('cancelling with the system back button also lands on home', (
    tester,
  ) async {
    await pumpScreen(tester);

    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('failure surfaces the server message', (tester) async {
    final harness = await pumpScreen(tester);
    harness.apiClient.nextError = const ApiFailure(
      kind: FailureKind.validation,
      message: 'Invalid phone number',
    );
    await enterPhone(tester, '+2348012345678');

    await tester.tap(find.widgetWithText(BondeButton, 'Send Code'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Invalid phone number'), findsOneWidget);
    expect(find.text('Verify Your Phone Number'), findsOneWidget);
    expect(find.text('Phone OTP'), findsNothing);

    await tester.pumpWidget(const SizedBox());
  });
}

import 'entry_audit_test.dart' as entry;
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


void main(){
 testWidgets('capture verification-phone-entry verification states', (tester) async {
  await entry.setup(tester);
  getIt.registerLazySingleton<UiFeedbackService>(UiFeedbackService.new);
  AppGlobals.pendingAutoLogin=null;
  final harness=_Harness();harness.build(tester);
  addTearDown(() async {await harness.bloc.close();await harness.session.close();harness.router.dispose();});
  final key=GlobalKey();
  await tester.pumpWidget(RepaintBoundary(key:key,child:MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),scaffoldMessengerKey:AppGlobals.scaffoldMessengerKey,routerConfig:harness.router)));
  await entry.capture(tester,key,'verification-phone-entry-empty');
  await tester.enterText(find.byType(TextField),'08123456789');
  FocusManager.instance.primaryFocus?.unfocus();await tester.pump(const Duration(milliseconds:100));
  await entry.capture(tester,key,'verification-phone-entry-local-format');
  expect(find.text('Enter a valid international phone number, e.g. +2348012345678'),findsOneWidget);
  expect(tester.widget<FilledButton>(find.byType(FilledButton)).enabled,isFalse);
  await tester.enterText(find.byType(TextField),'+2348123456789');
  FocusManager.instance.primaryFocus?.unfocus();await tester.pump();
  await entry.capture(tester,key,'verification-phone-entry-filled');
  expect(tester.widget<FilledButton>(find.byType(FilledButton)).enabled,isTrue);
  for(final e in find.byType(TextField).evaluate()){
    final w=e.widget as TextField;
    print('AUDIT verification-phone-entry field rect=${tester.getRect(find.byWidget(w))} font=${w.style?.fontSize}');
  }
  
  await tester.pumpWidget(const SizedBox());await tester.pump();
 });
}

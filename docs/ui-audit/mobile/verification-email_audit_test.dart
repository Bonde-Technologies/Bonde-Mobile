import 'entry_audit_test.dart' as entry;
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
import 'package:bonde/features/auth/data/auth_bloc.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/auth/presentation/verify_email_screen.dart';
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
        'registrationToken': 'reg-token-123',
      },
      Endpoints.authLogin => <String, dynamic>{
        'accessToken': 'access-token-123',
        'refreshToken': 'refresh-token-123',
        'expiresIn': 900,
      },
      _ => <String, dynamic>{'status': 'verified'},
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


void main(){
 testWidgets('capture verification-email verification states', (tester) async {
  await entry.setup(tester);
  getIt.registerLazySingleton<UiFeedbackService>(UiFeedbackService.new);
  AppGlobals.pendingAutoLogin=null;
  final harness=_Harness();harness.build(tester,registrationToken:'audit-registration-token');
  addTearDown(() async {await harness.bloc.close();await harness.session.close();harness.router.dispose();});
  final key=GlobalKey();
  await tester.pumpWidget(RepaintBoundary(key:key,child:MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),scaffoldMessengerKey:AppGlobals.scaffoldMessengerKey,routerConfig:harness.router)));
  await entry.capture(tester,key,'verification-email-empty');
  for(var i=0;i<4;i++){await tester.enterText(find.byType(TextField).at(i),'8201'[i]);}
  FocusManager.instance.primaryFocus?.unfocus();await tester.pump(const Duration(milliseconds:100));
  await entry.capture(tester,key,'verification-email-filled');
  for(final e in find.byType(TextField).evaluate()){
    final w=e.widget as TextField;
    print('AUDIT verification-email field rect=${tester.getRect(find.byWidget(w))} font=${w.style?.fontSize}');
  }
  await tester.enterText(find.byType(TextField).at(3),''); FocusManager.instance.primaryFocus?.unfocus();await tester.pump();await entry.capture(tester,key,'verification-email-partial');await tester.pump(const Duration(seconds:61));await entry.capture(tester,key,'verification-email-resend-ready');
  await tester.pumpWidget(const SizedBox());await tester.pump();
 });
}

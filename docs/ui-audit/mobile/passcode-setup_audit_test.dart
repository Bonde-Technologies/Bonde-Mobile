import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'entry_audit_test.dart' as entry;
import 'package:bonde/core/config/app_config.dart';
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/models/session_state.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/network/dio_provider.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/storage/prefs_storage.dart';
import 'package:bonde/core/storage/token_storage.dart';
import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/passcode/data/passcode_repository.dart';
import 'package:bonde/features/passcode/presentation/passcode_setup_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '/home/pappy-coder/Projects/bonde/Bonde-Mobile/test/helpers/fake_prefs_storage.dart';


final GetIt getIt = GetIt.instance;

const AppConfig _kConfig = AppConfig(
  apiBaseUrl: 'http://localhost:3001/api',
  supabaseUrl: '',
  socketUrl: '',
  flavor: AppFlavor.dev,
  appName: 'Bonde',
);

class _InMemoryTokenStorage implements TokenStorage {
  String? accessToken = 'access';
  String? refreshToken = 'refresh';
  DateTime? expiry = DateTime.now().add(const Duration(hours: 1));

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
    required DateTime expiry,
  }) async {
    this.accessToken = accessToken;
    this.refreshToken = refreshToken;
    this.expiry = expiry;
  }

  @override
  Future<String?> readAccessToken() async => accessToken;

  @override
  Future<String?> readRefreshToken() async => refreshToken;

  @override
  Future<DateTime?> readExpiry() async => expiry;

  @override
  Future<void> clearAll() async {
    accessToken = null;
    refreshToken = null;
    expiry = null;
  }
}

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
      statusCode: 201,
      data: <String, dynamic>{'hasPasscode': true} as T,
    );
    await null;
    return result;
  }
}

/// Records whether the device could enrol at all. The offer must not be sent
/// to a device that cannot.
class _StubBiometricService implements BiometricService {
  /// Flipped directly by the tests that need a device that cannot enrol.
  bool available = true;

  @override
  Future<bool> isBiometricAvailable() async => available;

  @override
  Future<bool> authenticate({required String reason}) async => true;

  @override
  Future<bool> isBiometricEnabled() async => false;

  @override
  Future<void> setBiometricEnabled(bool enabled) async {}
}

class _Harness {
  _Harness() {
    tokenStorage = _InMemoryTokenStorage();
    apiClient = _RecordingApiClient(tokenStorage);
    session = SessionCubit(
      tokenStorage: tokenStorage,
      apiClient: apiClient,
      passcodeRepository: PasscodeRepository(apiClient),
    );
    prefs = FakePrefsStorage();
    biometrics = _StubBiometricService();
  }

  late _InMemoryTokenStorage tokenStorage;
  late _RecordingApiClient apiClient;
  late SessionCubit session;
  late FakePrefsStorage prefs;
  late _StubBiometricService biometrics;

  late final GoRouter router;

  void build() {
    router = GoRouter(
      initialLocation: AppRoutes.passcodeSetup,
      routes: [
        GoRoute(
          path: AppRoutes.passcodeSetup,
          builder: (_, _) => const PasscodeSetupScreen(),
        ),
        GoRoute(
          path: AppRoutes.biometrics,
          builder: (_, _) =>
              const Scaffold(body: Center(child: Text('Biometrics Offer'))),
        ),
        GoRoute(
          path: AppRoutes.home,
          builder: (_, _) => const Scaffold(body: Center(child: Text('Home'))),
        ),
      ],
    );
  }
}


Future<void> shot(WidgetTester tester,GlobalKey key,String name) async {
 await tester.pump();
 final boundary=key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
 await tester.runAsync(() async {
   final image=await boundary.toImage(pixelRatio:1);
   final bytes=await image.toByteData(format:ui.ImageByteFormat.png);
   File('${entry.output}/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());image.dispose();
 });
 for(final e in find.byType(Text).evaluate()){
   final w=e.widget as Text;
   print('AUDIT $name text=${w.data} rect=${tester.getRect(find.byWidget(w))} font=${w.style?.fontSize}');
 }
 expect(tester.takeException(),isNull);
}

Future<_Harness> mountSetup(WidgetTester tester, GlobalKey key) async {
 await entry.setup(tester);final h=_Harness();
 getIt.registerLazySingleton<UiFeedbackService>(UiFeedbackService.new);
 getIt.registerLazySingleton<ApiClient>(()=>h.apiClient);
 getIt.registerLazySingleton<PasscodeRepository>(()=>PasscodeRepository(h.apiClient));
 getIt.registerLazySingleton<PrefsStorage>(()=>h.prefs);
 getIt.registerLazySingleton<BiometricService>(()=>h.biometrics);
 h.build();
 addTearDown(() async {h.router.dispose();await h.session.close();await getIt.reset();});
 await tester.pumpWidget(RepaintBoundary(key:key,child:BlocProvider<SessionCubit>.value(value:h.session,child:MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),scaffoldMessengerKey:AppGlobals.scaffoldMessengerKey,routerConfig:h.router))));
 await tester.pump(const Duration(milliseconds:300));return h;
}
Future<void> digits(WidgetTester t,String code) async {
 for(var i=0;i<code.length;i++){await t.enterText(find.byType(TextField).at(i),code[i]);}
 await t.pump();
}
void main(){
 testWidgets('capture create, confirm, mismatch and successful setup', (tester) async {
  final key=GlobalKey();final h=await mountSetup(tester,key);
  await shot(tester,key,'passcode-create-empty');
  await digits(tester,'123');await shot(tester,key,'passcode-create-partial');
  await tester.enterText(find.byType(TextField).at(3),'4');await tester.pump();
  expect(find.text('Confirm Passcode'),findsNWidgets(2));
  await shot(tester,key,'passcode-confirm-empty');
  await tester.tap(find.byIcon(Icons.arrow_back_ios_new));await tester.pump();
  expect(find.text('Create Passcode'),findsOneWidget);
  await digits(tester,'1234');await digits(tester,'555');
  await shot(tester,key,'passcode-confirm-partial');
  await tester.enterText(find.byType(TextField).at(3),'5');await tester.pump();
  expect(tester.widget<Text>(find.text('Re-enter your 4-digit passcode')).style!.color,Brand.error);
  expect(h.apiClient.postedPaths,isEmpty);
  await shot(tester,key,'passcode-confirm-mismatch');
  await tester.pump(const Duration(milliseconds:700));
  expect(tester.widget<TextField>(find.byType(TextField).first).controller!.text,isEmpty);
  await digits(tester,'1234');
  await tester.pump();await tester.pump(const Duration(milliseconds:400));await tester.pump(const Duration(milliseconds:400));
  expect(find.text("You're All Set"),findsOneWidget);
  await shot(tester,key,'passcode-setup-success');
  await tester.tap(find.text('Continue'));await tester.pumpAndSettle();
  expect(find.text('Biometrics Offer'),findsOneWidget);
  await tester.pumpWidget(const SizedBox());await tester.pump();
 });
 testWidgets('capture create request failure and restart', (tester) async {
  final key=GlobalKey();final h=await mountSetup(tester,key);
  h.apiClient.nextError=const ApiFailure(kind:FailureKind.server,message:'Audit: passcode could not be saved');
  await digits(tester,'1234');await digits(tester,'1234');await tester.pumpAndSettle();
  expect(find.text('Create Passcode'),findsOneWidget);
  expect(find.text('Audit: passcode could not be saved'),findsOneWidget);
  await shot(tester,key,'passcode-create-save-failure');
  await tester.pumpWidget(const SizedBox());await tester.pump();
 });
}

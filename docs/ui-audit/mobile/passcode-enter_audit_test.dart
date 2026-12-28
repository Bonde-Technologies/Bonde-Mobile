import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'entry_audit_test.dart' as entry;
import 'package:bonde/core/config/app_config.dart';
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/config/app_lock_policy.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/network/dio_provider.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/storage/token_storage.dart';
import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/features/passcode/data/passcode_repository.dart';
import 'package:bonde/features/passcode/presentation/enter_passcode_screen.dart';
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
  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
    required DateTime expiry,
  }) async {}

  @override
  Future<String?> readAccessToken() async => null;

  @override
  Future<String?> readRefreshToken() async => null;

  @override
  Future<DateTime?> readExpiry() async => null;

  @override
  Future<void> clearAll() async {}
}

class _RecordingApiClient extends ApiClient {
  _RecordingApiClient(TokenStorage tokenStorage)
    : super(DioProvider(config: _kConfig, tokenStorage: tokenStorage));

  final List<Map<String, dynamic>> postedBodies = <Map<String, dynamic>>[];
  final List<String> postedPaths = <String>[];
  Object? nextError;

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
      data: <String, dynamic>{'valid': true} as T,
    );
    await null;
    return result;
  }
}

ApiFailure _serverLockout() => const ApiFailure(
  kind: FailureKind.unauthorized,
  statusCode: 401,
  message: 'Passcode is incorrect',
);

class _FakeBiometricService implements BiometricService {
  bool allowScan = false;
  int authCalls = 0;
  String? lastReason;

  @override
  Future<bool> isBiometricAvailable() async => allowScan;

  @override
  Future<bool> authenticate({required String reason}) async {
    authCalls += 1;
    lastReason = reason;
    return allowScan;
  }

  @override
  Future<bool> isBiometricEnabled() async => allowScan;

  @override
  Future<void> setBiometricEnabled(bool enabled) async {}
}

class _Harness {
  _Harness() {
    tokenStorage = _InMemoryTokenStorage();
    apiClient = _RecordingApiClient(tokenStorage);
    biometric = _FakeBiometricService();
  }

  late final _InMemoryTokenStorage tokenStorage;
  late final _RecordingApiClient apiClient;
  late final _FakeBiometricService biometric;

  String? validated;
  int validationCallbacks = 0;

  late final GoRouter router;

  void build({void Function(String)? onValidated}) {
    router = GoRouter(
      initialLocation: AppRoutes.enterPasscode,
      routes: [
        GoRoute(
          path: AppRoutes.enterPasscode,
          builder: (_, _) => EnterPasscodeScreen(
            onValidated:
                onValidated ??
                (code) {
                  validationCallbacks++;
                  validated = code;
                },
          ),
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

Future<void> taps(WidgetTester t,String digits) async {
 for(final digit in digits.split('')){await t.tap(find.text(digit));await t.pump();}
}
void main(){
 testWidgets('capture passcode entry, delete, success and incorrect-code states', (tester) async {
  await entry.setup(tester);final key=GlobalKey();final h=_Harness();
  getIt.registerLazySingleton<UiFeedbackService>(UiFeedbackService.new);
  getIt.registerSingleton<AppConfig>(_kConfig);
  getIt.registerLazySingleton<ApiClient>(()=>h.apiClient);
  getIt.registerLazySingleton<PasscodeRepository>(()=>PasscodeRepository(h.apiClient));
  getIt.registerLazySingleton<BiometricService>(()=>h.biometric);
  h.build();addTearDown(() async {h.router.dispose();await getIt.reset();});
  await tester.pumpWidget(RepaintBoundary(key:key,child:MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),scaffoldMessengerKey:AppGlobals.scaffoldMessengerKey,routerConfig:h.router)));
  await tester.runAsync(() async {await Future<void>.delayed(const Duration(milliseconds:200));});
  await tester.pump(const Duration(milliseconds:300));
  await shot(tester,key,'passcode-enter-empty');
  await taps(tester,'123');await tester.pump(const Duration(milliseconds:200));
  await shot(tester,key,'passcode-enter-partial');
  await tester.tap(find.byIcon(Icons.backspace_outlined));await tester.pump();
  expect(h.apiClient.postedPaths,isEmpty);
  await tester.tap(find.text('3'));await tester.pump();await tester.tap(find.text('4'));await tester.pump();
  await tester.pump(const Duration(milliseconds:200));
  await shot(tester,key,'passcode-enter-success');
  await tester.pump(const Duration(milliseconds:700));
  expect(h.validated,'1234');
  h.apiClient.nextError=_serverLockout();
  await taps(tester,'1234');await tester.pump(const Duration(milliseconds:200));
  expect(find.text('Passcode is incorrect'),findsOneWidget);
  await shot(tester,key,'passcode-enter-incorrect');
  await tester.pumpWidget(const SizedBox());await tester.pump();
 });
}

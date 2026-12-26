import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:bonde/features/biometrics/presentation/enable_biometrics_screen.dart';
import 'package:bonde/features/biometrics/presentation/fingerprint_scan_screen.dart';
import 'entry_audit_test.dart' as entry;
import 'dart:async';

import 'package:bonde/core/config/app_config.dart';
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/network/dio_provider.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/storage/token_storage.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/biometrics/presentation/face_recognition_screen.dart';
import 'package:bonde/features/biometrics/presentation/widgets/biometric_result_bottom_sheet.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';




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

/// [ApiClient] that never touches the network: records POST payloads and
/// returns canned responses.
class _RecordingApiClient extends ApiClient {
  _RecordingApiClient(this.tokenStorage)
    : super(DioProvider(config: _kConfig, tokenStorage: tokenStorage));

  final _InMemoryTokenStorage tokenStorage;
  final List<Map<String, dynamic>> postedBodies = <Map<String, dynamic>>[];
  final List<String> postedPaths = <String>[];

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
    final result = Response<T>(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
      data: <String, dynamic>{'status': 'ok'} as T,
    );
    await null;
    return result;
  }
}

class _FakeBiometricService implements BiometricService {
  bool available = true;
  bool allowAuth = true;
  bool enabled = false;
  int authCalls = 0;
  String? lastReason;

  @override
  Future<bool> isBiometricAvailable() async => available;

  @override
  Future<bool> authenticate({required String reason}) async {
    authCalls += 1;
    lastReason = reason;
    return allowAuth;
  }

  @override
  Future<bool> isBiometricEnabled() async => enabled;

  @override
  Future<void> setBiometricEnabled(bool value) async => enabled = value;
}

class _Harness {
  _Harness() {
    binding = getIt<BiometricService>() as _FakeBiometricService;
    apiClient = getIt<ApiClient>() as _RecordingApiClient;
  }

  late final _FakeBiometricService binding;
  late final _RecordingApiClient apiClient;

  late final GoRouter router;

  /// Start on the scan screen; when [push] is true the scan screen is pushed
  /// on top of the biometrics stub (pop must return to the stub).
  void build({bool push = false}) {
    router = GoRouter(
      initialLocation: push ? AppRoutes.biometrics : AppRoutes.faceRecognition,
      routes: <RouteBase>[
        GoRoute(
          path: AppRoutes.biometrics,
          builder: (_, _) =>
              const Scaffold(body: Center(child: Text('Biometrics Stub'))),
        ),
        GoRoute(
          path: AppRoutes.faceRecognition,
          builder: (_, _) => const FaceRecognitionScreen(),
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
   final data=await image.toByteData(format:ui.ImageByteFormat.png);
   File('${entry.output}/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
   image.dispose();
 });
 for(final e in find.byType(Text).evaluate()){
   final w=e.widget as Text;
   print('AUDIT $name text=${w.data} rect=${tester.getRect(find.byWidget(w))} font=${w.style?.fontSize}');
 }
 expect(tester.takeException(),isNull);
}
void main(){
 setUp(()=>SharedPreferences.setMockInitialValues({}));
 testWidgets('capture biometric setup face and fingerprint selections',(tester) async {
  await entry.setup(tester);final key=GlobalKey();
  await tester.pumpWidget(RepaintBoundary(key:key,child:MaterialApp(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),home:const EnableBiometricsScreen())));
  await tester.runAsync(() async {await Future<void>.delayed(const Duration(milliseconds:200));});
  await tester.pumpAndSettle();await shot(tester,key,'biometrics-setup-face');
  await tester.tap(find.text('Fingerprint Scan'));await tester.pumpAndSettle();
  await shot(tester,key,'biometrics-setup-fingerprint');
 });
 for(final method in ['face','fingerprint']){
  for(final success in [true,false]){
   testWidgets('capture $method scan and ${success?'success':'failure'} result',(tester) async {
    await entry.setup(tester);final key=GlobalKey();
    final binding=_FakeBiometricService()..allowAuth=success;
    final api=_RecordingApiClient(_InMemoryTokenStorage());
    final screen=method=='face'?FaceRecognitionScreen(biometricService:binding,apiClient:api):FingerprintScanScreen(biometricService:binding,apiClient:api);
    final router=GoRouter(initialLocation:'/scan',routes:[
     GoRoute(path:'/scan',builder:(_,__)=>screen),
     GoRoute(path:AppRoutes.home,builder:(_,__)=>const Scaffold(body:Text('HOME DESTINATION'))),
    ]);addTearDown(router.dispose);
    await tester.pumpWidget(RepaintBoundary(key:key,child:MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),routerConfig:router)));
    await tester.runAsync(() async {await Future<void>.delayed(const Duration(milliseconds:200));});
    await tester.pump(const Duration(milliseconds:1400));
    await shot(tester,key,'biometrics-$method-scan');
    await tester.pumpAndSettle();
    expect(binding.authCalls,1);expect(binding.enabled,success);
    if(success){expect(api.postedBodies.single['biometricType'],method=='face'?'FACE':'FINGERPRINT');}
    else{expect(api.postedPaths,isEmpty);}
    await shot(tester,key,'biometrics-$method-${success?'success':'failure'}');
    if(success){
      await tester.tap(find.byKey(const ValueKey('biometric-sheet-close')));await tester.pumpAndSettle();
      expect(find.text('HOME DESTINATION'),findsOneWidget);
    }else{
      await tester.tap(find.byKey(const ValueKey('biometric-sheet-close')));await tester.pumpAndSettle();
      expect(find.text('HOME DESTINATION'),findsNothing);
      await shot(tester,key,'biometrics-$method-failure-dismissed');
    }
    await tester.pumpWidget(const SizedBox());await tester.pump();
   });
  }
 }
 testWidgets('unavailable hardware is presented as generic recognition failure',(tester) async {
  await entry.setup(tester);final key=GlobalKey();
  final binding=_FakeBiometricService()..available=false;
  final api=_RecordingApiClient(_InMemoryTokenStorage());
  await tester.pumpWidget(RepaintBoundary(key:key,child:MaterialApp(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),home:FaceRecognitionScreen(biometricService:binding,apiClient:api))));
  await tester.pumpAndSettle();
  expect(binding.authCalls,0);expect(api.postedPaths,isEmpty);expect(binding.enabled,isFalse);
  expect(find.text('Biometrics Failed'),findsOneWidget);
  expect(find.textContaining("We couldn't recognize your biometric profile."),findsOneWidget);
  await shot(tester,key,'biometrics-unavailable');
  await tester.pumpWidget(const SizedBox());await tester.pump();
 });
}

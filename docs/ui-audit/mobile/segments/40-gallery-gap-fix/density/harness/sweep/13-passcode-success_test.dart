import '../../../../39-consolidated-final-mobile-fix/harness/sweep/capture_fonts.dart';
import 'dart:async';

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
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import '../../../../../entry_audit_test.dart' as fonts;
import '../../../../13-passcode-success/harness/passcode_setup_capture_before.dart' as before;
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../../../../../../../test/helpers/fake_prefs_storage.dart';
import '../../../../../../../../test/helpers/set_design_size.dart';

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
  Object? nextError, getError;
  Completer<void>? postGate;
  CancelToken? lastCancel;
  bool hasPasscodeResponse = false;
  final getPaths = <String>[];

  @override
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) async {
    getPaths.add(path);
    if (getError != null) throw getError!;
    if (path == '/passcode') {
      return Response<T>(
        requestOptions: RequestOptions(path: path),
        statusCode: 200,
        data: <String, dynamic>{'hasPasscode': hasPasscodeResponse} as T,
      );
    }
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
    if (path == '/passcode') {
      lastCancel = cancelToken;
      await postGate?.future;
    }
    final error = nextError;
    if (error != null) throw error;
    if (path == '/passcode') hasPasscodeResponse = true;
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

class _FailingPrefs extends FakePrefsStorage {
  bool fail = true;
  @override
  Future<void> setBiometricsPrompted(bool value) async {
    if (fail) throw StateError('Simulated offer storage failure');
    await super.setBiometricsPrompted(value);
  }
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
          builder: (_, _) => phase=='before'?const before.PasscodeSetupScreen():const PasscodeSetupScreen(),
        ),
        GoRoute(
          path: '/cover',
          builder: (_, _) => const Scaffold(body: Text('COVER')),
        ),
        GoRoute(
          path: AppRoutes.enterPasscode,
          builder: (_, _) =>
              const Scaffold(body: Text('Existing Passcode Verification')),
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


const phase=String.fromEnvironment('PHASE',defaultValue:'before');
final output='${Directory.current.path}/docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/13-passcode-success';
Future<void> snap(WidgetTester t,GlobalKey key,String name)async {
 await t.runAsync(()async{await Future<void>.delayed(const Duration(milliseconds:100));});await t.pump();
 final boundary=key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
 await t.runAsync(()async{final image=await boundary.toImage(pixelRatio:1);final bytes=await image.toByteData(format:ui.ImageByteFormat.png);File('$output/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());image.dispose();});expect(t.takeException(),isNull);
}
void main(){ setUpAll(loadFallbackFont);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/13-passcode-success/after').createSync(recursive:true);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/13-passcode-success/before').createSync(recursive:true);
 final sizes=[('390x844',const Size(390,844),47.0,34.0,1.0,0.0),('320x568',const Size(320,568),20.0,0.0,1.0,0.0),('360x640-text150',const Size(360,640),24.0,24.0,1.5,0.0),('414x896',const Size(414,896),44.0,34.0,1.0,0.0),('430x932-text200',const Size(430,932),59.0,34.0,2.0,0.0),('568x320-landscape',const Size(568,320),0.0,24.0,1.0,0.0),('600x960-foldable',const Size(600,960),24.0,24.0,1.5,0.0),('320x568-text200',const Size(320,568),20.0,0.0,2.0,0.0),('844x390-notched',const Size(844,390),0.0,21.0,1.0,0.0),('844x390-notched-text200',const Size(844,390),0.0,21.0,2.0,0.0),('390x844-keyboard',const Size(390,844),47.0,34.0,1.0,300.0)];
 for(final size in sizes){for(final scene in ['success','handoff-retry']){testWidgets('$phase $scene ${size.$1}',(t)async{
 await fonts.setup(t);final platformFont=File('/home/pappy-coder/snap/flutter/common/flutter/engine/src/flutter/txt/third_party/fonts/Roboto-Medium.ttf').readAsBytesSync();await (FontLoader('Roboto')..addFont(Future.value(ByteData.sublistView(platformFont)))).load();await (FontLoader('Inter')..addFont(rootBundle.load('assets/fonts/Inter-Variable.ttf'))).load();t.view.physicalSize=size.$2;t.view.padding=FakeViewPadding(top:size.$3,bottom:size.$4,left:size.$1.contains('notched')?44:0,right:size.$1.contains('notched')?44:0);
 final h=_Harness();if(scene=='handoff-retry')h.prefs=_FailingPrefs();h.build();getIt.registerSingleton<ApiClient>(h.apiClient);getIt.registerSingleton<PasscodeRepository>(PasscodeRepository(h.apiClient));getIt.registerSingleton<PrefsStorage>(h.prefs);getIt.registerSingleton<BiometricService>(h.biometrics);getIt.registerSingleton<UiFeedbackService>(UiFeedbackService());addTearDown(getIt.reset);addTearDown(h.session.close);addTearDown(h.router.dispose);final key=GlobalKey();
 await t.pumpWidget(BlocProvider<SessionCubit>.value(value:h.session,child:RepaintBoundary(key:key,child:MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),scaffoldMessengerKey:AppGlobals.scaffoldMessengerKey,routerConfig:h.router,builder:(context,child)=>MediaQuery(data:MediaQuery.of(context).copyWith(textScaler:TextScaler.linear(size.$5)),child:child!)))));await t.pumpAndSettle();
 Future<void> digits(String value)async{for(final digit in value.split('')){final f=find.byKey(ValueKey('passcode-key-$digit'));await t.ensureVisible(f);await t.tap(f);await t.pump();}}
 await digits('2468');await digits('2468');await t.pumpAndSettle();
 t.view.viewInsets=FakeViewPadding(bottom:size.$6);await t.pumpAndSettle();
 if(scene=='handoff-retry'){final button=find.widgetWithText(FilledButton,'Continue');await t.ensureVisible(button);await t.tap(button);await t.pumpAndSettle();expect(find.textContaining('Your passcode is saved.'),findsOneWidget);}
 expect(h.apiClient.postedPaths.where((path)=>path=='/passcode').length,1);
 expect(find.text('Biometrics Offer'),findsNothing);expect(find.text('2468'),findsNothing);
 await snap(t,key,'$phase/$scene-top-${size.$1}');
 final action=scene=='success'?find.widgetWithText(FilledButton,'Continue'):find.widgetWithText(TextButton,'Continue');
 await t.ensureVisible(action);await t.pump();await snap(t,key,'$phase/$scene-action-${size.$1}');
 if(phase=='after'){expect(action.hitTestable(),findsOneWidget);if(scene=='success'){expect(find.byKey(const ValueKey('passcode-sheet-close')).hitTestable(),findsOneWidget);final rect=t.getRect(action);expect(rect.bottom,lessThanOrEqualTo(size.$2.height-size.$6-size.$4));}}
 await t.pumpWidget(const SizedBox());await t.pump();
 });}}
}

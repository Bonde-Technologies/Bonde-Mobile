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
import 'passcode_setup_screen_before.dart';
import 'passcode_success_sheet_before.dart' as receipt;
import 'package:bonde/core/widgets/bonde_result_sheet.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../../../../../test/helpers/fake_prefs_storage.dart';
import '../../../../../../test/helpers/set_design_size.dart';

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
  Completer<bool>? capabilityGate;
  bool capabilityFails = false;

  @override
  Future<bool> isBiometricAvailable() async {
    if (capabilityFails) throw StateError('Controlled capability failure');
    return await capabilityGate?.future ?? available;
  }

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
          builder: (_, _) => const PasscodeSetupScreen(),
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

void main() {
  Future<_Harness> pumpScreen(WidgetTester tester) async {
    setDesignSize(tester);

    if (!getIt.isRegistered<UiFeedbackService>()) {
      getIt.registerLazySingleton<UiFeedbackService>(UiFeedbackService.new);
    }
    final harness = _Harness();
    getIt.registerLazySingleton<ApiClient>(() => harness.apiClient);
    getIt.registerLazySingleton<PasscodeRepository>(
      () => PasscodeRepository(harness.apiClient),
    );
    getIt.registerLazySingleton<PrefsStorage>(() => harness.prefs);
    getIt.registerLazySingleton<BiometricService>(() => harness.biometrics);
    harness.build();
    addTearDown(() {
      getIt.unregister<ApiClient>();
      getIt.unregister<PasscodeRepository>();
      getIt.unregister<PrefsStorage>();
      getIt.unregister<BiometricService>();
      harness.session.close();
    });

    await tester.pumpWidget(
      BlocProvider<SessionCubit>(
        create: (_) => harness.session,
        child: MaterialApp.router(
          theme: BondeTheme.dark(),
          scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
          routerConfig: harness.router,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    return harness;
  }

  Future<void> fillDigits(WidgetTester tester, String digits) async {
    for (final digit in digits.split('')) {
      final key = find.byKey(ValueKey('passcode-key-$digit'));
      await tester.ensureVisible(key);
      await tester.tap(key);
      await tester.pump();
    }
  }

  testWidgets('baseline repeated primary pops the presenter during dismissal',(t)async{
    final nav=GlobalKey<NavigatorState>();
    await t.pumpWidget(MaterialApp(navigatorKey:nav,home:const Scaffold(body:Text('ROOT'))));
    unawaited(nav.currentState!.push(MaterialPageRoute<void>(builder:(context)=>Scaffold(body:TextButton(onPressed:()=>receipt.PasscodeSuccessSheet.show(context),child:const Text('PRESENTER'))))));
    await t.pumpAndSettle();await t.tap(find.text('PRESENTER'));await t.pumpAndSettle();
    final cb=t.widget<BondeResultSheet>(find.byType(BondeResultSheet)).onPrimaryAction;
    cb();cb();await t.pumpAndSettle();expect(find.text('ROOT'),findsOneWidget);expect(find.text('PRESENTER'),findsNothing);
  });
  testWidgets('baseline resumes abandoned continuation after cover is removed',(t)async{
    final h=await pumpScreen(t);final gate=Completer<bool>();h.biometrics.capabilityGate=gate;
    await fillDigits(t,'2468');await fillDigits(t,'2468');await settleSheet(t);
    await t.tap(find.text('Continue'));await t.pumpAndSettle();
    unawaited(h.router.push('/cover'));await t.pumpAndSettle();gate.complete(true);await t.pumpAndSettle();
    expect(find.text('COVER'),findsOneWidget);h.router.pop();await t.pumpAndSettle();
    expect(find.text('Biometrics Offer'),findsOneWidget);
  });
}
Future<void> settleSheet(WidgetTester t) async {await t.pump();await t.pump(const Duration(milliseconds:350));await t.pump();}

import 'package:bonde/core/config/app_config.dart';
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/network/dio_provider.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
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

class _Harness {
  _Harness() {
    tokenStorage = _InMemoryTokenStorage();
    apiClient = _RecordingApiClient(tokenStorage);
    session = SessionCubit(tokenStorage: tokenStorage, apiClient: apiClient);
  }

  late _InMemoryTokenStorage tokenStorage;
  late _RecordingApiClient apiClient;
  late SessionCubit session;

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
    harness.build();
    addTearDown(() {
      getIt.unregister<ApiClient>();
      getIt.unregister<PasscodeRepository>();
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
    for (int i = 0; i < digits.length; i++) {
      await tester.enterText(find.byType(TextField).at(i), digits[i]);
    }
    await tester.pump();
  }

  testWidgets('renders the create step with a disabled Continue', (
    tester,
  ) async {
    await pumpScreen(tester);

    expect(find.text('Create Passcode'), findsOneWidget);
    expect(
      find.text('Choose a 4-digit passcode to secure your account'),
      findsOneWidget,
    );
    expect(find.byType(TextField), findsNWidgets(4));

    await tester.tap(find.text('Continue'));
    await tester.pump();
    expect(harnessApiPosts(tester), isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('entering 4 digits advances to the confirm step', (tester) async {
    await pumpScreen(tester);

    await fillDigits(tester, '1234');

    // Title + the confirm button both read "Confirm Passcode".
    expect(find.text('Confirm Passcode'), findsNWidgets(2));
    expect(find.text('Re-enter your 4-digit passcode'), findsOneWidget);
    expect(find.text('Create Passcode'), findsNothing);
  });

  testWidgets('back arrow on the confirm step returns to create', (
    tester,
  ) async {
    await pumpScreen(tester);

    await fillDigits(tester, '1234');
    expect(find.text('Confirm Passcode'), findsNWidgets(2));

    await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
    await tester.pump();

    expect(find.text('Create Passcode'), findsOneWidget);
  });

  testWidgets('a mismatched confirm flags the error and resets', (
    tester,
  ) async {
    await pumpScreen(tester);

    await fillDigits(tester, '1234'); // create
    await fillDigits(tester, '5555'); // confirm (mismatch)

    final subtitle = tester.widget<Text>(
      find.text('Re-enter your 4-digit passcode'),
    );
    expect(subtitle.style?.color, Brand.error);

    await tester.pump(const Duration(milliseconds: 700));
    expect(tester.widget<Text>(find.text('Re-enter your 4-digit passcode')).style?.color, isNot(Brand.error));
    expect(harnessApiPosts(tester), isEmpty);
  });

  testWidgets('a matching confirm creates the passcode and lands on success', (
    tester,
  ) async {
    final harness = await pumpScreen(tester);

    await fillDigits(tester, '1234'); // create
    await fillDigits(tester, '1234'); // confirm (match)
    await settleSheet(tester);

    expect(harness.apiClient.postedPaths, contains('/passcode'));
    expect(harness.apiClient.postedBodies.last['passcode'], '1234');

    // Success sheet appears over the setup screen.
    expect(find.text("You're All Set"), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);

    // Continue routes to the homepage.
    await tester.tap(find.text('Continue'));
    await settleSheet(tester);
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('dismissing the success sheet via the close X also lands home', (
    tester,
  ) async {
    await pumpScreen(tester);

    await fillDigits(tester, '1234'); // create
    await fillDigits(tester, '1234'); // confirm (match)
    await settleSheet(tester);

    expect(find.text("You're All Set"), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('passcode-sheet-close')));
    await settleSheet(tester);
    expect(find.text('Home'), findsOneWidget);
  });
}

/// Bounded pumps for the modal sheet animations. `pumpAndSettle` is unusable
/// here: the setup screen keeps a focused OTP caret blinking behind the sheet,
/// so frames are scheduled forever.
Future<void> settleSheet(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
}

/// Resolves the current [PasscodeRepository] to inspect posted requests.
List<String> harnessApiPosts(WidgetTester _) =>
    (getIt<ApiClient>() as _RecordingApiClient).postedPaths;
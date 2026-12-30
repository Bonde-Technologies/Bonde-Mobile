import 'dart:async';

import 'package:bonde/core/config/app_config.dart';
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/constants/endpoints.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/models/session_state.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/network/dio_provider.dart';
import 'package:bonde/core/router/app_back_button_dispatcher.dart';
import 'package:bonde/core/router/app_router.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/storage/offline_cache.dart';
import 'package:bonde/core/storage/token_storage.dart';
import 'package:bonde/core/widgets/bonde_bottom_nav_bar.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:bonde/features/approvals/presentation/approval_center_screen.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/auth/presentation/set_new_password_screen.dart';
import 'package:bonde/features/cards/presentation/create_card_screen.dart';
import 'package:bonde/features/chats/presentation/chat_screen.dart';
import 'package:bonde/features/finance/kyc_entry_screen.dart';
import 'package:bonde/features/home/presentation/widgets/home_insight_talk.dart';
import 'package:bonde/features/home/presentation/widgets/home_quick_actions.dart';
import 'package:bonde/features/transactions/presentation/transactions_screen.dart';
import 'package:bonde/features/wallet/presentation/wallet_flow_screens.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

import '../../helpers/asset_mock.dart';
import '../../helpers/set_design_size.dart';

class _FakeOfflineCache implements OfflineCache {
  @override
  Future<void> init() async {}
  @override
  Future<T?> read<T>(String key) async => null;
  @override
  Future<void> write<T>(String key, T value) async {}
  @override
  Future<void> delete(String key) async {}
  @override
  Future<void> clear() async {}
}

class _FakeTokenStorage implements TokenStorage {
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

/// Canned [ApiClient] so no test touches the network.
///
/// A real Dio request leaves a pending timer behind in `fake_async`, which fails
/// the test with "A Timer is still pending" even when the assertion passed.
/// The email-verification screen fires an OTP resend from `initState`, so any
/// test that lands on it needs this rather than the real client.
class _FakeApiClient extends ApiClient {
  _FakeApiClient()
    : super(
        DioProvider(
          config: const AppConfig(
            apiBaseUrl: 'http://localhost:3001/api',
            supabaseUrl: '',
            socketUrl: '',
            flavor: AppFlavor.dev,
            appName: 'Bonde',
          ),
          tokenStorage: _FakeTokenStorage(),
        ),
      );

  static final Map<String, dynamic> _payloads = <String, dynamic>{
    Endpoints.chats: <String, dynamic>{'items': <dynamic>[], 'total': 0},
    '/profile/preferences': <String, dynamic>{
      'language': 'en',
      'region': 'NG',
      'theme': 'dark',
    },
    '/finance/overview': <String, dynamic>{
      'userId': 'u-1',
      'capabilities': {
        'bankingProvider': 'flutterwave',
        'bankingConfigured': true,
      },
      'customer': {'bankStatus': 'PENDING'},
    },
    '/notifications': <String, dynamic>{
      'items': <dynamic>[],
      'total': 0,
      'page': 1,
      'pageSize': 20,
      'totalPages': 0,
    },
    '/billing/summary': <String, dynamic>{
      'credits': <String, dynamic>{'total': 100, 'spendable': 100},
    },
    Endpoints.profile: <String, dynamic>{
      'id': 'u-1',
      'fullName': 'Amina Yusuf',
      'email': 'amina@bonde.app',
      'emailVerified': true,
      'phoneVerified': true,
    },
    Endpoints.authMe: <String, dynamic>{
      'email': 'amina@bonde.app',
      'role': 'USER',
    },
    Endpoints.passcode: <String, dynamic>{'hasPasscode': true},
  };

  static final writes = <String>[];

  Future<Response<T>> _respond<T>(String path) async => Response<T>(
    requestOptions: RequestOptions(path: path),
    data: _payloads[path] as T?,
  );

  @override
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) => _respond<T>(path);

  @override
  Future<Response<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
    bool showProcessing = true,
  }) {
    writes.add(path);
    return _respond<T>(path);
  }

  @override
  Future<Response<T>> postIdempotent<T>(
    String path, {
    required Object data,
    required String key,
  }) {
    writes.add(path);
    return _respond<T>(path);
  }

  @override
  Future<Response<T>> patch<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
    bool showProcessing = true,
  }) {
    writes.add(path);
    return _respond<T>(path);
  }

  @override
  Future<Response<T>> put<T>(
    String path, {
    Object? data,
    CancelToken? cancelToken,
  }) {
    writes.add(path);
    return _respond<T>(path);
  }

  @override
  Future<Response<T>> delete<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) {
    writes.add(path);
    return _respond<T>(path);
  }
}

/// Exposes `emit` so a test can place the cubit in a specific state without
/// driving a real login. The router reads `state` synchronously at
/// redirect-time, so no network round trip is needed.
class _ControllableSessionCubit extends SessionCubit {
  _ControllableSessionCubit()
    : super(tokenStorage: _FakeTokenStorage(), apiClient: _FakeApiClient());

  void forceState(SessionState next) => emit(next);
}

/// A hydrated, already-unlocked session — i.e. the state after a fresh login or
/// after the passcode unlock gate released the user. Passcode unlock only ever
/// applies to a restored session, so the default here keeps these cases about
/// the onboarding gates rather than the lock.
SessionState _authenticated({
  bool emailVerified = true,
  bool phoneVerified = true,
  bool? passcodeSet = true,
  bool passcodeUnlocked = true,
  bool isRestoredSession = false,
}) => SessionState.authenticated(
  session: AuthSessionData(
    accessToken: 'access',
    refreshToken: 'refresh',
    expiry: DateTime.now().add(const Duration(hours: 1)),
  ),
  passcodeSet: passcodeSet,
  user: AuthUserData(
    id: 'u-1',
    email: 'amina@bonde.app',
    isEmailVerified: emailVerified,
    isPhoneVerified: phoneVerified,
  ),
  passcodeUnlocked: passcodeUnlocked,
  isRestoredSession: isRestoredSession,
);

/// A live session still waiting on stage 1 — the window between the token read
/// and `GET /passcode` landing. Nothing is knowable yet, not even whether a
/// passcode exists.
SessionState _authenticatedUnhydrated({bool? passcodeSet}) =>
    SessionState.authenticated(
      session: AuthSessionData(
        accessToken: 'access',
        refreshToken: 'refresh',
        expiry: DateTime.now().add(const Duration(hours: 1)),
      ),
      passcodeSet: passcodeSet,
    );

/// Stage 2 outstanding: the passcode question is answered but the profile is
/// not. This is the state a user sits in while typing their passcode, and the
/// reason the router must tolerate a null `user` for longer than it did.
SessionState _authenticatedProfilePending({
  bool passcodeSet = true,
  bool passcodeUnlocked = true,
}) => SessionState.authenticated(
  session: AuthSessionData(
    accessToken: 'access',
    refreshToken: 'refresh',
    expiry: DateTime.now().add(const Duration(hours: 1)),
  ),
  passcodeSet: passcodeSet,
  passcodeUnlocked: passcodeUnlocked,
);

void main() {
  setUpAll(() async {
    await dotenv.load();
    configureDependencies();
    final di = GetIt.instance;
    di.allowReassignment = true;
    di.registerLazySingleton<TokenStorage>(_FakeTokenStorage.new);
    di.registerSingleton<OfflineCache>(_FakeOfflineCache());
    // Screens resolve ApiClient from the container, so the override has to
    // happen here rather than on the cubit under test.
    di.registerSingleton<ApiClient>(_FakeApiClient());
  });

  final quickDestinations = [
    ('Fund Wallet', AppRoutes.fundWallet, FundWalletScreen),
    ('Create Card', AppRoutes.createCard, CreateCardScreen),
    ('Approvals', AppRoutes.approvals, ApprovalCenterScreen),
    ('Activity', AppRoutes.transactions, TransactionsScreen),
  ];
  Map<String, dynamic> quickPayloads() => {
    Endpoints.wallet: {
      'balance': '100.00',
      'currency': 'NGN',
      'isActive': true,
    },
    Endpoints.walletBudget: {
      'currency': 'NGN',
      'cardSpent': '0.00',
      'cardLimit': '0.00',
    },
    Endpoints.transactionsRecent: <dynamic>[],
    Endpoints.transactions: {
      'items': <dynamic>[],
      'total': 0,
      'page': 1,
      'pageSize': 20,
      'totalPages': 0,
    },
    Endpoints.approvals: {
      'items': <dynamic>[],
      'total': 0,
      'page': 1,
      'pageSize': 20,
      'totalPages': 0,
    },
    '${Endpoints.cards}/creation-access': {
      'plan': 'FREE',
      'standard': {'active': 0, 'limit': 3},
      'ruleBased': {'active': 0, 'limit': 3},
      'canCreateStandard': true,
      'canCreateRuleBased': true,
      'configured': true,
      'customerReady': false,
      'issueFee': '0.00',
      'defaultBrand': 'Verve',
      'programmes': [
        {'brand': 'Verve', 'issueFee': '0.00'},
      ],
    },
  };
  void installQuickPayloads() {
    final extra = quickPayloads();
    final previous = {
      for (final key in extra.keys) key: _FakeApiClient._payloads[key],
    };
    _FakeApiClient._payloads.addAll(extra);
    _FakeApiClient.writes.clear();
    addTearDown(() {
      for (final entry in previous.entries) {
        if (entry.value == null) {
          _FakeApiClient._payloads.remove(entry.key);
        } else {
          _FakeApiClient._payloads[entry.key] = entry.value!;
        }
      }
    });
  }

  testWidgets('real shell tabs keep system Back history', (tester) async {
    setDesignSize(tester);
    mockImageAssets(tester);
    installQuickPayloads();
    final cubit = _ControllableSessionCubit();
    addTearDown(cubit.close);
    await tester.pump();
    cubit.forceState(_authenticated());
    final router = createRouter(cubit);
    final dispatcher = AppBackButtonDispatcher(
      router: router,
      session: cubit,
      navigatorKey: AppGlobals.navigatorKey,
    );
    addTearDown(() {
      dispatcher.dispose();
      router.dispose();
    });
    router.go(AppRoutes.home);
    await tester.pumpWidget(
      BlocProvider<SessionCubit>.value(
        value: cubit,
        child: MaterialApp.router(
          routerDelegate: router.routerDelegate,
          routeInformationParser: router.routeInformationParser,
          routeInformationProvider: router.routeInformationProvider,
          backButtonDispatcher: dispatcher,
          onNavigationNotification: dispatcher.onNavigationNotification,
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final tab in ['Wallet', 'Transaction']) {
      await tester.tap(
        find.descendant(
          of: find.byType(BondeBottomNavBar),
          matching: find.text(tab),
        ),
      );
      await tester.pumpAndSettle();
    }
    expect(router.state.uri.path, AppRoutes.transactions);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(router.state.uri.path, AppRoutes.wallet);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(router.state.uri.path, AppRoutes.home);
    await tester.pumpWidget(const SizedBox());
  });

  for (final destination in quickDestinations) {
    testWidgets(
      'Home shortcut ${destination.$1} opens its real route without a financial mutation',
      (tester) async {
        setDesignSize(tester);
        mockImageAssets(tester);
        installQuickPayloads();
        final cubit = _ControllableSessionCubit();
        addTearDown(cubit.close);
        await tester.pump();
        cubit.forceState(_authenticated());
        final router = createRouter(cubit);
        addTearDown(router.dispose);
        router.go(AppRoutes.home);
        await tester.pumpWidget(
          BlocProvider<SessionCubit>.value(
            value: cubit,
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();
        final control = find.descendant(
          of: find.byType(HomeQuickActions),
          matching: find.text(destination.$1),
        );
        await tester.ensureVisible(control);
        await tester.tap(control);
        await tester.pumpAndSettle();
        expect(router.state.uri.path, destination.$2);
        expect(find.byType(destination.$3), findsOneWidget);
        expect(
          _FakeApiClient.writes,
          isEmpty,
          reason:
              'Opening a shortcut must not initiate setup,proof,issue or payment',
        );
        if (destination.$1 != 'Activity') {
          _FakeApiClient._payloads[Endpoints.wallet] = {
            'balance': '200.00',
            'currency': 'NGN',
            'isActive': true,
          };
          router.pop();
          await tester.pumpAndSettle();
          expect(router.state.uri.path, AppRoutes.home);
          expect(find.text('₦200.00'), findsOneWidget);
        }
        await tester.pumpWidget(const SizedBox());
      },
    );
    testWidgets(
      '${destination.$1} keeps the actual restored-session passcode gate',
      (tester) async {
        setDesignSize(tester);
        mockImageAssets(tester);
        installQuickPayloads();
        final cubit = _ControllableSessionCubit();
        addTearDown(cubit.close);
        await tester.pump();
        cubit.forceState(
          _authenticated(isRestoredSession: true, passcodeUnlocked: false),
        );
        final router = createRouter(cubit);
        addTearDown(router.dispose);
        router.go(destination.$2);
        await tester.pumpWidget(
          BlocProvider<SessionCubit>.value(
            value: cubit,
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();
        expect(router.state.uri.path, AppRoutes.enterPasscode);
        expect(find.byType(destination.$3), findsNothing);
        expect(_FakeApiClient.writes, isEmpty);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
  for (final cover in [AppRoutes.approvals, AppRoutes.transactions]) {
    testWidgets(
      'offstage Home shortcut cannot cross the real shell boundary at $cover',
      (tester) async {
        setDesignSize(tester);
        mockImageAssets(tester);
        installQuickPayloads();
        final cubit = _ControllableSessionCubit();
        addTearDown(cubit.close);
        await tester.pump();
        cubit.forceState(_authenticated());
        final router = createRouter(cubit);
        addTearDown(router.dispose);
        router.go(AppRoutes.home);
        await tester.pumpWidget(
          BlocProvider<SessionCubit>.value(
            value: cubit,
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();
        final callback = tester
            .widget<HomeQuickActions>(find.byType(HomeQuickActions))
            .actions
            .first
            .onTap!;
        if (cover == AppRoutes.transactions) {
          router.go(cover);
        } else {
          unawaited(router.push(cover));
        }
        await tester.pumpAndSettle();
        callback();
        await tester.pumpAndSettle();
        expect(router.state.uri.path, cover);
        expect(find.byType(FundWalletScreen), findsNothing);
        expect(_FakeApiClient.writes, isEmpty);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }

  for (final source in [
    AppRoutes.home,
    AppRoutes.settings,
    '${AppRoutes.profile}/edit',
  ]) {
    testWidgets(
      'confirmed KYC receipt from $source returns Home after dismissal',
      (tester) async {
        setDesignSize(tester);
        mockImageAssets(tester);
        final oldOverview = _FakeApiClient._payloads['/finance/overview'];
        _FakeApiClient._payloads['/finance/overview'] = {
          'userId': 'u-1',
          'capabilities': {
            'bankingProvider': 'flutterwave',
            'bankingConfigured': true,
          },
          'customer': {'bankStatus': 'READY'},
        };
        addTearDown(
          () => _FakeApiClient._payloads['/finance/overview'] = oldOverview,
        );
        final cubit = _ControllableSessionCubit();
        addTearDown(cubit.close);
        await tester.pump();
        cubit.forceState(_authenticated());
        final router = createRouter(cubit);
        addTearDown(router.dispose);
        router.go(source);
        await tester.pumpWidget(
          BlocProvider<SessionCubit>.value(
            value: cubit,
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();
        unawaited(router.push<void>(AppRoutes.kycVerification));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('kyc-view-receipt')));
        await tester.pumpAndSettle();
        final home = find.byKey(const ValueKey('kyc-receipt-home'));
        await tester.ensureVisible(home);
        await tester.tap(home);
        await tester.pump();
        expect(router.state.uri.path, AppRoutes.kycVerification);
        await tester.pumpAndSettle();
        expect(router.state.uri.path, AppRoutes.home);
        expect(find.byType(KycEntryScreen), findsNothing);
      },
    );
  }

  for (final source in [AppRoutes.settings, AppRoutes.profile]) {
    testWidgets(
      'Identity verification from $source opens KYC entry and Back returns to source',
      (tester) async {
        setDesignSize(tester);
        mockImageAssets(tester);
        final cubit = _ControllableSessionCubit();
        addTearDown(cubit.close);
        await tester.pump();
        cubit.forceState(_authenticated());
        final router = createRouter(cubit);
        addTearDown(router.dispose);
        router.go(source);
        await tester.pumpWidget(
          BlocProvider<SessionCubit>.value(
            value: cubit,
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();
        if (source == AppRoutes.profile) {
          // The verification control is in Edit profile's personal details.
          unawaited(router.push<void>('${AppRoutes.profile}/edit'));
          await tester.pumpAndSettle();
        }
        final action = find.text('Identity verification');
        await tester.ensureVisible(action);
        await tester.tap(action);
        await tester.pumpAndSettle();
        expect(router.state.uri.path, AppRoutes.kycVerification);
        expect(find.byType(KycEntryScreen), findsOneWidget);
        expect(find.byKey(const ValueKey('kyc-bvn')), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('kyc-back')));
        await tester.pumpAndSettle();
        expect(
          router.state.uri.path,
          source == AppRoutes.profile ? '${AppRoutes.profile}/edit' : source,
        );
      },
    );
  }

  testWidgets(
    'reset route preserves the opaque ticket without decoding it twice',
    (tester) async {
      setDesignSize(tester);
      mockImageAssets(tester);
      final cubit = _ControllableSessionCubit();
      addTearDown(cubit.close);
      cubit.forceState(const SessionState.loggedOut());
      final router = createRouter(cubit);
      addTearDown(router.dispose);
      const ticket = 'opaque%2Fticket+with/slash';
      router.go('${AppRoutes.resetPassword}/${Uri.encodeComponent(ticket)}');
      await tester.pumpWidget(
        BlocProvider<SessionCubit>.value(
          value: cubit,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<SetNewPasswordScreen>(find.byType(SetNewPasswordScreen))
            .resetToken,
        ticket,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('center navbar button opens AI directly without a mutation', (
    tester,
  ) async {
    setDesignSize(tester);
    mockImageAssets(tester);
    final cubit = _ControllableSessionCubit();
    addTearDown(cubit.close);
    await tester.pump();
    cubit.forceState(_authenticated());
    final router = createRouter(cubit);
    addTearDown(router.dispose);
    router.go(AppRoutes.home);
    await tester.pumpWidget(
      BlocProvider<SessionCubit>.value(
        value: cubit,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('bonde-nav-action')));
    await tester.pumpAndSettle();
    expect(find.byType(ChatScreen), findsOneWidget);
    expect(router.state.uri.path, AppRoutes.chat);
    expect(find.text('Quick actions'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final entry in ['draft', 'send', 'center', 'covered-center']) {
    testWidgets(
      'Home $entry uses the real AI route and preserves intended payload',
      (tester) async {
        setDesignSize(tester);
        mockImageAssets(tester);
        installQuickPayloads();
        final cubit = _ControllableSessionCubit();
        addTearDown(cubit.close);
        await tester.pump();
        cubit.forceState(_authenticated());
        final router = createRouter(cubit);
        addTearDown(router.dispose);
        router.go(AppRoutes.home);
        await tester.pumpWidget(
          BlocProvider<SessionCubit>.value(
            value: cubit,
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();
        final talk = tester.widget<HomeInsightTalk>(
          find.byType(HomeInsightTalk),
        );
        final center = tester
            .widget<BondeBottomNavBar>(find.byType(BondeBottomNavBar))
            .onActionTap!;
        _FakeApiClient.writes.clear();
        if (entry == 'covered-center') {
          unawaited(router.push<Object?>(AppRoutes.approvals));
          await tester.pumpAndSettle();
          center();
          await tester.pumpAndSettle();
          expect(router.state.uri.path, AppRoutes.approvals);
          expect(find.byType(ChatScreen), findsNothing);
          expect(_FakeApiClient.writes, isEmpty);
        } else {
          talk.controller.value = const TextEditingValue(
            text: '  Explain my budget  ',
            selection: TextSelection(baseOffset: 2, extentOffset: 9),
          );
          if (entry == 'center') {
            center();
            center();
            center();
          } else if (entry == 'send') {
            talk.onSend();
            talk.onSend();
          } else {
            talk.onOpen();
            talk.onOpen();
          }
          await tester.pumpAndSettle();
          expect(router.state.uri.path, AppRoutes.chat);
          expect(find.byType(ChatScreen), findsOneWidget);
          final chat = tester.widget<ChatScreen>(find.byType(ChatScreen));
          if (entry == 'draft') {
            expect(chat.initialDraft?.text, '  Explain my budget  ');
            expect(
              chat.initialDraft?.selection,
              const TextSelection(baseOffset: 2, extentOffset: 9),
            );
            expect(chat.initialQuery, isNull);
          }
          if (entry == 'send') {
            expect(chat.initialQuery, 'Explain my budget');
            expect(
              _FakeApiClient.writes.where((path) => path == Endpoints.chats),
              hasLength(1),
            );
          } else {
            expect(_FakeApiClient.writes, isEmpty);
          }
        }
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      },
    );
  }

  testWidgets('Home shell consumes the bottom safe inset once', (tester) async {
    setDesignSize(tester);
    mockImageAssets(tester);
    tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
    installQuickPayloads();
    final cubit = _ControllableSessionCubit();
    addTearDown(cubit.close);
    await tester.pump();
    cubit.forceState(_authenticated());
    final router = createRouter(cubit);
    addTearDown(router.dispose);
    router.go(AppRoutes.home);
    await tester.pumpWidget(
      BlocProvider<SessionCubit>.value(
        value: cubit,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    final home = find.byType(BondeScaffold).first;
    expect(MediaQuery.paddingOf(tester.element(home)).bottom, 0);
    final nav = find.byType(BondeBottomNavBar);
    expect(MediaQuery.paddingOf(tester.element(nav)).bottom, 34);
    await tester.pumpWidget(const SizedBox());
  });

  /// Pumps the real router from [from] with the cubit pre-loaded to [state],
  /// and returns the location the gate settled on.
  Future<String> resolve(
    WidgetTester tester,
    SessionState state,
    String from,
  ) async {
    setDesignSize(tester);
    mockImageAssets(tester);

    final cubit = _ControllableSessionCubit();
    addTearDown(cubit.close);
    // The constructor starts a restore against empty storage. That restore
    // emits asynchronously and would land *after* a forced state, silently
    // reverting the test to loggedOut — so drain it first, then force.
    await tester.pump();
    cubit.forceState(state);
    // Guards against that race reappearing as a confusing redirect failure.
    expect(cubit.state, state, reason: 'the forced state did not stick');

    final router = createRouter(cubit);
    addTearDown(router.dispose);
    router.go(from);
    // BondeApp normally supplies this provider; the real screens read it, so
    // the gate tests have to as well.
    await tester.pumpWidget(
      BlocProvider<SessionCubit>.value(
        value: cubit,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    final location = router.routerDelegate.currentConfiguration.uri.toString();

    // Unmount before the test ends. Some onboarding screens own periodic timers
    // (the email OTP resend countdown), and flutter_test fails any test that
    // ends with one still pending; disposing the route cancels them.
    await tester.pumpWidget(const SizedBox.shrink());

    return location;
  }

  /// Like [resolve] but never settles.
  ///
  /// `pumpAndSettle` waits for pending timers to drain, and the email
  /// verification screen owns a one-second resend countdown that never does.
  /// The redirect has already been applied by the time the single [pump]
  /// returns, so the settled location is not needed to assert it.
  Future<String> resolveWithoutSettling(
    WidgetTester tester,
    SessionState state,
    String from,
  ) async {
    setDesignSize(tester);
    mockImageAssets(tester);

    final cubit = _ControllableSessionCubit();
    addTearDown(cubit.close);
    await tester.pump();
    cubit.forceState(state);
    expect(cubit.state, state, reason: 'the forced state did not stick');

    final router = createRouter(cubit);
    addTearDown(router.dispose);
    router.go(from);
    await tester.pumpWidget(
      BlocProvider<SessionCubit>.value(
        value: cubit,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    // The router only resolves the redirect once it is attached to a widget
    // tree, which takes a frame or two. Pumping a bounded number of times
    // applies it without waiting on the screen's resend countdown.
    for (var i = 0; i < 4; i++) {
      await tester.pump();
    }

    final location = router.routerDelegate.currentConfiguration.uri.toString();

    // Unmount so the countdown timer is cancelled before the test ends.
    await tester.pumpWidget(const SizedBox.shrink());

    return location;
  }

  group('AppRoutes.isAuthRoute', () {
    test('covers the sign-in flow and the password-reset prefix', () {
      expect(AppRoutes.isAuthRoute(AppRoutes.login), isTrue);
      expect(AppRoutes.isAuthRoute(AppRoutes.register), isTrue);
      expect(AppRoutes.isAuthRoute(AppRoutes.forgotPassword), isTrue);
      // Prefix-matched, so the per-email reset screen counts too.
      expect(
        AppRoutes.isAuthRoute('${AppRoutes.forgotPassword}/a@b.com'),
        isTrue,
      );
    });

    test('does not treat protected or onboarding routes as auth routes', () {
      expect(AppRoutes.isAuthRoute(AppRoutes.home), isFalse);
      expect(AppRoutes.isAuthRoute(AppRoutes.splash), isFalse);
      expect(AppRoutes.isAuthRoute(AppRoutes.onboarding), isFalse);
    });

    test('guest routes cover splash, onboarding and the sign-in flow', () {
      expect(AppRoutes.isGuestRoute(AppRoutes.splash), isTrue);
      expect(AppRoutes.isGuestRoute(AppRoutes.onboarding), isTrue);
      expect(AppRoutes.isGuestRoute(AppRoutes.login), isTrue);
      expect(AppRoutes.isGuestRoute(AppRoutes.register), isTrue);
      expect(AppRoutes.isGuestRoute('${AppRoutes.resetPassword}/tok'), isTrue);
      expect(AppRoutes.isGuestRoute(AppRoutes.home), isFalse);
      expect(AppRoutes.isGuestRoute(AppRoutes.wallet), isFalse);
    });
  });

  group('logged out', () {
    testWidgets('a deep link into the shell is sent to login', (tester) async {
      final location = await resolve(
        tester,
        const SessionState.loggedOut(),
        AppRoutes.home,
      );

      expect(location, AppRoutes.login);
    });

    testWidgets(
      'the permission pre-prompt redirects to login when logged out',
      (tester) async {
        final location = await resolve(
          tester,
          const SessionState.loggedOut(),
          AppRoutes.notificationPermission,
        );

        expect(location, AppRoutes.login);
      },
    );

    testWidgets('splash advances to onboarding rather than hanging', (
      tester,
    ) async {
      // Splash is a guest route, so the logged-out redirect leaves it alone and
      // its 2.5s entrance hands over to the carousel.
      final location = await resolve(
        tester,
        const SessionState.loggedOut(),
        AppRoutes.splash,
      );

      expect(location, AppRoutes.onboarding);
    });

    testWidgets('onboarding is reachable instead of bouncing to login', (
      tester,
    ) async {
      // This is the step the splash sequence routes into. It was excluded from
      // `authRoutes`, so the logged-out redirect treated it as protected and
      // sent it straight to /login — the carousel could never render.
      final location = await resolve(
        tester,
        const SessionState.loggedOut(),
        AppRoutes.onboarding,
      );

      expect(location, AppRoutes.onboarding);
    });

    testWidgets('an expired session is treated as logged out', (tester) async {
      final location = await resolve(
        tester,
        const SessionState.sessionExpired(),
        AppRoutes.home,
      );

      expect(location, AppRoutes.login);
    });

    testWidgets('login itself is left alone', (tester) async {
      final location = await resolve(
        tester,
        const SessionState.loggedOut(),
        AppRoutes.login,
      );

      expect(location, AppRoutes.login);
    });
  });

  group('session still restoring', () {
    testWidgets(
      'slow restore holds the completed splash and then opens onboarding',
      (tester) async {
        setDesignSize(tester);
        mockImageAssets(tester);
        final cubit = _ControllableSessionCubit();
        addTearDown(cubit.close);
        await tester.pump();
        cubit.forceState(const SessionState.unknown());
        final router = createRouter(cubit);
        addTearDown(router.dispose);
        await tester.pumpWidget(
          BlocProvider<SessionCubit>.value(
            value: cubit,
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pump(const Duration(milliseconds: 1400));
        await tester.pump();
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          AppRoutes.splash,
        );
        cubit.forceState(const SessionState.loggedOut());
        await tester.pumpAndSettle();
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          AppRoutes.onboarding,
        );
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );

    testWidgets(
      'any protected route holds on the loading screen until the state is known',
      (tester) async {
        // The important property: a protected screen must not flash before we
        // know whether there is a session. Splash plays its animation first and
        // hands over to /loading once the restore is still outstanding.
        for (final from in [
          AppRoutes.home,
          AppRoutes.profile,
          AppRoutes.wallet,
        ]) {
          // `resolve` settles, which the loading screen's progress indicator
          // never lets it do — it animates forever.
          final location = await resolveWithoutSettling(
            tester,
            const SessionState.unknown(),
            from,
          );
          expect(location, AppRoutes.loading, reason: 'deep link to $from');
        }
      },
    );

    testWidgets('splash itself is left alone while restoring', (tester) async {
      // Not settled: the splash animation hands over to /loading once it ends,
      // and that spinner never settles either.
      final location = await resolveWithoutSettling(
        tester,
        const SessionState.unknown(),
        AppRoutes.splash,
      );

      expect(location, AppRoutes.splash);
    });

    testWidgets('the loading screen does not redirect itself away', (
      tester,
    ) async {
      final location = await resolveWithoutSettling(
        tester,
        const SessionState.unknown(),
        AppRoutes.loading,
      );

      expect(location, AppRoutes.loading);
    });
  });

  group('authenticated', () {
    testWidgets('login is redirected to the shell', (tester) async {
      final location = await resolve(tester, _authenticated(), AppRoutes.login);

      expect(location, AppRoutes.home);
    });

    testWidgets('register is redirected to the shell', (tester) async {
      final location = await resolve(
        tester,
        _authenticated(),
        AppRoutes.register,
      );

      expect(location, AppRoutes.home);
    });

    testWidgets('the password-reset flow is redirected to the shell', (
      tester,
    ) async {
      final location = await resolve(
        tester,
        _authenticated(),
        '${AppRoutes.forgotPassword}/amina@bonde.app',
      );

      expect(location, AppRoutes.home);
    });

    testWidgets('splash is redirected to the shell', (tester) async {
      final location = await resolve(
        tester,
        _authenticated(),
        AppRoutes.splash,
      );

      expect(location, AppRoutes.home);
    });

    testWidgets('a protected route is left alone', (tester) async {
      final location = await resolve(
        tester,
        _authenticated(),
        AppRoutes.profile,
      );

      expect(location, AppRoutes.profile);
    });

    testWidgets('the notification permission pre-prompt is reachable', (
      tester,
    ) async {
      final location = await resolve(
        tester,
        _authenticated(),
        AppRoutes.notificationPermission,
      );

      // No gate owns it and it is neither an auth nor a guest route, so an
      // authenticated user should land on it, not be bounced to the shell.
      expect(location, AppRoutes.notificationPermission);
    });
  });

  group('onboarding gates', () {
    testWidgets('an unverified phone does not trap the user in verification', (
      tester,
    ) async {
      // Phone verification is not a redirect. The user reaches the dashboard
      // and the banner asks them there — there is no gate to bounce off and no
      // skip flag that could keep them stuck.
      final location = await resolve(
        tester,
        _authenticated(phoneVerified: false),
        AppRoutes.home,
      );

      expect(location, AppRoutes.home);
    });

    testWidgets('an unverified phone is never redirected into verification', (
      tester,
    ) async {
      for (final from in [
        AppRoutes.home,
        AppRoutes.profile,
        AppRoutes.wallet,
      ]) {
        final location = await resolve(
          tester,
          _authenticated(phoneVerified: false),
          from,
        );

        expect(
          location,
          isNot(AppRoutes.phoneVerification),
          reason: 'redirected to phone verification from $from',
        );
      }
    });

    testWidgets('the phone flow is reachable on demand from the shell', (
      tester,
    ) async {
      // The banner's only job: make sure the route is not blocked once the
      // user deliberately walks into it.
      final location = await resolve(
        tester,
        _authenticated(phoneVerified: false),
        AppRoutes.phoneVerification,
      );

      expect(location, AppRoutes.phoneVerification);
    });

    testWidgets('biometrics are no longer an onboarding gate', (tester) async {
      // The passcode is the only local credential the flow collects now; a
      // user without biometrics enrolled is not sent to an enrollment screen.
      final location = await resolve(
        tester,
        _authenticated(phoneVerified: true),
        AppRoutes.home,
      );

      expect(location, AppRoutes.home);
    });

    testWidgets('a fully onboarded user reaches the shell', (tester) async {
      final location = await resolve(tester, _authenticated(), AppRoutes.home);

      expect(location, AppRoutes.home);
    });

    testWidgets(
      'a missing passcode blocks the shell even when biometrics are on',
      (tester) async {
        final location = await resolve(
          tester,
          _authenticated(phoneVerified: true, passcodeSet: false),
          AppRoutes.home,
        );

        expect(location, AppRoutes.passcodeSetup);
      },
    );

    testWidgets('an unverified email is sent to email verification first', (
      tester,
    ) async {
      final location = await resolveWithoutSettling(
        tester,
        _authenticated(emailVerified: false),
        AppRoutes.home,
      );

      expect(location, '${AppRoutes.verifyEmail}?email=amina%40bonde.app');
    });

    testWidgets('email verification outranks an unverified phone', (
      tester,
    ) async {
      final location = await resolveWithoutSettling(
        tester,
        _authenticated(emailVerified: false, phoneVerified: false),
        AppRoutes.home,
      );

      expect(location, startsWith(AppRoutes.verifyEmail));
    });

    testWidgets(
      'an authenticated user on email verification is not bounced to the shell',
      (tester) async {
        // The auth gate redirects every auth route home for a signed-in user.
        // /verify-email is also an auth route, so the two gates used to fight:
        // the step would send them to /verify-email and the auth gate would
        // immediately send them back to /app/home.
        final location = await resolveWithoutSettling(
          tester,
          _authenticated(emailVerified: false),
          '${AppRoutes.verifyEmail}?email=amina%40bonde.app',
        );

        expect(location, startsWith(AppRoutes.verifyEmail));
      },
    );

    testWidgets('email verification is not skipped by an unverified phone', (
      tester,
    ) async {
      final location = await resolveWithoutSettling(
        tester,
        _authenticated(emailVerified: false, phoneVerified: false),
        AppRoutes.home,
      );

      expect(location, startsWith(AppRoutes.verifyEmail));
    });

    testWidgets('the active step is not bounced off its own screen', (
      tester,
    ) async {
      // Each case makes exactly one requirement outstanding, so the screen under
      // test *is* the active step. An earlier step always outranks a later one:
      // reaching /phone-otp with an unverified email is a dead end, so the
      // redirect deliberately pulls the user back to the step they owe.
      final cases = <String, SessionState>{
        AppRoutes.passcodeSetup: _authenticated(passcodeSet: false),
        AppRoutes.verifyEmail: _authenticated(emailVerified: false),
      };

      for (final entry in cases.entries) {
        final location = await resolveWithoutSettling(
          tester,
          entry.value,
          entry.key,
        );
        expect(
          location,
          startsWith(entry.key),
          reason: 'bounced off ${entry.key}',
        );
      }
    });

    testWidgets('an outstanding email step does not bounce the phone flow', (
      tester,
    ) async {
      // The phone screens are excluded from the step gate. Without that, a user
      // verifying their phone from the banner mid-flow would be yanked to
      // /verify-email and lose the OTP they just requested.
      for (final from in [AppRoutes.phoneVerification, AppRoutes.phoneOtp]) {
        final location = await resolve(
          tester,
          _authenticated(emailVerified: false),
          from,
        );

        expect(location, startsWith(from), reason: 'bounced off $from');
      }
    });

    // The gates used to be chained with `&&` against the previous flag, so
    // declining one optional step switched off every gate after it.
    testWidgets('a device without biometrics is still sent for a passcode', (
      tester,
    ) async {
      // Biometrics is not a gate at all any more. There is no skip flag to set:
      // the offer is a one-time prompt from the passcode screen, recorded in
      // prefs, and the session carries no biometric flag to suppress.
      final location = await resolve(
        tester,
        _authenticated(passcodeSet: false),
        AppRoutes.home,
      );

      expect(location, AppRoutes.passcodeSetup);
    });

    testWidgets('a user with a passcode is not sent back to set one up', (
      tester,
    ) async {
      final location = await resolve(tester, _authenticated(), AppRoutes.home);

      expect(location, AppRoutes.home);
    });

    testWidgets('an unverified phone does not suppress the passcode step', (
      tester,
    ) async {
      final location = await resolve(
        tester,
        _authenticated(phoneVerified: false, passcodeSet: false),
        AppRoutes.home,
      );

      expect(location, AppRoutes.passcodeSetup);
    });
  });

  testWidgets(
    'existing-passcode conflict relocks an unlocked setup and blocks protected routes',
    (tester) async {
      final cubit = _ControllableSessionCubit();
      addTearDown(cubit.close);
      await tester.pump();
      cubit.forceState(_authenticated(passcodeSet: false));
      cubit.requireExistingPasscodeUnlock();
      final locked = cubit.state as SessionAuthenticated;
      expect(locked.passcodeSet, isTrue);
      expect(locked.passcodeUnlocked, isFalse);
      expect(locked.isRestoredSession, isTrue);
      for (final destination in [AppRoutes.home, AppRoutes.profile]) {
        expect(
          await resolve(tester, locked, destination),
          AppRoutes.enterPasscode,
        );
      }
    },
  );

  group('unhydrated session', () {
    // Home is reachable while hydration runs, but only its skeleton is shown;
    // protected content stays behind the same session checks.
    testWidgets(
      'holds protected content on the Home skeleton while the profile is unread',
      (tester) async {
        for (final from in [
          AppRoutes.home,
          AppRoutes.profile,
          AppRoutes.wallet,
        ]) {
          // Not settled: the loading spinner animates indefinitely.
          final location = await resolveWithoutSettling(
            tester,
            _authenticatedUnhydrated(),
            from,
          );
          expect(
            location,
            AppRoutes.home,
            reason: 'protected content must wait on Home for $from',
          );
        }
      },
    );

    testWidgets('Home shows no error while hydrating', (tester) async {
      final location = await resolveWithoutSettling(
        tester,
        _authenticatedUnhydrated(),
        AppRoutes.home,
      );

      expect(location, AppRoutes.home);
      expect(find.textContaining("couldn't load your account"), findsNothing);
    });
  });

  group('an unrecoverable session', () {
    // A session whose profile never hydrates is treated as dead: the cubit
    // clears storage and the user is sent back through the guest flow instead
    // of being parked on a recovery screen with tokens nobody will vouch for.
    testWidgets('falls back to login rather than a recovery screen', (
      tester,
    ) async {
      final location = await resolve(
        tester,
        const SessionState.loggedOut(),
        AppRoutes.home,
      );

      expect(location, AppRoutes.login);
    });

    testWidgets('a guest route is left alone', (tester) async {
      final location = await resolve(
        tester,
        const SessionState.loggedOut(),
        AppRoutes.onboarding,
      );

      expect(location, AppRoutes.onboarding);
    });

    testWidgets('loading is not a place to wait once there is no session', (
      tester,
    ) async {
      // `/loading` only exists to await a decision. Leaving the spinner up here
      // would strand the user on a screen that can never resolve.
      //
      // Login, not onboarding: reaching `/loading` means a session was
      // *expected*, so a dead session is a returning user whose restore failed —
      // not a first-time visitor who has never seen the carousel. Replaying the
      // onboarding to someone whose account just failed to come back is the
      // wrong send-off, and it also contradicted the CTA change that already
      // sends carousel users to /login.
      final location = await resolveWithoutSettling(
        tester,
        const SessionState.loggedOut(),
        AppRoutes.loading,
      );

      expect(location, AppRoutes.login);
    });

    testWidgets(
      'an expired session on the loading screen also lands on login',
      (tester) async {
        final location = await resolveWithoutSettling(
          tester,
          const SessionState.sessionExpired(),
          AppRoutes.loading,
        );

        expect(location, AppRoutes.login);
      },
    );

    testWidgets('a first-time visitor still sees the carousel from splash', (
      tester,
    ) async {
      // The splash → onboarding hop must survive the change above. This is the
      // no-session path that never touches `/loading`, so it must not be caught
      // by the login fallback.
      expect(AppRoutes.isGuestRoute(AppRoutes.splash), isTrue);
      expect(AppRoutes.isGuestRoute(AppRoutes.onboarding), isTrue);

      final location = await resolveWithoutSettling(
        tester,
        const SessionState.loggedOut(),
        AppRoutes.splash,
      );

      expect(location, isNot(AppRoutes.login));
    });

    testWidgets('onboarding stays reachable for a logged-out visitor', (
      tester,
    ) async {
      final location = await resolveWithoutSettling(
        tester,
        const SessionState.loggedOut(),
        AppRoutes.onboarding,
      );

      expect(location, AppRoutes.onboarding);
    });

    testWidgets('hydration completing releases the shell', (tester) async {
      // The counterpart to the loading screen: once the profile is readable the
      // user has to actually leave the spinner.
      final location = await resolveWithoutSettling(
        tester,
        _authenticated(),
        AppRoutes.loading,
      );

      expect(location, AppRoutes.home);
    });

    // The unlock gate is first so a restored user meets the passcode before
    // anything else. That only works if the profile can still be in flight at
    // that moment, because stage 1 answers "is there a passcode" before stage 2
    // fetches the user at all.
    testWidgets('a locked restore is sent to the passcode before the profile', (
      tester,
    ) async {
      final location = await resolveWithoutSettling(
        tester,
        SessionState.authenticated(
          session: AuthSessionData(
            accessToken: 'access',
            refreshToken: 'refresh',
            expiry: DateTime.now().add(const Duration(hours: 1)),
          ),
          passcodeSet: true,
        ),
        AppRoutes.home,
      );

      expect(location, AppRoutes.enterPasscode);
    });

    testWidgets(
      'a locked restore awaiting its passcode state holds the splash',
      (tester) async {
        // Stage 1 not yet answered: nothing can be decided, so hold. Sending the
        // user to /enter-passcode here would ask for a passcode we do not know
        // they have.
        final location = await resolveWithoutSettling(
          tester,
          _authenticatedUnhydrated(),
          AppRoutes.splash,
        );

        expect(location, isNot(AppRoutes.enterPasscode));
      },
    );

    testWidgets('a locked restore is not left waiting on the loading screen', (
      tester,
    ) async {
      final location = await resolveWithoutSettling(
        tester,
        _authenticated(passcodeUnlocked: false, isRestoredSession: true),
        AppRoutes.loading,
      );

      expect(location, AppRoutes.enterPasscode);
    });

    // Stage 2 is background work. Yanking the user to a spinner because a
    // profile read was slow — mid-keystroke, on a screen that reads nothing
    // from the session — is the single worst outcome of this refactor.
    testWidgets('a slow profile does not interrupt the passcode prompt', (
      tester,
    ) async {
      final location = await resolveWithoutSettling(
        tester,
        _authenticatedProfilePending(passcodeUnlocked: false),
        AppRoutes.enterPasscode,
      );

      expect(location, AppRoutes.enterPasscode);
    });

    testWidgets('a slow profile does not interrupt passcode setup', (
      tester,
    ) async {
      final location = await resolveWithoutSettling(
        tester,
        _authenticatedProfilePending(passcodeSet: false),
        AppRoutes.passcodeSetup,
      );

      expect(location, AppRoutes.passcodeSetup);
    });

    testWidgets('a slow profile waits inside Home', (tester) async {
      // The dashboard owns its skeleton while the profile is pending.
      final location = await resolveWithoutSettling(
        tester,
        _authenticatedProfilePending(passcodeUnlocked: true),
        AppRoutes.home,
      );

      expect(location, AppRoutes.home);
    });

    testWidgets('an unknown passcode state does not send the user to setup', (
      tester,
    ) async {
      // Resolving `null` as `false` here would put every launching user into
      // passcode setup on every launch.
      final location = await resolveWithoutSettling(
        tester,
        _authenticatedUnhydrated(passcodeSet: null),
        AppRoutes.home,
      );

      expect(location, isNot(AppRoutes.passcodeSetup));
    });

    testWidgets(
      'a locked restore off the loading screen asks for the passcode',
      (tester) async {
        final location = await resolveWithoutSettling(
          tester,
          _authenticated(passcodeUnlocked: false, isRestoredSession: true),
          AppRoutes.loading,
        );

        expect(location, AppRoutes.enterPasscode);
      },
    );
  });

  group('the passcode unlock gate', () {
    testWidgets(
      'an account without a PIN recovers a stale unlock route into setup',
      (tester) async {
        final location = await resolve(
          tester,
          _authenticated(
            passcodeSet: false,
            passcodeUnlocked: false,
            isRestoredSession: true,
          ),
          AppRoutes.enterPasscode,
        );
        expect(location, AppRoutes.passcodeSetup);
      },
    );

    testWidgets('an unresolved passcode never shows the unlock form', (
      tester,
    ) async {
      final location = await resolveWithoutSettling(
        tester,
        _authenticatedUnhydrated(),
        AppRoutes.enterPasscode,
      );
      expect(location, AppRoutes.home);
    });
    // Restoring a live session must not hand the user the dashboard outright:
    // the passcode is what confirms it is really them.
    testWidgets('a restored, locked session is sent to enter-passcode', (
      tester,
    ) async {
      final location = await resolve(
        tester,
        _authenticated(passcodeUnlocked: false, isRestoredSession: true),
        AppRoutes.home,
      );

      expect(location, AppRoutes.enterPasscode);
    });

    testWidgets('unlocking releases the shell', (tester) async {
      final location = await resolve(
        tester,
        _authenticated(passcodeUnlocked: true, isRestoredSession: true),
        AppRoutes.home,
      );

      expect(location, AppRoutes.home);
    });

    testWidgets('a fresh login never asks for the passcode again', (
      tester,
    ) async {
      // Signing in just proved identity, so the unlock gate must not run.
      final location = await resolve(
        tester,
        _authenticated(passcodeUnlocked: false, isRestoredSession: false),
        AppRoutes.home,
      );

      expect(location, AppRoutes.home);
    });

    testWidgets('a restored session with no passcode set skips the unlock', (
      tester,
    ) async {
      final location = await resolve(
        tester,
        _authenticated(
          passcodeSet: false,
          passcodeUnlocked: false,
          isRestoredSession: true,
        ),
        AppRoutes.home,
      );

      // Onboarding is owed a passcode, not an unlock.
      expect(location, AppRoutes.passcodeSetup);
    });
  });
}

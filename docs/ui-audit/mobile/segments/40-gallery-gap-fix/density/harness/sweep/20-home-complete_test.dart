import '../../../../39-consolidated-final-mobile-fix/harness/sweep/capture_fonts.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_bottom_nav_bar.dart';
import 'package:bonde/features/home/presentation/home_cubit.dart';
import 'package:bonde/features/home/presentation/widgets/home_section_header.dart';
import '../../../../../entry_audit_test.dart' as fonts;
import 'dart:async';

import 'package:bonde/core/config/app_config.dart';
import 'package:bonde/core/constants/endpoints.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/models/session_state.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/network/dio_provider.dart';
import 'package:bonde/core/router/app_router.dart';
import '../../../../20-home-complete/harness/app_router_before.dart' as before;
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/storage/offline_cache.dart';
import 'package:bonde/core/storage/token_storage.dart';
import 'package:bonde/features/approvals/presentation/approval_center_screen.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/auth/presentation/set_new_password_screen.dart';
import 'package:bonde/features/cards/presentation/create_card_screen.dart';
import 'package:bonde/features/finance/kyc_entry_screen.dart';
import 'package:bonde/features/home/presentation/widgets/home_quick_actions.dart';
import 'package:bonde/features/transactions/presentation/transactions_screen.dart';
import 'package:bonde/features/wallet/presentation/wallet_flow_screens.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

import '../../../../../../../../test/helpers/asset_mock.dart';
import '../../../../../../../../test/helpers/set_design_size.dart';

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
  static bool fail = false;
  static bool walletFail = false;
  static Completer<void>? gate;

  Future<Response<T>> _respond<T>(String path) async {
    await gate?.future;
    if (fail || (walletFail && path == Endpoints.wallet))
      throw StateError('Controlled offline');
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      data: _payloads[path] as T?,
    );
  }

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

const phase = String.fromEnvironment('PHASE', defaultValue: 'before');
Future<void> shot(WidgetTester t, GlobalKey key, String name) async {
  await t.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 50));
  });
  await t.pump();
  await t.runAsync(() async {
    final im =
        await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary)
            .toImage(pixelRatio: 1);
    final bytes = await im.toByteData(format: ui.ImageByteFormat.png);
    File(
      'docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/20-home-complete/$phase/$name.png',
    ).writeAsBytesSync(bytes!.buffer.asUint8List());
    im.dispose();
  });
  expect(t.takeException(), isNull);
}

void main() { setUpAll(loadFallbackFont);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/20-home-complete/after').createSync(recursive:true);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/20-home-complete/before').createSync(recursive:true);
  setUpAll(() async {
    await dotenv.load();
    configureDependencies();
    final di = GetIt.instance;
    di.allowReassignment = true;
    di.registerLazySingleton<TokenStorage>(_FakeTokenStorage.new);
    di.registerSingleton<OfflineCache>(_FakeOfflineCache());
    di.registerSingleton<ApiClient>(_FakeApiClient());
  });
  final sizes = [
    ('390x844', const Size(390, 844), 47.0, 34.0, 1.0, 0.0),
    ('320x568', const Size(320, 568), 20.0, 0.0, 1.0, 0.0),
    ('360x640-text150', const Size(360, 640), 24.0, 24.0, 1.5, 0.0),
    ('414x896', const Size(414, 896), 44.0, 34.0, 1.0, 0.0),
    ('430x932-text200', const Size(430, 932), 59.0, 34.0, 2.0, 0.0),
    ('568x320-landscape', const Size(568, 320), 0.0, 24.0, 1.0, 0.0),
    ('600x960-foldable', const Size(600, 960), 24.0, 24.0, 1.5, 0.0),
    ('320x568-text200', const Size(320, 568), 20.0, 0.0, 2.0, 0.0),
    ('844x390-notched', const Size(844, 390), 0.0, 21.0, 1.0, 0.0),
    ('844x390-notched-text200', const Size(844, 390), 0.0, 21.0, 2.0, 0.0),
    ('390x844-keyboard', const Size(390, 844), 47.0, 34.0, 1.0, 300.0),
  ];
  for (final size in sizes) {
    for (final scene in ['filled', 'budgeted', 'empty', 'long-copy']) {
      testWidgets('$phase full shell $scene ${size.$1}', (t) async {
        await fonts.setup(t);
        await (FontLoader(
          'Inter',
        )..addFont(rootBundle.load('assets/fonts/Inter-Variable.ttf'))).load();
        await (FontLoader('Roboto')..addFont(
              Future.value(
                ByteData.sublistView(
                  File(
                    '/home/pappy-coder/snap/flutter/common/flutter/engine/src/flutter/txt/third_party/fonts/Roboto-Regular.ttf',
                  ).readAsBytesSync(),
                ),
              ),
            ))
            .load();
        t.view.physicalSize = size.$2;
        t.view.padding = FakeViewPadding(
          top: size.$3,
          bottom: size.$4,
          left: size.$1.contains('notched') ? 44 : 0,
          right: size.$1.contains('notched') ? 44 : 0,
        );
        t.view.viewInsets = FakeViewPadding(bottom: size.$6);
        _FakeApiClient.fail = false;
        _FakeApiClient.walletFail = false;
        _FakeApiClient.gate = null;
        final long = scene == 'long-copy';
        _FakeApiClient._payloads.addAll({
          Endpoints.profile: {
            'fullName': long
                ? 'Alexandria Chukwuebuka Montgomery'
                : 'Ada Lovelace',
            'email': 'fixture@example.com',
            'emailVerified': true,
            'phoneVerified': true,
            'identityVerified': scene != 'empty',
          },
          Endpoints.wallet: {
            'balance': scene == 'empty' ? '0.00' : '125000.50',
            'currency': 'NGN',
            'isActive': true,
          },
          Endpoints.walletBudget: {
            'currency': 'NGN',
            'cardSpent': long ? '1234567890123.99' : '1200.00',
            'cardLimit': '50000.00',
          },
          Endpoints.transactionsRecent: scene == 'empty'
              ? <dynamic>[]
              : [
                  {
                    'id': 'fixture-transaction',
                    'type': 'DEPOSIT',
                    'status': 'SUCCESS',
                    'approvalStatus': 'APPROVED',
                    'amount': long ? '1234567890123.99' : '5000.00',
                    'currency': 'NGN',
                    'createdAt': '2026-12-26T10:12:00Z',
                    'description': long
                        ? 'Incoming transfer with an exceptionally long counterparty description for accessibility checking'
                        : 'Wallet funding',
                  },
                ],
        });
        if (scene == 'budgeted') {
          final now = DateTime.now().toUtc();
          _FakeApiClient._payloads[Endpoints.walletBudget] = {
            'currency': 'NGN',
            'cardSpent': '1200.00',
            'cardLimit': '50000.00',
            'monthlyBudget': '50000.00',
            'spent': '12000.00',
            'periodStart': DateTime.utc(now.year, now.month).toIso8601String(),
            'resetAt': DateTime.utc(now.year, now.month + 1).toIso8601String(),
          };
        }
        final session = _ControllableSessionCubit();
        await t.pump();
        session.forceState(_authenticated());
        final router = phase == 'before'
            ? before.createRouter(session)
            : createRouter(session);
        router.go(AppRoutes.home);
        final key = GlobalKey();
        await t.pumpWidget(
          BlocProvider<SessionCubit>.value(
            value: session,
            child: RepaintBoundary(
              key: key,
              child: MaterialApp.router(
                debugShowCheckedModeBanner: false,
                theme: BondeTheme.dark(),
                routerConfig: router,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: TextScaler.linear(size.$5)),
                  child: child!,
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        await shot(t, key, '$scene-top-${size.$1}');
        if (scene == 'budgeted' && size.$1 == '320x568-text200') {
          final amount = find.descendant(of: find.byKey(const ValueKey('home-balance-amount')), matching: find.byType(SingleChildScrollView));
          await t.drag(amount, const Offset(-600, 0)); await t.pumpAndSettle();
          final position = t.state<ScrollableState>(find.descendant(of: amount, matching: find.byType(Scrollable))).position;
          expect(position.pixels, closeTo(position.maxScrollExtent, 1));
          expect(find.text('₦125,000.50'), findsOneWidget);
          await shot(t, key, '$scene-amount-end-${size.$1}');
          position.jumpTo(0); await t.pumpAndSettle();
        }

        final recent = find.text('Recent transaction');
        await t.ensureVisible(recent);
        await t.pumpAndSettle();
        await shot(t, key, '$scene-recent-${size.$1}');
        if (scene != 'empty') {
          final money = find
              .textContaining(long ? '1,234,567,890,123.99' : '5,000.00')
              .last;
          await t.ensureVisible(money);
          await t.pumpAndSettle();
        }
        await shot(t, key, '$scene-activity-${size.$1}');
        if (phase == 'after' && size.$6 > 0) {
          expect(find.byKey(const Key('bonde-nav-action')), findsNothing);
        } else {
          expect(
            find.byKey(const Key('bonde-nav-action')).hitTestable(),
            findsOneWidget,
          );
        }
        if (phase == 'after') {
          for (final label in ['Home', 'Wallet', 'Card', 'Transaction']) {
            final target = find.descendant(
              of: find.byType(BondeBottomNavBar),
              matching: find.text(label),
            );
            if (size.$6 == 0) {
              await t.ensureVisible(target);
              await t.pumpAndSettle();
              expect(target.hitTestable(), findsOneWidget);
              final para = t.renderObject<RenderParagraph>(target);
              expect(para.didExceedMaxLines, isFalse);
            }
          }
        }
        if (size.$6 > 0) {
          final field = find.byType(TextField).first;
          if (phase == 'after')
            await t.enterText(field, 'Explain my monthly budget');
          await t.ensureVisible(field);
          await t.pump(const Duration(milliseconds: 300));
          await shot(t, key, '$scene-composer-${size.$1}');
          if (phase == 'after')
            expect(
              t.getRect(field).bottom,
              lessThanOrEqualTo(size.$2.height - size.$6),
            );
        }
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
        await t.pump();
        router.dispose();
        await session.close();
      });
    }
  }
  for (final size in [sizes.first, sizes[7]]) {
    for (final scene in ['loading', 'stale', 'failure', 'partial', 'hidden']) {
      testWidgets('$phase full shell state $scene ${size.$1}', (t) async {
        await fonts.setup(t);
        await (FontLoader(
          'Inter',
        )..addFont(rootBundle.load('assets/fonts/Inter-Variable.ttf'))).load();
        await (FontLoader('Roboto')..addFont(
              Future.value(
                ByteData.sublistView(
                  File(
                    '/home/pappy-coder/snap/flutter/common/flutter/engine/src/flutter/txt/third_party/fonts/Roboto-Regular.ttf',
                  ).readAsBytesSync(),
                ),
              ),
            ))
            .load();
        t.view.physicalSize = size.$2;
        t.view.padding = FakeViewPadding(top: size.$3, bottom: size.$4);
        t.view.viewInsets = const FakeViewPadding();
        _FakeApiClient.fail = scene == 'failure';
        _FakeApiClient.walletFail = scene == 'partial';
        _FakeApiClient.gate = scene == 'loading' ? Completer<void>() : null;
        _FakeApiClient._payloads.addAll({
          Endpoints.wallet: {
            'balance': '125000.50',
            'currency': 'NGN',
            'isActive': true,
          },
          Endpoints.profile: {
            'fullName': 'Ada Lovelace',
            'email': 'fixture@example.com',
            'emailVerified': true,
            'phoneVerified': true,
            'identityVerified': true,
          },
          Endpoints.walletBudget: {
            'currency': 'NGN',
            'cardSpent': '1200.00',
            'cardLimit': '50000.00',
          },
          Endpoints.transactionsRecent: <dynamic>[],
        });
        final session = _ControllableSessionCubit();
        await t.pump();
        session.forceState(_authenticated());
        final router = phase == 'before'
            ? before.createRouter(session)
            : createRouter(session);
        router.go(AppRoutes.home);
        final key = GlobalKey();
        await t.pumpWidget(
          BlocProvider<SessionCubit>.value(
            value: session,
            child: RepaintBoundary(
              key: key,
              child: MaterialApp.router(
                theme: BondeTheme.dark(),
                debugShowCheckedModeBanner: false,
                routerConfig: router,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: TextScaler.linear(size.$5)),
                  child: child!,
                ),
              ),
            ),
          ),
        );
        if (scene == 'loading') {
          await t.pump(const Duration(milliseconds: 400));
        } else {
          await t.pumpAndSettle();
        }
        if (scene == 'stale') {
          _FakeApiClient.fail = true;
          await getIt<HomeCubit>().refresh();
          await t.pumpAndSettle();
          expect(getIt<HomeCubit>().state, isA<HomeLoaded>());
        }
        if (scene == 'failure')
          expect(getIt<HomeCubit>().state, isA<HomeFailure>());
        if (scene == 'partial')
          expect((getIt<HomeCubit>().state as HomeLoaded).balance, isNull);
        if (scene == 'hidden') {
          await t.tap(find.byTooltip('Hide balance'));
          await t.pumpAndSettle();
        }
        await shot(t, key, 'state-$scene-${size.$1}');
        final pending = _FakeApiClient.gate;
        await t.pumpWidget(const SizedBox());
        pending?.complete();
        await t.pump();
        router.dispose();
        await session.close();
        _FakeApiClient.gate = null;
        _FakeApiClient.fail = false;
        _FakeApiClient.walletFail = false;
      });
    }
  }
}

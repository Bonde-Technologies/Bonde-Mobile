import 'dart:async';
import 'package:bonde/core/config/app_config.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/models/session_state.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/notifications/push_service.dart';
import 'package:bonde/core/router/app_router.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/router/session_destination.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/services/profile_preferences.dart';
import 'package:bonde/core/storage/offline_cache.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_bottom_nav_bar.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/transactions/presentation/transaction_detail_screen.dart';
import 'package:bonde/features/transactions/presentation/transactions_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../docs/ui-audit/mobile/segments/28-mobile-integration-signoff/harness/integration_fixture.dart';
import '../../helpers/asset_mock.dart';
import '../../helpers/passcode_entry_fakes.dart';

void main() {
  late FixtureApi api;
  late EntrySession entry;
  late GoRouter router;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await ProfilePreferences.instance.bind(null);
    await ProfilePreferences.instance.bind('fixture-owner');
    dotenv.loadFromString(envString: 'AUDIT_FIXTURE=true');
    configureDependencies(flavorOverride: 'dev');
    getIt.allowReassignment = true;
    getIt.registerSingleton<OfflineCache>(FixtureCache());
    getIt.registerSingleton<AppConfig>(fixtureConfig);
    api = FixtureApi();
    getIt.registerSingleton<ApiClient>(api);
    getIt.registerSingleton<BiometricService>(FixtureBio());
    getIt.registerSingleton<PushService>(FixturePush());
    entry = EntrySession(unlocked: true, id: 'fixture-owner');
    router = createRouter(entry.cubit);
  });
  tearDown(() async {
    router.dispose();
    await entry.close();
    await getIt.reset();
    await ProfilePreferences.instance.bind(null);
  });
  Future<void> mount(WidgetTester t, String path) async {
    mockImageAssets(t);
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    router.go(path);
    await t.pumpWidget(
      BlocProvider<SessionCubit>.value(
        value: entry.cubit,
        child: MaterialApp.router(
          theme: BondeTheme.dark(),
          routerConfig: router,
        ),
      ),
    );
    if (entry.state is SessionUnknown) {
      await t.pump(const Duration(milliseconds: 200));
    } else {
      await t.pumpAndSettle();
    }
  }

  Future<void> unlock(WidgetTester t) async {
    entry.cubit.unlockPasscode();
    router.go(AppRoutes.home);
    await t.pumpAndSettle();
  }

  testWidgets(
    'all shell tabs select their actual destination and Back returns from a pushed detail',
    (t) async {
      await mount(t, AppRoutes.home);
      for (final item in [
        ('Wallet', AppRoutes.wallet),
        ('Card', AppRoutes.cards),
        ('Transaction', AppRoutes.transactions),
        ('Home', AppRoutes.home),
      ]) {
        await t.tap(find.text(item.$1).last);
        await t.pumpAndSettle();
        expect(router.state.uri.path, item.$2);
      }
      unawaited(router.push<void>('/app/transactions/example-transaction'));
      await t.pumpAndSettle();
      expect(find.byType(TransactionDetailScreen), findsOneWidget);
      router.pop();
      await t.pumpAndSettle();
      expect(router.state.uri.path, AppRoutes.home);
      expect(find.byType(BondeBottomNavBar), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'locked detail intent survives real router and explicit unlock Home handoff',
    (t) async {
      entry.state = EntrySession.ready(id: 'fixture-owner');
      await mount(t, '/app/transactions/example-transaction');
      expect(router.state.uri.path, AppRoutes.enterPasscode);
      await unlock(t);
      expect(router.state.uri.path, '/app/transactions/example-transaction');
      expect(find.byType(TransactionDetailScreen), findsOneWidget);
    },
  );
  testWidgets(
    'unknown cold restore retains read destination through hydration and unlock',
    (t) async {
      entry.state = const SessionState.unknown();
      await mount(t, '/app/transactions/example-transaction/receipt');
      expect(router.state.uri.path, AppRoutes.loading);
      entry.state = EntrySession.ready(id: 'fixture-owner');
      entry.events.add(entry.state);
      await t.pumpAndSettle();
      expect(router.state.uri.path, AppRoutes.enterPasscode);
      await unlock(t);
      expect(
        router.state.uri.path,
        '/app/transactions/example-transaction/receipt',
      );
    },
  );
  testWidgets('expiry discards queued destination before another login', (
    t,
  ) async {
    entry.state = EntrySession.ready(id: 'fixture-owner');
    await mount(t, '/app/transactions/example-transaction');
    entry.state = const SessionState.sessionExpired();
    entry.events.add(entry.state);
    await t.pumpAndSettle();
    expect(router.state.uri.path, AppRoutes.login);
    entry.revision++;
    entry.state =
        (EntrySession.ready(id: 'replacement', unlocked: true)
                as SessionAuthenticated)
            .copyWith(isRestoredSession: false);
    entry.events.add(entry.state);
    await t.pumpAndSettle();
    expect(router.state.uri.path, AppRoutes.home);
  });
  testWidgets(
    'retained Wallet branch reloads for a replacement authenticated owner',
    (t) async {
      await mount(t, AppRoutes.wallet);
      expect(api.walletReads.last, 'fixture-owner');
      api.account = 'replacement';
      entry.revision++;
      entry.state = EntrySession.ready(id: 'replacement', unlocked: true);
      entry.events.add(entry.state);
      await t.pumpAndSettle();
      expect(api.walletReads.last, 'replacement');
      expect(find.textContaining('Your session changed'), findsNothing);
    },
  );
  testWidgets(
    'unavailable route omits raw query data and has a usable Home return',
    (t) async {
      await mount(t, '/app/unknown?private=example-secret');
      expect(find.textContaining('example-secret'), findsNothing);
      await t.tap(find.text('Try again'));
      await t.pumpAndSettle();
      expect(router.state.uri.path, AppRoutes.home);
    },
  );
  testWidgets(
    'central action sheet cannot continue after account replacement',
    (t) async {
      await mount(t, AppRoutes.home);
      final context = t.element(find.byType(BondeBottomNavBar));
      unawaited(showFeatureHub(context));
      await t.pumpAndSettle();
      entry.revision++;
      api.account = 'replacement';
      entry.state = EntrySession.ready(id: 'replacement', unlocked: true);
      entry.events.add(entry.state);
      await t.pumpAndSettle();
      await t.tap(find.text('Profile').last);
      await t.pumpAndSettle();
      expect(router.state.uri.path, isNot(AppRoutes.profile));
    },
  );
  testWidgets('shell removes keyboard inset once before laying out the tab', (
    t,
  ) async {
    t.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(t.view.resetViewInsets);
    await mount(t, AppRoutes.transactions);
    final scaffold = find
        .descendant(
          of: find.byType(TransactionsScreen),
          matching: find.byType(Scaffold),
        )
        .first;
    expect(t.getSize(scaffold).height, 544);
    expect(MediaQuery.viewInsetsOf(t.element(scaffold)).bottom, 0);
    expect(find.byType(BondeBottomNavBar), findsNothing);
  });
  test('queued read cannot cross an account or session revision', () {
    final d = SessionDestination();
    final a = EntrySession.ready(id: 'a') as SessionAuthenticated;
    d.remember(Uri.parse('/app/transactions/example'), a, 1);
    final b =
        EntrySession.ready(id: 'b', unlocked: true) as SessionAuthenticated;
    d.observe(b, 2);
    expect(d.take(b, 2, location: AppRoutes.home), isNull);
    d.remember(Uri.parse('/app/cards/example'), a, 3);
    final ready = a.copyWith(passcodeUnlocked: true);
    d.observe(ready, 4);
    expect(d.take(ready, 4, location: AppRoutes.home), isNull);
  });
  test(
    'cold destination is discarded when restoration becomes a fresh login',
    () {
      final d = SessionDestination();
      d.remember(
        Uri.parse('/app/transactions/example'),
        const SessionState.unknown(),
        1,
      );
      final fresh =
          (EntrySession.ready(id: 'new', unlocked: true)
                  as SessionAuthenticated)
              .copyWith(isRestoredSession: false);
      d.observe(fresh, 2);
      expect(d.take(fresh, 2, location: AppRoutes.home), isNull);
    },
  );
  group('read destination policy', () {
    for (final path in [
      '/app/transactions/example-transaction/receipt',
      '/app/cards/example-card',
      '/app/chat/example-chat',
      '/app/services/example-order',
      '/app/profile/support/example-ticket',
    ]) {
      test(path, () => expect(readDestination(Uri.parse(path)), path));
    }
    for (final path in [
      '/app/profile/purchase/pack-50?consent=true',
      '/app/withdraw',
      'https://example.test/app/home',
      '//example.test/app/home',
      '/reset-password/example-secret',
      '/app/chat/../withdraw',
    ]) {
      test(
        'does not replay $path',
        () => expect(readDestination(Uri.parse(path)), isNull),
      );
    }
  });
}

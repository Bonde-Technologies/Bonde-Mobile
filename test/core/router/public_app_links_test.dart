import 'package:bonde/core/config/app_config.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/models/session_state.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/notifications/push_service.dart';
import 'package:bonde/core/router/app_router.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/router/public_app_links.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/services/profile_preferences.dart';
import 'package:bonde/core/storage/offline_cache.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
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
  group('canonical public URL policy', () {
    for (final path in PublicAppLinks.paths) {
      test('$path strips query and fragment', () {
        expect(
          PublicAppLinks.destination(
            Uri.parse(
              'https://www.usebonde.com$path?returnUrl=https://example.test&action=delete#secret',
            ),
          ),
          path,
        );
      });
    }
    for (final url in [
      'http://www.usebonde.com/app/home',
      'https://usebonde.com/app/home',
      'https://staging.usebonde.com/app/home',
      'https://www.usebonde.com.example.test/app/home',
      'https://example.test/app/home',
      'https://www.usebonde.com:444/app/home',
      'https://user:password@www.usebonde.com/app/home',
      '//www.usebonde.com/app/home',
      'bonde://www.usebonde.com/app/home',
      'https://www.usebonde.com/app/home/',
      'https://www.usebonde.com/app/fund-wallet',
      'https://www.usebonde.com/app/withdraw',
      'https://www.usebonde.com/app/create-card',
      'https://www.usebonde.com/app/cards/example/edit-rules',
      'https://www.usebonde.com/app/transactions/example/receipt',
      'https://www.usebonde.com/app/kyc',
      'https://www.usebonde.com/verify-email?token=example',
      'https://www.usebonde.com/reset-password/example',
      'https://www.usebonde.com/terms',
      'https://www.usebonde.com/api/auth/logout',
      'https://www.usebonde.com/app/wallet%2fwithdraw',
      'https://www.usebonde.com/app/%252e%252e/withdraw',
    ]) {
      test(
        'rejects $url',
        () => expect(PublicAppLinks.destination(Uri.parse(url)), isNull),
      );
    }
    test('canonical default HTTPS port is allowed', () {
      expect(
        PublicAppLinks.destination(
          Uri.parse('https://www.usebonde.com:443/app/home'),
        ),
        AppRoutes.home,
      );
    });
  });

  group('real router public-link ingress', () {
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
      getIt.registerSingleton<ApiClient>(FixtureApi());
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
    Future<void> mount(WidgetTester t, String? url) async {
      mockImageAssets(t);
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      if (url != null) router.go(url);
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

    for (final path in PublicAppLinks.paths) {
      testWidgets('warm HTTPS $path navigates as a relative read', (t) async {
        await mount(t, AppRoutes.home);
        router.go(
          'https://www.usebonde.com$path?secret=synthetic&action=delete#example',
        );
        await t.pumpAndSettle();
        expect(router.state.uri.toString(), path);
        expect(t.takeException(), isNull);
      });
    }
    testWidgets('platform cold route survives restoration and unlock', (
      t,
    ) async {
      entry.state = const SessionState.unknown();
      t.platformDispatcher.defaultRouteNameTestValue =
          'https://www.usebonde.com/app/wallet?secret=example';
      addTearDown(t.platformDispatcher.clearDefaultRouteNameTestValue);
      router.dispose();
      router = createRouter(entry.cubit);
      await mount(t, null);
      expect(router.state.uri.path, AppRoutes.loading);
      entry.state = EntrySession.ready(id: 'fixture-owner');
      entry.events.add(entry.state);
      await t.pumpAndSettle();
      expect(router.state.uri.path, AppRoutes.enterPasscode);
      entry.cubit.unlockPasscode();
      router.go(AppRoutes.home);
      await t.pumpAndSettle();
      expect(router.state.uri.toString(), AppRoutes.wallet);
    });
    for (final url in [
      'https://example.test/app/fund-wallet',
      'https://www.usebonde.com/app/withdraw?private=example',
      'http://www.usebonde.com/app/home',
      'https://www.usebonde.com/app/unknown?private=example',
    ]) {
      testWidgets('blocked ingress cannot reach an action: $url', (t) async {
        await mount(t, AppRoutes.home);
        router.go(url);
        await t.pumpAndSettle();
        expect(router.state.uri.path, AppRoutes.unavailableLink);
        expect(find.textContaining('private=example'), findsNothing);
        expect(t.takeException(), isNull);
      });
    }
    testWidgets('rejected new intent clears a previous locked read target', (
      t,
    ) async {
      entry.state = EntrySession.ready(id: 'fixture-owner');
      await mount(t, 'https://www.usebonde.com/app/wallet');
      router.go('https://example.test/app/home');
      await t.pumpAndSettle();
      entry.cubit.unlockPasscode();
      router.go(AppRoutes.home);
      await t.pumpAndSettle();
      expect(router.state.uri.path, AppRoutes.home);
    });
    testWidgets('signed-out public URL cannot replay after fresh sign-in', (
      t,
    ) async {
      entry.state = const SessionState.loggedOut();
      await mount(t, 'https://www.usebonde.com/app/wallet');
      expect(router.state.uri.path, AppRoutes.login);
      entry.revision++;
      entry.state = EntrySession.ready(id: 'replacement', unlocked: true);
      entry.events.add(entry.state);
      router.go(AppRoutes.home);
      await t.pumpAndSettle();
      expect(router.state.uri.path, AppRoutes.home);
    });
    testWidgets('account replacement discards queued public read', (t) async {
      entry.state = EntrySession.ready(id: 'fixture-owner');
      await mount(t, 'https://www.usebonde.com/app/wallet');
      entry.revision++;
      entry.state = EntrySession.ready(id: 'replacement', unlocked: true);
      entry.events.add(entry.state);
      router.go(AppRoutes.home);
      await t.pumpAndSettle();
      expect(router.state.uri.path, AppRoutes.home);
    });
  });
}

import 'dart:async';
import 'dart:ui' show SemanticsFlag;
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/notifications/push_service.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import '../../../../../../test/helpers/home_header_fakes.dart';
import '../../../../../../test/helpers/passcode_entry_fakes.dart';
import '../../../../../../test/helpers/asset_mock.dart';
import 'home_screen_before.dart' as old;
import 'home_quick_actions_before.dart' as actions;

void main() {
  testWidgets(
    'archived Activity callback replaces an unrelated covering route',
    (t) async {
      final f = HomeHeaderFixture();
      final session = EntrySession(unlocked: true, id: 'owner');
      addTearDown(session.close);
      addTearDown(f.cubit.close);
      getIt.registerSingleton<PushService>(f.push);
      addTearDown(() => getIt.reset());
      mockImageAssets(t);
      final router = GoRouter(
        initialLocation: AppRoutes.home,
        routes: [
          GoRoute(
            path: AppRoutes.home,
            builder: (_, _) =>
                old.HomeScreen(cubit: f.cubit, accountId: 'owner'),
          ),
          GoRoute(
            path: '/cover',
            builder: (_, _) => const Scaffold(body: Text('COVER')),
          ),
          GoRoute(
            path: AppRoutes.transactions,
            builder: (_, _) => const Scaffold(body: Text('TRANSACTIONS')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await t.pumpWidget(
        BlocProvider<SessionCubit>.value(
          value: session.cubit,
          child: MaterialApp.router(
            theme: BondeTheme.dark(),
            routerConfig: router,
          ),
        ),
      );
      await t.pumpAndSettle();
      final callback = t
          .widget<actions.HomeQuickActions>(
            find.byType(actions.HomeQuickActions),
          )
          .actions
          .last
          .onTap;
      unawaited(router.push('/cover'));
      await t.pumpAndSettle();
      callback();
      await t.pumpAndSettle();
      expect(find.text('TRANSACTIONS'), findsOneWidget);
      expect(find.text('COVER'), findsNothing);
    },
  );
  testWidgets('archived labelled quick action lacks a button role', (t) async {
    final semantics = t.ensureSemantics();
    mockImageAssets(t);
    await t.pumpWidget(
      MaterialApp(
        theme: BondeTheme.dark(),
        home: Scaffold(
          body: actions.HomeQuickActions(
            actions: [
              actions.HomeQuickAction(
                label: 'Fund Wallet',
                iconAsset: 'assets/icons/home/fund_wallet.png',
                onTap: () {},
              ),
            ],
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(
      t.getSemantics(find.text('Fund Wallet')).hasFlag(SemanticsFlag.isButton),
      isFalse,
    );
    semantics.dispose();
  });
  testWidgets(
    'archived nearest-route guard misses a root overlay above the Home shell',
    (t) async {
      final f = HomeHeaderFixture();
      final session = EntrySession(unlocked: true, id: 'owner');
      addTearDown(session.close);
      addTearDown(f.cubit.close);
      getIt.registerSingleton<PushService>(f.push);
      addTearDown(() => getIt.reset());
      mockImageAssets(t);
      final router = GoRouter(
        initialLocation: AppRoutes.home,
        routes: [
          StatefulShellRoute.indexedStack(
            builder: (_, _, shell) => Scaffold(body: shell),
            branches: [
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: AppRoutes.home,
                    builder: (_, _) =>
                        old.HomeScreen(cubit: f.cubit, accountId: 'owner'),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: AppRoutes.transactions,
                    builder: (_, _) =>
                        const Scaffold(body: Text('TRANSACTIONS')),
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: '/cover',
            builder: (_, _) => const Scaffold(body: Text('COVER')),
          ),
          GoRoute(
            path: AppRoutes.fundWallet,
            builder: (_, _) => const Scaffold(body: Text('FUND')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await t.pumpWidget(
        BlocProvider<SessionCubit>.value(
          value: session.cubit,
          child: MaterialApp.router(
            theme: BondeTheme.dark(),
            routerConfig: router,
          ),
        ),
      );
      await t.pumpAndSettle();
      final callback = t
          .widget<actions.HomeQuickActions>(
            find.byType(actions.HomeQuickActions),
          )
          .actions
          .first
          .onTap;
      unawaited(router.push('/cover'));
      await t.pumpAndSettle();
      callback();
      await t.pumpAndSettle();
      expect(find.text('FUND'), findsOneWidget);
    },
  );
}

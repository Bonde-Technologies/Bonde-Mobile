import 'dart:async';
import 'dart:ui' show SemanticsAction, SemanticsActionEvent, Tristate;

import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/notifications/push_service.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/home/presentation/home_screen.dart';
import 'package:bonde/features/home/presentation/widgets/home_quick_actions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/asset_mock.dart';
import '../../helpers/home_header_fakes.dart';
import '../../helpers/passcode_entry_fakes.dart';

const shortcuts = [
  ('Fund Wallet', AppRoutes.fundWallet, 'fund_wallet'),
  ('Create Card', AppRoutes.createCard, 'create_card'),
  ('Approvals', AppRoutes.approvals, 'approvals'),
  ('Activity', AppRoutes.transactions, 'activity'),
];

class _Routes extends NavigatorObserver {
  int pushes = 0;
  bool popCompleted = true;
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is TransitionRoute<dynamic>) {
      popCompleted = false;
      route.completed.then((_) => popCompleted = true);
    }
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pushes++;
  }
}

void main() {
  Future<(HomeHeaderFixture, EntrySession, GoRouter, _Routes)> pump(
    WidgetTester t,
  ) async {
    final f = HomeHeaderFixture();
    final session = EntrySession(unlocked: true, id: 'owner');
    final observer = _Routes();
    getIt.registerSingleton<PushService>(f.push);
    addTearDown(() => getIt.reset());
    addTearDown(session.close);
    addTearDown(f.cubit.close);
    mockImageAssets(t);
    final router = GoRouter(
      initialLocation: AppRoutes.home,
      observers: [observer],
      routes: [
        GoRoute(
          path: AppRoutes.home,
          builder: (_, _) => HomeScreen(cubit: f.cubit, accountId: 'owner'),
        ),
        GoRoute(
          path: '/cover',
          builder: (_, _) => const Scaffold(body: Text('COVER')),
        ),
        for (final s in shortcuts)
          GoRoute(
            path: s.$2,
            builder: (_, _) => Scaffold(body: Text('DESTINATION ${s.$1}')),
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
    return (f, session, router, observer);
  }

  for (var index = 0; index < shortcuts.length; index++) {
    final s = shortcuts[index];
    testWidgets(
      '${s.$1} opens one destination after repeated label and icon activations',
      (t) async {
        final (f, _, router, observer) = await pump(t);
        final action = t
            .widget<HomeQuickActions>(find.byType(HomeQuickActions))
            .actions[index]
            .onTap!;
        final before = observer.pushes;
        await t.ensureVisible(find.text(s.$1));
        await t.tap(find.text(s.$1));
        action();
        action();
        await t.pumpAndSettle();
        expect(router.state.uri.path, s.$2);
        expect(find.text('DESTINATION ${s.$1}'), findsOneWidget);
        expect(observer.pushes - before, 1);
        if (s.$1 == 'Activity') {
          expect(router.canPop(), isFalse);
        } else {
          verify(f.repository.wallet).called(1);
          router.pop();
          await t.pump();
          if (!observer.popCompleted) verifyNever(f.repository.wallet);
          await t.pumpAndSettle();
          verify(f.repository.wallet).called(1);
          expect(router.state.uri.path, AppRoutes.home);
        }
      },
    );
    for (final interruption in [
      'cover',
      'background',
      'dispose',
      'account',
      'same-account-login',
    ]) {
      testWidgets(
        '${s.$1} stale callback cannot navigate after $interruption',
        (t) async {
          final (_, session, router, _) = await pump(t);
          final action = t
              .widget<HomeQuickActions>(find.byType(HomeQuickActions))
              .actions[index]
              .onTap!;
          if (interruption == 'cover') {
            unawaited(router.push('/cover'));
            await t.pumpAndSettle();
          }
          if (interruption == 'background') {
            t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
            await t.pump();
          }
          if (interruption == 'dispose') await t.pumpWidget(const SizedBox());
          if (interruption == 'account' ||
              interruption == 'same-account-login') {
            session.replace(id: interruption == 'account' ? 'other' : 'owner');
            await t.pump();
          }
          action();
          await t.pump();
          await t.pump(const Duration(milliseconds: 500));
          expect(
            router.state.uri.path,
            interruption == 'cover' ? '/cover' : AppRoutes.home,
          );
          expect(find.text('DESTINATION ${s.$1}'), findsNothing);
          expect(t.takeException(), isNull);
          if (interruption == 'background') {
            t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
            t.binding.handleAppLifecycleStateChanged(
              AppLifecycleState.inactive,
            );
            t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
            await t.pumpAndSettle();
            expect(router.state.uri.path, AppRoutes.home);
          }
        },
      );
    }
  }
  testWidgets(
    'known return retires after session replacement rather than refreshing a new owner',
    (t) async {
      final (f, session, router, _) = await pump(t);
      await t.tap(find.text('Fund Wallet'));
      await t.pumpAndSettle();
      verify(f.repository.wallet).called(1);
      session.replace(id: 'other');
      await t.pump();
      router.pop();
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      verifyNever(f.repository.wallet);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'each icon and label form one named enabled button for assistive activation',
    (t) async {
      final semantics = t.ensureSemantics();
      mockImageAssets(t);
      var calls = 0;
      await t.pumpWidget(
        MaterialApp(
          theme: BondeTheme.dark(),
          home: Scaffold(
            body: HomeQuickActions(
              actions: [
                for (final s in shortcuts)
                  HomeQuickAction(
                    label: s.$1,
                    iconAsset: 'assets/icons/home/${s.$3}.png',
                    onTap: () => calls++,
                  ),
              ],
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      for (final s in shortcuts) {
        final node = t.getSemantics(
          find.byKey(ValueKey('home-quick-action-${s.$1}')),
        );
        expect(node.flagsCollection.isButton, isTrue);
        expect(node.flagsCollection.isEnabled, Tristate.isTrue);
        expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
        expect(find.bySemanticsLabel(s.$1), findsOneWidget);
        t.binding.platformDispatcher.onSemanticsActionEvent!(
          SemanticsActionEvent(
            type: SemanticsAction.tap,
            nodeId: node.id,
            viewId: t.view.viewId,
          ),
        );
        await t.pump();
      }
      expect(calls, 4);
      semantics.dispose();
    },
  );
  testWidgets(
    'keyboard traversal follows shortcut order and Enter or Space activates once',
    (t) async {
      mockImageAssets(t);
      final calls = <String>[];
      await t.pumpWidget(
        MaterialApp(
          theme: BondeTheme.dark(),
          home: Scaffold(
            body: HomeQuickActions(
              actions: [
                for (final s in shortcuts)
                  HomeQuickAction(
                    label: s.$1,
                    iconAsset: 'assets/icons/home/${s.$3}.png',
                    onTap: () => calls.add(s.$1),
                  ),
              ],
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      for (var i = 0; i < shortcuts.length; i++) {
        await t.sendKeyEvent(LogicalKeyboardKey.tab);
        await t.pump();
        await t.sendKeyEvent(
          i.isEven ? LogicalKeyboardKey.enter : LogicalKeyboardKey.space,
        );
        await t.pumpAndSettle();
      }
      expect(calls, shortcuts.map((s) => s.$1).toList());
    },
  );
  testWidgets('disabled shortcut exposes no activation or keyboard action', (
    t,
  ) async {
    final semantics = t.ensureSemantics();
    mockImageAssets(t);
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: HomeQuickActions(
            actions: [
              HomeQuickAction(
                label: 'Fund Wallet',
                iconAsset: 'assets/icons/home/fund_wallet.png',
                onTap: null,
              ),
            ],
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    final node = t.getSemantics(
      find.byKey(const ValueKey('home-quick-action-Fund Wallet')),
    );
    expect(node.flagsCollection.isEnabled, Tristate.isFalse);
    expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isFalse);
    semantics.dispose();
  });
}

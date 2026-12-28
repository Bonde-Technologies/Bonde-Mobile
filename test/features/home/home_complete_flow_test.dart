import 'dart:async';

import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/notifications/push_service.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/chats/presentation/chat_screen.dart';
import 'package:bonde/features/home/data/home_models.dart';
import 'package:bonde/features/home/presentation/home_screen.dart';
import 'package:bonde/features/home/presentation/widgets/home_insight_talk.dart';
import 'package:bonde/features/home/presentation/widgets/home_section_header.dart';
import 'package:bonde/features/home/presentation/widgets/home_transaction_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/asset_mock.dart';
import '../../helpers/home_header_fakes.dart';
import '../../helpers/passcode_entry_fakes.dart';

class _RouteCounter extends NavigatorObserver {
  int pushes = 0;
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pushes++;
  }
}

void main() {
  Future<
    (HomeHeaderFixture, EntrySession, GoRouter, _RouteCounter, List<Object?>)
  >
  pump(WidgetTester t) async {
    final f = HomeHeaderFixture();
    final session = EntrySession(unlocked: true, id: 'owner');
    final observer = _RouteCounter();
    final entries = <Object?>[];
    when(f.repository.recentTransactions).thenAnswer(
      (_) async => [
        HomeTransaction(
          id: 'fixture',
          type: HomeTransactionType.transfer,
          status: HomeTransactionStatus.success,
          approvalStatus: HomeApprovalStatus.approved,
          amount: '5000.00',
          currency: 'NGN',
          createdAt: DateTime.utc(2026, 12, 26),
          isIncoming: true,
          description: 'Incoming transfer',
        ),
      ],
    );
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
          path: AppRoutes.chat,
          builder: (_, state) {
            entries.add(state.extra);
            return const Scaffold(body: Text('CHAT'));
          },
        ),
        GoRoute(
          path: AppRoutes.transactions,
          builder: (_, _) => const Scaffold(body: Text('ACTIVITY')),
        ),
        GoRoute(
          path: AppRoutes.transactionDetail,
          builder: (_, _) => const Scaffold(body: Text('DETAIL')),
        ),
        GoRoute(
          path: '/cover',
          builder: (_, _) => const Scaffold(body: Text('COVER')),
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
    return (f, session, router, observer, entries);
  }

  for (final action in ['open', 'send', 'add', 'mic']) {
    testWidgets(
      'Home $action transfers one intended draft and preserves cancellation',
      (t) async {
        final (_, _, router, counter, entries) = await pump(t);
        final talk = t.widget<HomeInsightTalk>(find.byType(HomeInsightTalk));
        talk.controller.value = const TextEditingValue(
          text: '  Plan my budget  ',
          selection: TextSelection(baseOffset: 2, extentOffset: 7),
        );
        await t.pump();
        final before = counter.pushes;
        final callback = switch (action) {
          'send' => talk.onSend,
          'add' => talk.onAdd,
          'mic' => talk.onMic,
          _ => talk.onOpen,
        };
        callback();
        callback();
        callback();
        await t.pumpAndSettle();
        expect(router.state.uri.path, AppRoutes.chat);
        expect(counter.pushes, before + 1);
        expect(entries, hasLength(1));
        if (action == 'send') {
          expect(entries.single, 'Plan my budget');
        } else {
          final request = entries.single! as ChatEntryRequest;
          expect(request.draft.text, '  Plan my budget  ');
          expect(
            request.draft.selection,
            const TextSelection(baseOffset: 2, extentOffset: 7),
          );
          expect(request.action, switch (action) {
            'add' => ChatEntryAction.attachment,
            'mic' => ChatEntryAction.voice,
            _ => null,
          });
        }
        router.pop();
        await t.pumpAndSettle();
        final restored = t
            .widget<HomeInsightTalk>(find.byType(HomeInsightTalk))
            .controller;
        expect(restored.text, action == 'send' ? '' : '  Plan my budget  ');
        if (action != 'send') {
          expect(
            restored.selection,
            const TextSelection(baseOffset: 2, extentOffset: 7),
          );
        }
        await t.pumpWidget(const SizedBox());
      },
    );
  }
  for (final action in ['open', 'send', 'add', 'mic', 'detail', 'view-all']) {
    for (final interruption in [
      'cover',
      'background',
      'dispose',
      'account',
      'same-account-login',
    ]) {
      testWidgets('$action cannot navigate after $interruption', (t) async {
        final (_, session, router, counter, entries) = await pump(t);
        final talk = t.widget<HomeInsightTalk>(find.byType(HomeInsightTalk));
        talk.controller.text = 'A draft';
        final card = t.widget<HomeTransactionCard>(
          find.byType(HomeTransactionCard),
        );
        final header = t.widget<HomeSectionHeader>(
          find.byType(HomeSectionHeader),
        );
        final callback = switch (action) {
          'send' => talk.onSend,
          'add' => talk.onAdd,
          'mic' => talk.onMic,
          'detail' => card.onTap,
          'view-all' => header.onAction!,
          _ => talk.onOpen,
        };
        switch (interruption) {
          case 'cover':
            unawaited(router.push<void>('/cover'));
            await t.pumpAndSettle();
          case 'background':
            t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
          case 'dispose':
            await t.pumpWidget(const SizedBox());
          case 'account':
            session.replace(id: 'other');
            await t.pump();
          case 'same-account-login':
            session.replace(id: 'owner');
            await t.pump();
        }
        final before = counter.pushes;
        callback();
        await t.pump();
        await t.pump(const Duration(milliseconds: 500));
        expect(counter.pushes, before);
        expect(entries, isEmpty);
        expect(t.takeException(), isNull);
        if (interruption == 'background') {
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
          t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        }
        await t.pumpWidget(const SizedBox());
      });
    }
  }
  testWidgets(
    'empty submit remains Home and recent handoffs open one correct destination',
    (t) async {
      final (_, _, router, counter, entries) = await pump(t);
      final talk = t.widget<HomeInsightTalk>(find.byType(HomeInsightTalk));
      talk.controller.text = '   ';
      talk.onSend();
      await t.pump();
      expect(entries, isEmpty);
      expect(router.state.uri.path, AppRoutes.home);
      final card = t.widget<HomeTransactionCard>(
        find.byType(HomeTransactionCard),
      );
      final before = counter.pushes;
      card.onTap();
      card.onTap();
      await t.pumpAndSettle();
      expect(counter.pushes, before + 1);
      expect(
        router.state.uri.path,
        AppRoutes.transactionDetail.withArg('fixture'),
      );
      router.pop();
      await t.pumpAndSettle();
      final callback = t
          .widget<HomeSectionHeader>(find.byType(HomeSectionHeader))
          .onAction!;
      callback();
      callback();
      await t.pumpAndSettle();
      expect(router.state.uri.path, AppRoutes.transactions);
      expect(router.canPop(), isFalse);
      await t.pumpWidget(const SizedBox());
    },
  );
}

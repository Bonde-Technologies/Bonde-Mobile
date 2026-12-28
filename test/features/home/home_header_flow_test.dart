import 'dart:async';

import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/notifications/push_service.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/home/data/home_models.dart';
import 'package:bonde/features/home/presentation/home_cubit.dart';
import 'package:bonde/features/home/presentation/home_screen.dart';
import 'package:bonde/features/home/presentation/widgets/verification_banner_carousel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/asset_mock.dart';
import '../../helpers/home_header_fakes.dart';
import '../../helpers/passcode_entry_fakes.dart';

void main() {
  Future<(HomeHeaderFixture, EntrySession, GoRouter)> pump(
    WidgetTester t, {
    HomeHeaderFixture? fixture,
    bool gated = false,
  }) async {
    final f = fixture ?? HomeHeaderFixture();
    final session = EntrySession(unlocked: true, id: 'owner');
    getIt.registerSingleton<PushService>(f.push);
    if (gated) getIt.registerSingleton<HomeCubit>(f.cubit);
    addTearDown(() => getIt.reset());
    addTearDown(session.close);
    addTearDown(f.cubit.close);
    mockImageAssets(t);
    final router = GoRouter(
      initialLocation: AppRoutes.home,
      routes: [
        GoRoute(
          path: AppRoutes.home,
          builder: (_, _) => gated
              ? const SessionHomeScreen()
              : HomeScreen(cubit: f.cubit, accountId: 'owner'),
        ),
        GoRoute(
          path: '/cover',
          builder: (_, _) => const Scaffold(body: Text('COVER')),
        ),
        GoRoute(
          path: AppRoutes.notifications,
          builder: (_, _) => const Scaffold(body: Text('NOTIFICATIONS')),
        ),
        GoRoute(
          path: AppRoutes.profile,
          builder: (_, _) => const Scaffold(body: Text('PROFILE')),
        ),
        GoRoute(
          path: AppRoutes.kycVerification,
          builder: (_, _) => const Scaffold(body: Text('BVN ENTRY')),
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
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    return (f, session, router);
  }

  for (final interruption in [
    'cover-return',
    'background',
    'dispose',
    'account',
    'same-account-login',
  ]) {
    testWidgets('notification permission cannot navigate after $interruption', (
      t,
    ) async {
      final f = HomeHeaderFixture()..push.permission = Completer<bool>();
      final (_, session, router) = await pump(t, fixture: f);
      final bell = find.bySemanticsLabel('Notifications');
      await t.tap(bell);
      await t.pump();
      if (interruption == 'cover-return') {
        unawaited(router.push('/cover'));
        await t.pumpAndSettle();
        router.pop();
        await t.pumpAndSettle();
      }
      if (interruption == 'background') {
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await t.pump();
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await t.pump();
      }
      if (interruption == 'dispose') await t.pumpWidget(const SizedBox());
      if (interruption == 'account' || interruption == 'same-account-login') {
        session.replace(id: interruption == 'account' ? 'other' : 'owner');
        await t.pump();
      }
      f.push.permission!.complete(true);
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(find.text('NOTIFICATIONS'), findsNothing);
      expect(f.push.checks, 1);
    });
  }
  testWidgets('duplicate bell taps produce one owned navigation', (t) async {
    final f = HomeHeaderFixture()..push.permission = Completer<bool>();
    await pump(t, fixture: f);
    final bell = find.bySemanticsLabel('Notifications');
    await t.tap(bell);
    await t.tap(bell);
    expect(f.push.checks, 1);
    f.push.permission!.complete(true);
    await t.pumpAndSettle();
    expect(find.text('NOTIFICATIONS'), findsOneWidget);
  });
  testWidgets(
    'a disposed Home cannot publish its delayed wallet into the shared feed',
    (t) async {
      final f = HomeHeaderFixture()..walletGate = Completer<void>();
      await pump(t, fixture: f);
      await t.pumpWidget(const SizedBox());
      f.walletGate!.complete();
      await t.pumpAndSettle();
      expect(f.cubit.state, isA<HomeInitial>());
      final reads = verify(f.repository.wallet).callCount;
      await f.cubit.refresh();
      verifyNever(f.repository.wallet);
      expect(reads, 1);
    },
  );
  testWidgets(
    'same-account login starts a new feed and discards the old response',
    (t) async {
      final f = HomeHeaderFixture();
      final gate = Completer<WalletBalance>();
      var reads = 0;
      when(f.repository.wallet).thenAnswer((_) async {
        reads++;
        if (reads == 1) return gate.future;
        return const WalletBalance(
          balance: '200.00',
          currency: 'NGN',
          isActive: true,
        );
      });
      final (_, session, _) = await pump(t, fixture: f, gated: true);
      session.replace(id: 'owner');
      await t.pump();
      session.cubit.unlockPasscode();
      await t.pumpAndSettle();
      expect((f.cubit.state as HomeLoaded).balance!.balance, '200.00');
      gate.complete(
        const WalletBalance(balance: '100.00', currency: 'NGN', isActive: true),
      );
      await t.pumpAndSettle();
      expect((f.cubit.state as HomeLoaded).balance!.balance, '200.00');
    },
  );
  testWidgets(
    'missing activity and zero balances never inherit the default ACTIVE badge',
    (t) async {
      final f = HomeHeaderFixture(active: null);
      await pump(t, fixture: f);
      expect(find.text('ACTIVE'), findsNothing);
      expect(find.textContaining('₦'), findsWidgets);
      f.balance = const WalletBalance(
        balance: '0.00',
        currency: 'NGN',
        isActive: true,
      );
      await f.cubit.refresh();
      await t.pumpAndSettle();
      expect(find.text('ACTIVE'), findsNothing);
    },
  );
  testWidgets(
    'hidden Home balance removes the real amount from text and semantics',
    (t) async {
      await pump(t);
      final semantics = t.ensureSemantics();
      await t.tap(find.byKey(const ValueKey('home-balance-toggle')));
      await t.pump();
      expect(find.text('₦125,000.50'), findsNothing);
      expect(find.bySemanticsLabel('Balance hidden'), findsOneWidget);
      await t.tap(find.byTooltip('Show balance'));
      await t.pump();
      expect(find.text('₦125,000.50'), findsOneWidget);
      semantics.dispose();
    },
  );
  testWidgets(
    'both reminders retain phone-first priority and KYC opens the BVN route',
    (t) async {
      final f = HomeHeaderFixture(phone: false, identity: false);
      await pump(t, fixture: f);
      expect(find.text('Complete phone verification'), findsOneWidget);
      await t.tap(find.byTooltip('Next verification reminder'));
      await t.pump();
      expect(find.text('Complete your verification'), findsOneWidget);
      await t.tap(find.text('Verify'));
      await t.pumpAndSettle();
      expect(find.text('BVN ENTRY'), findsOneWidget);
      expect(find.byType(VerificationBannerCarousel), findsNothing);
    },
  );
}

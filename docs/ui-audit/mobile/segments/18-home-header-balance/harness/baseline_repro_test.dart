import 'dart:async';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/notifications/push_service.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import '../../../../../../test/helpers/home_header_fakes.dart';
import '../../../../../../test/helpers/asset_mock.dart';
import 'home_cubit_before.dart' as old;
import 'home_screen_before.dart' as ui;

void main() {
  Future<(HomeHeaderFixture, old.HomeCubit, GoRouter)> mount(
    WidgetTester t, {
    bool loading = false,
  }) async {
    final f = HomeHeaderFixture();
    if (loading) f.walletGate = Completer<void>();
    f.push.permission = Completer<bool>();
    final cubit = old.HomeCubit(f.repository, f.log);
    addTearDown(cubit.close);
    addTearDown(f.cubit.close);
    getIt.registerSingleton<PushService>(f.push);
    addTearDown(() => getIt.reset());
    mockImageAssets(t);
    final router = GoRouter(
      initialLocation: AppRoutes.home,
      routes: [
        GoRoute(
          path: AppRoutes.home,
          builder: (_, _) => ui.HomeScreen(cubit: cubit),
        ),
        GoRoute(
          path: '/cover',
          builder: (_, _) => const Scaffold(body: Text('COVER')),
        ),
        GoRoute(
          path: AppRoutes.notifications,
          builder: (_, _) => const Scaffold(body: Text('NOTIFICATIONS')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await t.pumpWidget(
      MaterialApp.router(theme: BondeTheme.dark(), routerConfig: router),
    );
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    return (f, cubit, router);
  }

  testWidgets('archived delayed permission navigates over an unrelated cover', (
    t,
  ) async {
    final (f, _, router) = await mount(t);
    await t.tap(find.bySemanticsLabel('Notifications'));
    await t.pump();
    unawaited(router.push('/cover'));
    await t.pumpAndSettle();
    expect(find.text('COVER'), findsOneWidget);
    f.push.permission!.complete(true);
    await t.pumpAndSettle();
    expect(find.text('NOTIFICATIONS'), findsOneWidget);
  });
  testWidgets('archived disposed Home still publishes its late wallet result', (
    t,
  ) async {
    final (f, cubit, _) = await mount(t, loading: true);
    await t.pumpWidget(const SizedBox());
    f.walletGate!.complete();
    await t.pumpAndSettle();
    expect(cubit.state, isA<old.HomeLoaded>());
  });
}

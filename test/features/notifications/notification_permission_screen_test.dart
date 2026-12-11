import 'dart:async';

import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/notifications/push_service.dart';
import 'package:bonde/core/notifications/push_session_sync.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/profile_preferences.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/notifications/presentation/notification_permission_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fake_push_service.dart';
import '../../helpers/set_design_size.dart';

final GetIt getIt = GetIt.instance;

class _MockPushSessionSync extends Mock implements PushSessionSync {}

class _Stub extends StatelessWidget {
  const _Stub(this.label);

  final String label;

  @override
  Widget build(BuildContext context) =>
      Scaffold(body: Center(child: Text(label)));
}

/// Builds a router that mirrors the app shell: home and notifications are
/// shell branches, the pre-prompt is a top-level page the bell pushes onto.
GoRouter buildRouter(FakePushService pushService) => GoRouter(
  routes: <RouteBase>[
    GoRoute(
      path: AppRoutes.notificationPermission,
      builder: (_, _) => const NotificationPermissionScreen(),
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          Scaffold(body: navigationShell),
      branches: <StatefulShellBranch>[
        StatefulShellBranch(
          routes: <RouteBase>[
            GoRoute(
              path: AppRoutes.home,
              builder: (_, _) => const _Stub('Home'),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: <RouteBase>[
            GoRoute(
              path: AppRoutes.notifications,
              builder: (_, _) => const _Stub('Notifications'),
            ),
          ],
        ),
      ],
    ),
  ],
);

void main() {
  late FakePushService pushService;
  late GoRouter router;
  late _MockPushSessionSync sync;

  setUp(() {
    pushService = FakePushService();
    sync = _MockPushSessionSync();
    when(sync.start).thenAnswer((_) async {});
    getIt.registerSingleton<PushSessionSync>(sync);
    ProfilePreferences.instance.value = {};
    addTearDown(() => ProfilePreferences.instance.value = {});
    getIt.registerLazySingleton<PushService>(() => pushService);
    getIt.registerLazySingleton<UiFeedbackService>(UiFeedbackService.new);
    addTearDown(() => getIt.reset());
  });

  /// Pumps the router and lands on the pre-prompt the way the bell does:
  /// home is active, then the top-level page is pushed on top.
  Future<void> pumpAtPrePrompt(WidgetTester tester) async {
    setDesignSize(tester);
    router = buildRouter(pushService);
    addTearDown(router.dispose);
    router.go(AppRoutes.home);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: BondeTheme.dark(),
        scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
        routerConfig: router,
      ),
    );
    await tester.pumpAndSettle();
    // The push future only resolves once the route is popped, so it must not be
    // awaited here; `pumpAndSettle` below drains the transition.
    unawaited(router.push(AppRoutes.notificationPermission));
    await tester.pumpAndSettle();
  }

  testWidgets('renders the pre-prompt copy', (tester) async {
    await pumpAtPrePrompt(tester);

    expect(find.text('Stay in the loop'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    expect(find.text('Not Right Now'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
  });

  testWidgets(
    'Continue requests permission and lands on the list, dropping the pre-prompt',
    (tester) async {
      await pumpAtPrePrompt(tester);

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(pushService.requestPermissionCalls, 1);
      expect(find.text('Notifications'), findsOneWidget);
      // The pushed pre-prompt must leave the stack — otherwise the back button
      // on the list would lead straight back into the decision the user just
      // made.
      expect(find.byType(NotificationPermissionScreen), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('a grant from Continue shows no settings hint', (tester) async {
    await pumpAtPrePrompt(tester);
    pushService.notificationsEnabled = true;

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.textContaining('device settings'), findsNothing);
    verify(sync.start).called(1);
  });

  testWidgets('permission grant respects disabled device push preference', (
    tester,
  ) async {
    ProfilePreferences.instance.value = {'pushEnabled': false};
    await pumpAtPrePrompt(tester);
    pushService.notificationsEnabled = true;

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Notifications'), findsOneWidget);
    verifyNever(sync.start);
  });

  testWidgets(
    'a denied Continue lands on the list and points at device settings',
    (tester) async {
      // Standing in for the permanently-denied case where the OS dialog never
      // reappears: `requestPermission` resolves to false either way.
      pushService.notificationsEnabled = false;

      await pumpAtPrePrompt(tester);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.text('Notifications'), findsOneWidget);
      expect(pushService.requestPermissionCalls, 1);
      expect(find.textContaining('device settings'), findsOneWidget);
      verifyNever(sync.start);
    },
  );

  testWidgets('Not Right Now lands on the list without asking', (tester) async {
    await pumpAtPrePrompt(tester);

    await tester.tap(find.text('Not Right Now'));
    await tester.pumpAndSettle();

    expect(pushService.requestPermissionCalls, 0);
    expect(find.text('Notifications'), findsOneWidget);
    expect(find.byType(NotificationPermissionScreen), findsNothing);
  });

  testWidgets('Skip also lands on the list without asking', (tester) async {
    await pumpAtPrePrompt(tester);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(pushService.requestPermissionCalls, 0);
    expect(find.text('Notifications'), findsOneWidget);
    expect(find.byType(NotificationPermissionScreen), findsNothing);
  });

  testWidgets('renders without overflow on a small phone', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await pumpAtPrePrompt(tester);

    expect(tester.takeException(), isNull);
  });
}

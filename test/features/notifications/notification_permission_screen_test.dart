import 'dart:async';

import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/notifications/push_service.dart';
import 'package:bonde/core/notifications/push_session_sync.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/profile_preferences.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/notifications/presentation/notification_permission_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fake_push_service.dart';
import '../../helpers/passcode_entry_fakes.dart';
import '../../helpers/set_design_size.dart';

final GetIt getIt = GetIt.instance;

class _MockPushSessionSync extends Mock implements PushSessionSync {}

class _ControlledPush extends FakePushService {
  final result = Completer<bool>();
  bool fail = false;
  @override
  Future<bool> requestPermission() {
    requestPermissionCalls++;
    if (fail) throw StateError('permission unavailable');
    return result.future;
  }
}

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
    GoRoute(path: '/covered', builder: (_, _) => const _Stub('Covered')),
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
  late EntrySession session;

  setUp(() {
    session = EntrySession(unlocked: true);
    addTearDown(session.close);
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
        builder: (_, child) => BlocProvider<SessionCubit>.value(
          value: session.cubit,
          child: child!,
        ),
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

    expect(find.text('Get Notified'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    expect(find.text('Not Right Now'), findsOneWidget);
    expect(find.text('Skip'), findsNothing);
  });

  testWidgets(
    'Continue requests permission and lands on the list, dropping the pre-prompt',
    (tester) async {
      await pumpAtPrePrompt(tester);

      await tester.ensureVisible(find.text('Continue'));
      await tester.pumpAndSettle();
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

    await tester.ensureVisible(find.text('Continue'));
    await tester.pumpAndSettle();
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

    await tester.ensureVisible(find.text('Continue'));
    await tester.pumpAndSettle();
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
      await tester.ensureVisible(find.text('Continue'));
      await tester.pumpAndSettle();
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

    await tester.ensureVisible(find.text('Not Right Now'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Not Right Now'));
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
  testWidgets(
    'Continue is single flight and account replacement retires permission result',
    (tester) async {
      final pending = _ControlledPush();
      await getIt.unregister<PushService>();
      getIt.registerSingleton<PushService>(pending);
      await pumpAtPrePrompt(tester);
      await tester.ensureVisible(find.text('Continue'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pump();
      expect(pending.requestPermissionCalls, 1);
      expect(find.text('Checking permission…'), findsOneWidget);
      session.replace(id: 'replacement');
      pending.result.complete(true);
      await tester.pumpAndSettle();
      verifyNever(sync.start);
      expect(find.byType(NotificationPermissionScreen), findsOneWidget);
      expect(router.state.uri.path, AppRoutes.notificationPermission);
    },
  );
  testWidgets(
    'permission exception leaves an explicit retry and optional exit',
    (tester) async {
      final pending = _ControlledPush()..fail = true;
      await getIt.unregister<PushService>();
      getIt.registerSingleton<PushService>(pending);
      await pumpAtPrePrompt(tester);
      await tester.ensureVisible(find.text('Continue'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Unable to check notification permission'),
        findsOneWidget,
      );
      expect(find.text('Continue'), findsOneWidget);
      expect(find.text('Not Right Now'), findsOneWidget);
      verifyNever(sync.start);
    },
  );
  testWidgets(
    'leaving during the OS request cannot navigate or register later',
    (tester) async {
      final pending = _ControlledPush();
      await getIt.unregister<PushService>();
      getIt.registerSingleton<PushService>(pending);
      await pumpAtPrePrompt(tester);
      await tester.ensureVisible(find.text('Continue'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pump();
      router.go(AppRoutes.home);
      await tester.pumpAndSettle();
      pending.result.complete(true);
      await tester.pumpAndSettle();
      expect(find.text('Home'), findsOneWidget);
      verifyNever(sync.start);
    },
  );

  testWidgets(
    'covering the introduction retires a delayed permission response',
    (tester) async {
      final pending = _ControlledPush();
      await getIt.unregister<PushService>();
      getIt.registerSingleton<PushService>(pending);
      await pumpAtPrePrompt(tester);
      await tester.ensureVisible(find.text('Continue'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pump();
      unawaited(router.push('/covered'));
      await tester.pumpAndSettle();
      pending.result.complete(true);
      await tester.pumpAndSettle();
      expect(find.text('Covered'), findsOneWidget);
      verifyNever(sync.start);
    },
  );
  testWidgets(
    'native inactive callback waits for resume without abandoning consent',
    (tester) async {
      final pending = _ControlledPush();
      await getIt.unregister<PushService>();
      getIt.registerSingleton<PushService>(pending);
      await pumpAtPrePrompt(tester);
      await tester.ensureVisible(find.text('Continue'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      pending.result.complete(true);
      await tester.pump();
      verifyNever(sync.start);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      verify(sync.start).called(1);
      expect(find.text('Notifications'), findsOneWidget);
    },
  );
}

import 'dart:async';

import 'package:bonde/core/models/session_state.dart';
import 'package:bonde/core/router/app_back_button_dispatcher.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _Session extends Mock implements SessionCubit {}

SessionState _authenticated({String id = 'first', bool unlocked = true}) =>
    SessionState.authenticated(
      session: AuthSessionData(
        accessToken: 'test',
        refreshToken: 'test',
        expiry: DateTime.now().add(const Duration(hours: 1)),
      ),
      user: AuthUserData(
        id: id,
        email: 'test@example.test',
        isEmailVerified: true,
      ),
      passcodeSet: true,
      passcodeUnlocked: unlocked,
      isRestoredSession: true,
    );

void main() {
  late GoRouter router;
  late AppBackButtonDispatcher dispatcher;
  late GlobalKey<NavigatorState> navigator;
  late StreamController<SessionState> changes;
  late SessionState state;
  late int exits, revision;
  late List<bool> frameworkBack;

  Future<void> mount(
    WidgetTester tester, {
    String path = AppRoutes.home,
    Size size = const Size(390, 844),
    double scale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    state = _authenticated();
    frameworkBack = [];
    exits = 0;
    revision = 0;
    changes = StreamController<SessionState>.broadcast(sync: true);
    final session = _Session();
    when(() => session.state).thenAnswer((_) => state);
    when(() => session.stream).thenAnswer((_) => changes.stream);
    when(() => session.enrollmentRevision).thenAnswer((_) => revision);
    navigator = GlobalKey<NavigatorState>();
    router = GoRouter(
      navigatorKey: navigator,
      initialLocation: path,
      routes: [
        for (final p in [
          AppRoutes.home,
          AppRoutes.wallet,
          AppRoutes.cards,
          AppRoutes.transactions,
          AppRoutes.profile,
          AppRoutes.settings,
          '${AppRoutes.settings}/appearance',
          AppRoutes.chat,
          AppRoutes.login,
        ])
          GoRoute(
            path: p,
            builder: (_, _) => Scaffold(body: Text(p)),
          ),
      ],
    );
    dispatcher = AppBackButtonDispatcher(
      router: router,
      session: session,
      navigatorKey: navigator,
    );
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.pop') exits++;
        if (call.method == 'SystemNavigator.setFrameworkHandlesBack') {
          frameworkBack.add(call.arguments as bool);
        }
        return null;
      },
    );
    addTearDown(() async {
      dispatcher.dispose();
      router.dispose();
      await changes.close();
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      );
    });
    await tester.pumpWidget(
      MaterialApp.router(
        routerDelegate: router.routerDelegate,
        routeInformationParser: router.routeInformationParser,
        routeInformationProvider: router.routeInformationProvider,
        backButtonDispatcher: dispatcher,
        onNavigationNotification: dispatcher.onNavigationNotification,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> back(WidgetTester tester) async {
    unawaited(tester.binding.handlePopRoute());
    await tester.pumpAndSettle();
  }

  testWidgets('Back unwinds visited tabs instead of exiting', (tester) async {
    await mount(tester);
    expect(frameworkBack, isNotEmpty);
    expect(frameworkBack.every((value) => value), isTrue);
    router.go(AppRoutes.wallet);
    await tester.pumpAndSettle();
    router.go(AppRoutes.cards);
    await tester.pumpAndSettle();
    router.go(AppRoutes.transactions);
    await tester.pumpAndSettle();
    for (final expected in [
      AppRoutes.cards,
      AppRoutes.wallet,
      AppRoutes.home,
    ]) {
      await back(tester);
      expect(router.state.uri.path, expected);
    }
    expect(exits, 0);
  });

  testWidgets('pushed pages and dialogs pop before tab history', (
    tester,
  ) async {
    await mount(tester);
    router.go(AppRoutes.wallet);
    await tester.pumpAndSettle();
    unawaited(router.push(AppRoutes.settings));
    await tester.pumpAndSettle();
    unawaited(
      showDialog<void>(
        context: navigator.currentContext!,
        builder: (_) => const AlertDialog(title: Text('Existing dialog')),
      ),
    );
    await tester.pumpAndSettle();
    await back(tester);
    expect(find.text('Existing dialog'), findsNothing);
    expect(router.state.uri.path, AppRoutes.settings);
    await back(tester);
    expect(router.state.uri.path, AppRoutes.wallet);
    await back(tester);
    expect(router.state.uri.path, AppRoutes.home);
    expect(exits, 0);
  });

  testWidgets('a cold settings link returns to its safe parents', (
    tester,
  ) async {
    await mount(tester, path: '${AppRoutes.settings}/appearance');
    for (final expected in [
      AppRoutes.settings,
      AppRoutes.profile,
      AppRoutes.home,
    ]) {
      await back(tester);
      expect(router.state.uri.path, expected);
    }
    expect(exits, 0);
  });

  for (final tab in [
    AppRoutes.wallet,
    AppRoutes.cards,
    AppRoutes.transactions,
  ]) {
    testWidgets('cold tab $tab returns Home without a back loop', (
      tester,
    ) async {
      await mount(tester, path: tab);
      await back(tester);
      expect(router.state.uri.path, AppRoutes.home);
      await back(tester);
      expect(find.text('Exit Bonde?'), findsOneWidget);
      expect(exits, 0);
      await tester.tap(find.text('Stay'));
      await tester.pumpAndSettle();
    });
  }

  testWidgets('history cannot cross an account or lock boundary', (
    tester,
  ) async {
    await mount(tester);
    router.go(AppRoutes.wallet);
    await tester.pumpAndSettle();
    revision++;
    state = _authenticated(unlocked: false);
    changes.add(state);
    await back(tester);
    expect(router.state.uri.path, AppRoutes.wallet);
    state = _authenticated(id: 'second');
    changes.add(state);
    router.go(AppRoutes.home);
    await tester.pumpAndSettle();
    await back(tester);
    expect(find.text('Exit Bonde?'), findsOneWidget);
    expect(exits, 0);
    await tester.tap(find.text('Stay'));
    await tester.pumpAndSettle();
  });

  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(600, 960),
  ]) {
    testWidgets('exit requires confirmation at $size with large text', (
      tester,
    ) async {
      await mount(tester, size: size, scale: 2);
      await back(tester);
      expect(find.text('Exit Bonde?'), findsOneWidget);
      expect(exits, 0);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Stay'));
      await tester.pumpAndSettle();
      expect(exits, 0);
      await back(tester);
      await tester.tap(find.text('Exit'));
      await tester.pumpAndSettle();
      expect(exits, 1);
    });
  }
}

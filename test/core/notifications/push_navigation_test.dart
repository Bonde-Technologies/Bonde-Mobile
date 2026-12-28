import 'dart:async';
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/models/session_state.dart';
import 'package:bonde/core/notifications/notification_models.dart';
import 'package:bonde/core/notifications/push_message_listener.dart';
import 'package:bonde/core/notifications/push_service.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import '../../helpers/fake_push_service.dart';
import '../../helpers/passcode_entry_fakes.dart';

class Push extends FakePushService {
  final opened = StreamController<NotificationDeepLink>.broadcast();
  @override
  Stream<NotificationDeepLink> get onNotificationOpened => opened.stream;
  @override
  Future<void> dispose() => opened.close();
}

void main() {
  late Push push;
  late EntrySession entry;
  late GoRouter router;
  setUp(() {
    push = Push();
    entry = EntrySession();
    GetIt.I.registerSingleton<PushService>(push);
    router = GoRouter(
      navigatorKey: AppGlobals.navigatorKey,
      initialLocation: '/app/home',
      routes: [
        GoRoute(
          path: '/app/home',
          builder: (_, _) => const Scaffold(body: Text('Home')),
        ),
        GoRoute(
          path: '/app/approvals/:id',
          builder: (_, s) =>
              Scaffold(body: Text('Request ${s.pathParameters['id']}')),
        ),
        GoRoute(
          path: '/app/notifications',
          builder: (_, _) => const Scaffold(body: Text('Feed')),
        ),
      ],
    );
  });
  tearDown(() async {
    router.dispose();
    await push.dispose();
    await entry.close();
    await GetIt.I.reset();
  });
  Future<void> mount(WidgetTester t) async {
    await t.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        builder: (_, child) => BlocProvider<SessionCubit>.value(
          value: entry.cubit,
          child: Stack(children: [child!, const PushMessageListener()]),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  void open() => push.opened.add(
    const NotificationDeepLink(
      entityType: 'finance_authorization',
      entityId: 'request_1',
    ),
  );
  Future<void> unlock(WidgetTester t) async {
    entry.cubit.unlockPasscode();
    await t.pumpAndSettle();
    await t.pumpAndSettle();
  }

  testWidgets('locked push waits for existing passcode gate before routing', (
    t,
  ) async {
    await mount(t);
    open();
    await t.pumpAndSettle();
    expect(router.state.uri.path, '/app/home');
    await unlock(t);
    expect(router.state.uri.path, '/app/approvals/request_1');
  });
  testWidgets('account replacement discards queued old-account destination', (
    t,
  ) async {
    await mount(t);
    open();
    await t.pumpAndSettle();
    entry.replace(id: 'new-account');
    await unlock(t);
    expect(router.state.uri.path, '/app/home');
  });
  testWidgets('cold restoration waits for identity and unlock', (t) async {
    entry.state = const SessionState.unknown();
    await mount(t);
    open();
    await t.pumpAndSettle();
    entry.state = EntrySession.ready();
    entry.events.add(entry.state);
    await t.pumpAndSettle();
    expect(router.state.uri.path, '/app/home');
    await unlock(t);
    expect(router.state.uri.path, '/app/approvals/request_1');
  });
  testWidgets('logged-out cold tap cannot cross into a subsequent login', (
    t,
  ) async {
    entry.state = const SessionState.unknown();
    await mount(t);
    open();
    await t.pumpAndSettle();
    entry.state = const SessionState.loggedOut();
    entry.events.add(entry.state);
    await t.pumpAndSettle();
    entry.state = EntrySession.ready(unlocked: true, id: 'new-account');
    entry.events.add(entry.state);
    await t.pumpAndSettle();
    expect(router.state.uri.path, '/app/home');
  });
}

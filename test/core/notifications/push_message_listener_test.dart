import 'dart:async';

import 'package:bonde/core/notifications/notification_models.dart';
import 'package:bonde/core/notifications/push_message_listener.dart';
import 'package:bonde/core/notifications/push_service.dart';
import 'package:bonde/core/widgets/bonde_notification_banner.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/notifications/notification_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/asset_mock.dart';
import '../../helpers/passcode_entry_fakes.dart';
import '../../helpers/set_design_size.dart';

/// [PushService] fake whose foreground stream is driven by a broadcast
/// [StreamController] so tests can emit incoming pushes on demand.
class _Notifications extends Mock implements NotificationCubit {}

class _FakePushService implements PushService {
  // ignore: close_sinks
  final StreamController<NotificationMessage> messages =
      StreamController<NotificationMessage>.broadcast();
  // ignore: close_sinks
  final StreamController<NotificationDeepLink> opened =
      StreamController<NotificationDeepLink>.broadcast();

  @override
  Stream<NotificationMessage> get onForegroundMessage => messages.stream;

  @override
  Stream<NotificationDeepLink> get onNotificationOpened => opened.stream;

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<bool> checkPermission() async => true;

  @override
  Future<String?> getToken() async => 'fake-token';

  @override
  Stream<String> get onTokenRefresh => const Stream<String>.empty();

  @override
  Future<void> initialize() async {}

  @override
  Future<void> showLocalNotification(NotificationMessage message) async {}

  @override
  Future<void> dispose() async {}
}

Future<void> pumpListener(
  WidgetTester tester, {
  Widget? background,
  EntrySession? entry,
}) async {
  setDesignSize(tester);
  mockImageAssets(tester);
  final session = entry ?? EntrySession(unlocked: true);
  if (entry == null) addTearDown(session.close);
  await tester.pumpWidget(
    MaterialApp(
      builder: (_, child) =>
          BlocProvider<SessionCubit>.value(value: session.cubit, child: child!),
      home: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          ColoredBox(
            color: const Color(0xFF141313),
            child: background ?? const SizedBox.expand(),
          ),
          const PushMessageListener(),
        ],
      ),
    ),
  );
  await tester.pump();
}

void main() {
  late _FakePushService fake;

  setUp(() {
    fake = _FakePushService();
    final di = GetIt.instance;
    di.allowReassignment = true;
    di.registerSingleton<PushService>(fake);
  });

  tearDown(() async {
    await fake.messages.close();
    await fake.opened.close();
  });

  testWidgets('shows a system banner for a foreground message', (tester) async {
    setDesignSize(tester);
    await pumpListener(tester);

    fake.messages.add(
      const NotificationMessage(
        title: 'Purchase approved',
        body: 'You spent \$12.50 at Blue Bottle Coffee.',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(BondeNotificationBanner), findsOneWidget);
    expect(find.text('Purchase approved'), findsOneWidget);
    expect(
      find.text('You spent \$12.50 at Blue Bottle Coffee.'),
      findsOneWidget,
    );
    expect(find.text('Just now'), findsOneWidget);

    // Let it auto-dismiss so no timer is left pending.
    await tester.pump(const Duration(milliseconds: 4500));
    await tester.pumpAndSettle();
    expect(find.byType(BondeNotificationBanner), findsNothing);
  });

  testWidgets('incoming banner stays compact and leaves the page usable', (
    tester,
  ) async {
    var taps = 0;
    await pumpListener(
      tester,
      background: Align(
        alignment: Alignment.bottomCenter,
        child: ElevatedButton(
          onPressed: () => taps++,
          child: const Text('Continue on current page'),
        ),
      ),
    );
    fake.messages.add(
      const NotificationMessage(
        title: 'Purchase approved',
        body: 'Your payment completed successfully.',
        data: {'entityType': 'card', 'entityId': 'card-1'},
      ),
    );
    await tester.pumpAndSettle();

    final banner = find.byType(BondeNotificationBanner);
    expect(tester.getSize(banner).height, lessThan(160));
    await tester.tap(find.text('Continue on current page'));
    expect(taps, 1);
    expect(find.text('Purchase approved'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 4500));
    await tester.pumpAndSettle();
    expect(banner, findsNothing);
    await tester.tap(find.text('Continue on current page'));
    expect(taps, 2);
  });

  testWidgets('auto-dismisses then promotes the next queued message', (
    tester,
  ) async {
    setDesignSize(tester);
    await pumpListener(tester);

    fake.messages.add(
      const NotificationMessage(title: 'First', body: 'First body'),
    );
    await tester.pumpAndSettle();
    fake.messages.add(
      const NotificationMessage(title: 'Second', body: 'Second body'),
    );
    await tester.pumpAndSettle();

    expect(find.text('First'), findsOneWidget);
    expect(find.text('Second'), findsNothing);

    await tester.pump(const Duration(milliseconds: 4500));
    await tester.pumpAndSettle();

    expect(find.text('First'), findsNothing);
    expect(find.text('Second'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 4500));
    await tester.pumpAndSettle();
    expect(find.byType(BondeNotificationBanner), findsNothing);
  });

  testWidgets('tap dismisses the banner and clears the queue', (tester) async {
    setDesignSize(tester);
    await pumpListener(tester);

    fake.messages.add(const NotificationMessage(title: 'A', body: 'A body'));
    await tester.pumpAndSettle();
    fake.messages.add(const NotificationMessage(title: 'B', body: 'B body'));
    // Let the slide-in finish so the banner is actually hit-testable.
    await tester.pumpAndSettle();

    await tester.tap(find.byType(BondeNotificationBanner));
    await tester.pumpAndSettle();

    expect(find.byType(BondeNotificationBanner), findsNothing);

    // No queued banner flashes over after the tap.
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(BondeNotificationBanner), findsNothing);
  });

  testWidgets('ignores messages with neither title nor body', (tester) async {
    setDesignSize(tester);
    await pumpListener(tester);

    fake.messages.add(
      const NotificationMessage(
        title: '',
        body: null,
        data: <String, String>{'entityType': 'card', 'entityId': '1'},
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(BondeNotificationBanner), findsNothing);
  });
  testWidgets('changing accounts clears current and queued private banners', (
    tester,
  ) async {
    final entry = EntrySession(unlocked: true);
    addTearDown(entry.close);
    await pumpListener(tester, entry: entry);
    fake.messages.add(const NotificationMessage(title: 'Account A alert'));
    fake.messages.add(const NotificationMessage(title: 'Queued A alert'));
    await tester.pumpAndSettle();
    expect(find.text('Account A alert'), findsOneWidget);
    entry.replace(id: 'account-b');
    await tester.pumpAndSettle();
    expect(find.byType(BondeNotificationBanner), findsNothing);
    await tester.pump(const Duration(seconds: 6));
    expect(find.text('Queued A alert'), findsNothing);
  });
  testWidgets('locked sessions never show private foreground content', (
    tester,
  ) async {
    final entry = EntrySession();
    addTearDown(entry.close);
    await pumpListener(tester, entry: entry);
    fake.messages.add(const NotificationMessage(title: 'Private alert'));
    await tester.pumpAndSettle();
    expect(find.byType(BondeNotificationBanner), findsNothing);
  });
  testWidgets('background clears private banners and queued content', (
    tester,
  ) async {
    await pumpListener(tester);
    fake.messages.add(const NotificationMessage(title: 'Private alert'));
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.byType(BondeNotificationBanner), findsNothing);
  });
  testWidgets('root account replacement invalidates shared unread reads', (
    tester,
  ) async {
    final notifications = _Notifications();
    GetIt.I.registerSingleton<NotificationCubit>(notifications);
    addTearDown(() => GetIt.I.unregister<NotificationCubit>());
    final entry = EntrySession(unlocked: true);
    addTearDown(entry.close);
    await pumpListener(tester, entry: entry);
    verifyNever(notifications.reset);
    entry.replace(id: 'replacement');
    await tester.pumpAndSettle();
    verify(notifications.reset).called(1);
  });
}

import 'dart:async';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/chats/data/chat_models.dart';
import 'package:bonde/features/chats/data/chats_repository.dart';
import 'package:bonde/features/chats/presentation/service_orders_screen.dart';
import 'package:bonde/features/chats/presentation/service_purchase_screen.dart';
import 'package:bonde/features/chats/presentation/subscription_reminders_screen.dart';
import 'package:bonde/features/chats/presentation/widgets/chat_subscription_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import '../../helpers/asset_mock.dart';
import '../../helpers/passcode_entry_fakes.dart';
import 'service_purchase_test.dart' as samples;

class Repo extends Mock implements ChatsRepository {}

class Routes extends NavigatorObserver {
  final pushed = <Route<dynamic>>[];
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      pushed.add(route);
}

Map<String, dynamic> order({
  String id = 'order-1',
  String status = 'SUCCEEDED',
}) => {
  'id': id,
  'status': status,
  'quote': samples.quote(),
  'createdAt': '2026-12-27T09:30:00Z',
  'confirmedAt': status == 'PENDING' ? null : '2026-12-27T09:32:00Z',
  'providerTransactionId': status == 'SUCCEEDED' ? 'receipt-1' : null,
  'rechargeToken': status == 'SUCCEEDED' ? 'sourced-token' : null,
};
const subscription = ChatSubscription(
  id: 'subscription-1',
  serviceId: 'netflix',
  countryCode: 'NG',
  intent: 'NEW',
);
void main() {
  late EntrySession session;
  late Repo repo;
  setUp(() {
    session = EntrySession(unlocked: true);
    repo = Repo();
  });
  tearDown(() async => session.close());
  setUpAll(() => registerFallbackValue(DateTime(2027)));
  Future<void> mount(WidgetTester t, Widget child, {Routes? routes}) async {
    mockImageAssets(t);
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        theme: BondeTheme.dark(),
        navigatorObservers: routes == null ? [] : [routes],
        builder: (_, child) => BlocProvider<SessionCubit>.value(
          value: session.cubit,
          child: child!,
        ),
        home: child,
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets('cold order link has an owned route back to Home', (t) async {
    when(() => repo.serviceOrder('order-1')).thenAnswer((_) async => order());
    final router = GoRouter(
      initialLocation: '/app/services/order-1',
      routes: [
        GoRoute(
          path: AppRoutes.home,
          builder: (_, _) => const Scaffold(body: Text('Home destination')),
        ),
        GoRoute(
          path: '/app/services/:orderId',
          builder: (_, state) => ServiceOrdersScreen(
            repository: repo,
            orderId: state.pathParameters['orderId'],
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await t.pumpWidget(
      MaterialApp.router(
        theme: BondeTheme.dark(),
        routerConfig: router,
        builder: (_, child) => BlocProvider<SessionCubit>.value(
          value: session.cubit,
          child: child!,
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Payment completed'), findsOneWidget);
    await t.tap(find.byTooltip('Back to Home'));
    await t.pumpAndSettle();
    expect(find.text('Home destination'), findsOneWidget);
    verifyNever(() => repo.purchaseService(any(), any(), any()));
  });
  testWidgets('receipt Back returns to the purchase history', (t) async {
    when(repo.serviceOrders).thenAnswer((_) async => [order()]);
    await mount(t, ServiceOrdersScreen(repository: repo));
    await t.ensureVisible(find.text('View receipt and status'));
    await t.tap(find.text('View receipt and status'));
    await t.pumpAndSettle();
    expect(find.text('Payment completed'), findsOneWidget);
    await t.tap(find.byTooltip('Back'));
    await t.pumpAndSettle();
    expect(find.text('Bills and purchases'), findsOneWidget);
    expect(find.text('View receipt and status'), findsOneWidget);
  });
  testWidgets(
    'order link opens its exact receipt without a second history tap or purchase',
    (t) async {
      when(
        () => repo.serviceOrder('order-2'),
      ).thenAnswer((_) async => order(id: 'order-2'));
      await mount(t, ServiceOrdersScreen(repository: repo, orderId: 'order-2'));
      expect(find.text('Payment completed'), findsOneWidget);
      expect(find.text('View receipt and status'), findsNothing);
      expect(find.text('order-2'), findsOneWidget);
      expect(find.text('Created · local time'), findsOneWidget);
      expect(find.text('Updated · local time'), findsOneWidget);
      verify(() => repo.serviceOrder('order-2')).called(1);
      verifyNever(repo.serviceOrders);
      verifyNever(() => repo.purchaseService(any(), any(), any()));
      verifyNever(() => repo.serviceProof(any(), any()));
    },
  );
  testWidgets(
    'selected order mismatch is an error with retry, never another receipt',
    (t) async {
      var calls = 0;
      when(() => repo.serviceOrder('order-2')).thenAnswer(
        (_) async => order(id: ++calls == 1 ? 'other-order' : 'order-2'),
      );
      await mount(t, ServiceOrdersScreen(repository: repo, orderId: 'order-2'));
      expect(find.text('Could not load purchases'), findsOneWidget);
      expect(find.text('other-order'), findsNothing);
      expect(find.text('No bill purchases yet.'), findsNothing);
      await t.tap(find.text('Try again'));
      await t.pumpAndSettle();
      expect(find.text('order-2'), findsOneWidget);
      expect(find.text('Payment completed'), findsOneWidget);
    },
  );
  testWidgets('failed history refresh completes and explicit retry recovers', (
    t,
  ) async {
    var calls = 0;
    when(repo.serviceOrders).thenAnswer((_) async {
      if (++calls == 2) throw StateError('Controlled outage');
      return [order()];
    });
    await mount(t, ServiceOrdersScreen(repository: repo));
    await t.drag(find.byType(ListView), const Offset(0, 500));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.text('Could not load purchases'), findsOneWidget);
    await t.ensureVisible(find.text('Try again'));
    await t.tap(find.text('Try again'));
    await t.pumpAndSettle();
    expect(calls, 3);
    expect(find.text('View receipt and status'), findsOneWidget);
  });
  for (final same in [false, true]) {
    for (final kind in ['history', 'reminders', 'order-link']) {
      testWidgets(
        '$kind discards a late response after ${same ? 'same-account replacement' : 'account change'}',
        (t) async {
          final pending = Completer<List<Map<String, dynamic>>>();
          final selected = Completer<Map<String, dynamic>>();
          when(repo.serviceOrders).thenAnswer((_) => pending.future);
          when(repo.subscriptionReminders).thenAnswer((_) => pending.future);
          when(
            () => repo.serviceOrder('order-1'),
          ).thenAnswer((_) => selected.future);
          mockImageAssets(t);
          final child = kind == 'history'
              ? ServiceOrdersScreen(repository: repo)
              : kind == 'reminders'
              ? SubscriptionRemindersScreen(repository: repo)
              : ServiceOrdersScreen(repository: repo, orderId: 'order-1');
          await t.pumpWidget(
            MaterialApp(
              theme: BondeTheme.dark(),
              builder: (_, child) => BlocProvider<SessionCubit>.value(
                value: session.cubit,
                child: child!,
              ),
              home: child,
            ),
          );
          await t.pump();
          session.replace(id: same ? 'entry-test' : 'other-account');
          await t.pump();
          await t.pump();
          pending.complete(
            kind == 'reminders'
                ? [
                    {
                      'id': 'reminder-1',
                      'serviceId': 'netflix',
                      'countryCode': 'NG',
                      'dueAt': '2027-01-27T09:00:00Z',
                    },
                  ]
                : [order()],
          );
          selected.complete(order());
          await t.pumpAndSettle();
          expect(
            find.text('Your session changed. Reopen this screen to continue.'),
            findsOneWidget,
          );
          expect(find.text('Ikeja prepaid electricity'), findsNothing);
          expect(find.text('Netflix'), findsNothing);
          expect(find.text('sourced-token'), findsNothing);
          expect(t.takeException(), isNull);
        },
      );
    }
  }
  testWidgets('account replacement removes loaded receipt and stops polling', (
    t,
  ) async {
    when(() => repo.serviceOrder('order-1')).thenAnswer((_) async => order());
    await mount(
      t,
      ServicePurchaseScreen(
        quote: samples.quote(),
        repository: repo,
        existingOrder: order(status: 'PENDING'),
      ),
    );
    session.replace(id: 'other-account');
    await t.pumpAndSettle();
    await t.pump(const Duration(seconds: 4));
    expect(find.text('Ikeja prepaid electricity'), findsNothing);
    verifyNever(() => repo.serviceOrder(any()));
    expect(t.takeException(), isNull);
  });
  testWidgets('refresh rejects another order and never exposes its token', (
    t,
  ) async {
    when(
      () => repo.serviceOrder('order-1'),
    ).thenAnswer((_) async => order(id: 'other-order'));
    await mount(
      t,
      ServicePurchaseScreen(
        quote: samples.quote(),
        repository: repo,
        existingOrder: order(status: 'PENDING'),
      ),
    );
    await t.ensureVisible(find.text('Refresh status'));
    await t.tap(find.text('Refresh status'));
    await t.pumpAndSettle();
    expect(find.text('Payment in progress'), findsOneWidget);
    expect(find.text('Could not update payment'), findsOneWidget);
    expect(find.text('sourced-token'), findsNothing);
    expect(find.text('other-order'), findsNothing);
    expect(find.text('order-1'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('receipt refresh uses the returned quote for the same order', (
    t,
  ) async {
    final updated = order()
      ..['quote'] = {
        ...samples.quote(),
        'name': 'Updated sourced service name',
      };
    when(() => repo.serviceOrder('order-1')).thenAnswer((_) async => updated);
    await mount(
      t,
      ServicePurchaseScreen(
        quote: samples.quote(),
        repository: repo,
        existingOrder: order(status: 'PENDING'),
      ),
    );
    await t.ensureVisible(find.text('Refresh status'));
    await t.tap(find.text('Refresh status'));
    await t.pumpAndSettle();
    expect(find.text('Updated sourced service name'), findsOneWidget);
    expect(find.text('Ikeja prepaid electricity'), findsNothing);
    expect(find.text('Payment completed'), findsOneWidget);
  });
  testWidgets('status refresh stays single flight under repeated activation', (
    t,
  ) async {
    final pending = Completer<Map<String, dynamic>>();
    when(() => repo.serviceOrder('order-1')).thenAnswer((_) => pending.future);
    await mount(
      t,
      ServicePurchaseScreen(
        quote: samples.quote(),
        repository: repo,
        existingOrder: order(status: 'PENDING'),
      ),
    );
    final callback = t
        .widget<BondeButton>(
          find
              .ancestor(
                of: find.text('Refresh status'),
                matching: find.byType(BondeButton),
              )
              .first,
        )
        .onPressed!;
    callback();
    callback();
    await t.pump();
    verify(() => repo.serviceOrder('order-1')).called(1);
    expect(find.text('Refreshing status…'), findsOneWidget);
    pending.complete(order());
    await t.pumpAndSettle();
  });
  for (final reminders in [false, true]) {
    testWidgets(
      'subscription ${reminders ? 'reminder management' : 'merchant handoff'} navigates once under duplicate taps',
      (t) async {
        final routes = Routes();
        when(repo.subscriptionReminders).thenAnswer((_) async => []);
        await mount(
          t,
          Scaffold(
            body: SingleChildScrollView(
              child: ChatSubscriptionCard(
                subscription: subscription,
                messageId: 'message-1',
                repository: repo,
              ),
            ),
          ),
          routes: routes,
        );
        final label = reminders ? 'Manage reminders' : 'Continue to Netflix';
        final button = find
            .ancestor(
              of: find.text(label),
              matching: reminders
                  ? find.byType(TextButton)
                  : find.byType(FilledButton),
            )
            .first;
        final callback = t.widget<ButtonStyleButton>(button).onPressed!;
        callback();
        callback();
        expect(
          routes.pushed.where(
            (route) =>
                route.settings.name ==
                (reminders
                    ? '/subscriptions/reminders'
                    : '/merchant/subscription'),
          ),
          hasLength(1),
        );
        final route = routes.pushed.last;
        expect(
          route.settings.arguments,
          reminders ? null : subscription.checkoutUrl,
        );
        // Inspect the route without constructing a native WebView.
        route.navigator!.removeRoute(route);
        await t.pumpAndSettle();
        verifyNever(repo.credits);
      },
    );
  }
  for (final reminders in [false, true]) {
    testWidgets(
      'queued subscription ${reminders ? 'reminder' : 'merchant'} route cannot mount after account replacement',
      (t) async {
        when(repo.subscriptionReminders).thenAnswer((_) async => []);
        await mount(
          t,
          Scaffold(
            body: SingleChildScrollView(
              child: ChatSubscriptionCard(
                subscription: subscription,
                messageId: 'message-1',
                repository: repo,
              ),
            ),
          ),
        );
        final label = reminders ? 'Manage reminders' : 'Continue to Netflix';
        final target = find
            .ancestor(
              of: find.text(label),
              matching: reminders
                  ? find.byType(TextButton)
                  : find.byType(FilledButton),
            )
            .first;
        t.widget<ButtonStyleButton>(target).onPressed!();
        session.replace(id: 'other-account');
        await t.pumpAndSettle();
        expect(
          find.text('Your session changed. Reopen this screen to continue.'),
          findsOneWidget,
        );
        expect(find.byType(SubscriptionRemindersScreen), findsNothing);
        verifyNever(repo.subscriptionReminders);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      },
    );
  }
  testWidgets('queued receipt cannot mount old order data in a new account', (
    t,
  ) async {
    when(repo.serviceOrders).thenAnswer((_) async => [order()]);
    await mount(t, ServiceOrdersScreen(repository: repo));
    final target = find
        .ancestor(
          of: find.text('View receipt and status'),
          matching: find.byType(OutlinedButton),
        )
        .first;
    t.widget<OutlinedButton>(target).onPressed!();
    session.replace(id: 'other-account');
    await t.pumpAndSettle();
    expect(
      find.text('Your session changed. Reopen this screen to continue.'),
      findsOneWidget,
    );
    expect(find.text('sourced-token'), findsNothing);
    expect(find.byType(ServicePurchaseScreen), findsNothing);
    verifyNever(() => repo.serviceOrder(any()));
    await t.pumpWidget(const SizedBox());
  });
  testWidgets(
    'old subscription callbacks cannot open a new account merchant route',
    (t) async {
      final routes = Routes();
      await mount(
        t,
        Scaffold(
          body: SingleChildScrollView(
            child: ChatSubscriptionCard(
              subscription: subscription,
              messageId: 'message-1',
              repository: repo,
            ),
          ),
        ),
        routes: routes,
      );
      final callback = t
          .widget<FilledButton>(
            find
                .ancestor(
                  of: find.text('Continue to Netflix'),
                  matching: find.byType(FilledButton),
                )
                .first,
          )
          .onPressed!;
      session.replace(id: 'other-account');
      await t.pumpAndSettle();
      callback();
      await t.pumpAndSettle();
      expect(routes.pushed, hasLength(1));
      expect(find.text('Netflix'), findsNothing);
    },
  );
  testWidgets(
    'reminder cancellation has one selected action and preserves rows on failure',
    (t) async {
      final pending = Completer<void>();
      when(repo.subscriptionReminders).thenAnswer(
        (_) async => [
          for (var i = 1; i <= 2; i++)
            {
              'id': 'reminder-$i',
              'serviceId': 'netflix',
              'countryCode': 'NG',
              'dueAt': '2027-01-27T09:00:00Z',
            },
        ],
      );
      when(
        () => repo.cancelSubscriptionReminder('reminder-1'),
      ).thenAnswer((_) => pending.future);
      await mount(t, SubscriptionRemindersScreen(repository: repo));
      final buttons = find.byType(OutlinedButton);
      final first = t.widget<OutlinedButton>(buttons.at(0)).onPressed!;
      final second = t.widget<OutlinedButton>(buttons.at(1)).onPressed!;
      first();
      second();
      first();
      await t.pump();
      verify(() => repo.cancelSubscriptionReminder('reminder-1')).called(1);
      verifyNever(() => repo.cancelSubscriptionReminder('reminder-2'));
      expect(find.text('Cancelling reminder…'), findsOneWidget);
      pending.completeError(StateError('Controlled failure'));
      await t.pumpAndSettle();
      expect(find.text('Could not cancel reminder'), findsOneWidget);
      expect(find.text('Netflix'), findsNWidgets(2));
      expect(find.text('Cancel reminder'), findsNWidgets(2));
    },
  );
  for (final confirm in [false, true]) {
    testWidgets(
      'payment reminder ${confirm ? 'saves chosen time after confirmation' : 'can be cancelled before saving'}',
      (t) async {
        when(
          () => repo.remindService('order-1', any()),
        ).thenAnswer((_) async {});
        await mount(
          t,
          ServicePurchaseScreen(
            quote: samples.quote(),
            repository: repo,
            existingOrder: order(),
          ),
        );
        await t.ensureVisible(find.text('Set payment reminder'));
        await t.tap(find.text('Set payment reminder'));
        await t.pumpAndSettle();
        final tomorrow = DateTime.now().add(const Duration(days: 1));
        await t.tap(find.text('${tomorrow.day}').last);
        await t.pumpAndSettle();
        await t.tap(find.text('OK'));
        await t.pumpAndSettle();
        expect(find.byType(TimePickerDialog), findsOneWidget);
        await t.tap(find.text('OK'));
        await t.pumpAndSettle();
        verifyNever(() => repo.remindService(any(), any()));
        expect(
          find.textContaining('will not make, repeat or authorize'),
          findsOneWidget,
        );
        await t.tap(find.text(confirm ? 'Schedule' : 'Cancel'));
        await t.pumpAndSettle();
        if (confirm) {
          final due =
              verify(
                    () => repo.remindService('order-1', captureAny()),
                  ).captured.single
                  as DateTime;
          expect(due.hour, 9);
          expect(due.isAfter(DateTime.now()), isTrue);
          expect(
            find.textContaining('No payment is authorized.'),
            findsOneWidget,
          );
        } else {
          verifyNever(() => repo.remindService(any(), any()));
          expect(find.text('Set payment reminder'), findsOneWidget);
        }
        verifyNever(() => repo.purchaseService(any(), any(), any()));
        verifyNever(() => repo.serviceProof(any(), any()));
      },
    );
  }
}

import 'dart:convert';

import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/chats/data/chat_models.dart';
import 'package:bonde/features/chats/data/chats_repository.dart';
import 'package:bonde/features/chats/presentation/ai_account_scope.dart';
import 'package:bonde/features/chats/presentation/merchant_browser_screen.dart';
import 'package:bonde/features/chats/presentation/service_orders_screen.dart';
import 'package:bonde/features/chats/presentation/subscription_reminders_screen.dart';
import 'package:bonde/features/chats/presentation/widgets/chat_subscription_card.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/passcode_entry_fakes.dart';

class _Repository extends Mock implements ChatsRepository {}

class _ApiClient extends Mock implements ApiClient {}

const expectedServices = <String, List<String>>{
  'microsoft-365': [
    'Microsoft 365',
    'https://www.microsoft.com/microsoft-365',
    'https://account.microsoft.com/services',
  ],
  'canva-pro': [
    'Canva Pro',
    'https://www.canva.com/pricing/',
    'https://www.canva.com/',
  ],
  'adobe-creative-cloud': [
    'Adobe Creative Cloud',
    'https://www.adobe.com/creativecloud/plans.html',
    'https://account.adobe.com/plans',
  ],
  'netflix': [
    'Netflix',
    'https://www.netflix.com/signup',
    'https://www.netflix.com/YourAccount',
  ],
  'spotify': [
    'Spotify Premium',
    'https://www.spotify.com/premium/',
    'https://www.spotify.com/account/',
  ],
  'youtube-premium': [
    'YouTube Premium',
    'https://www.youtube.com/premium',
    'https://www.youtube.com/paid_memberships',
  ],
  'apple-music': [
    'Apple Music',
    'https://music.apple.com/',
    'https://music.apple.com/',
  ],
  'prime-video': [
    'Prime Video',
    'https://www.primevideo.com/',
    'https://www.primevideo.com/settings',
  ],
  'google-one': [
    'Google One',
    'https://one.google.com/about/plans',
    'https://one.google.com/settings',
  ],
};

class _Routes extends NavigatorObserver {
  final pushed = <Route<dynamic>>[];
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pushed.add(route);
  }
}

Map<String, dynamic> subscription({
  String service = 'netflix',
  String intent = 'NEW',
}) => {
  'id': 'subscription-1',
  'serviceId': service,
  'countryCode': 'NG',
  'intent': intent,
  'checkoutUrl': expectedServices[service]![intent == 'NEW' ? 1 : 2],
  'activationStatus': 'UNVERIFIED',
  'priceStatus': 'CHECK_AT_CHECKOUT',
};

ChatMessage message(Map<String, dynamic> card, {String role = 'ASSISTANT'}) =>
    ChatMessage.fromJson({
      'id': 'message-1',
      'role': role,
      'createdAt': '2026-11-14T12:00:00Z',
      'content': jsonEncode({
        'version': 1,
        'text': 'Review your subscription',
        'items': <dynamic>[],
        'subscriptions': [card],
      }),
    });

void main() {
  late EntrySession aiSession;
  setUp(() => aiSession = EntrySession(unlocked: true));
  tearDown(() async => aiSession.close());
  setUpAll(() => registerFallbackValue(DateTime(2026)));
  testWidgets('purchase history refresh completes without a state error', (
    tester,
  ) async {
    final repo = _Repository();
    when(repo.serviceOrders).thenAnswer((_) async => []);
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => BlocProvider<SessionCubit>.value(
          value: aiSession.cubit,
          child: child!,
        ),
        home: ServiceOrdersScreen(repository: repo),
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, 400));
    await tester.pumpAndSettle();
    verify(repo.serviceOrders).called(2);
    expect(tester.takeException(), isNull);
    expect(find.text('No bill purchases yet.'), findsOneWidget);
  });
  testWidgets(
    'reminder requires explicit confirmation and saves the chosen time',
    (tester) async {
      final repo = _Repository();
      when(
        () => repo.scheduleSubscriptionReminder(
          'message-1',
          'subscription-1',
          any(),
        ),
      ).thenAnswer((_) async {});
      await tester.pumpWidget(
        MaterialApp(
          builder: (_, child) => BlocProvider<SessionCubit>.value(
            value: aiSession.cubit,
            child: child!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              child: ChatSubscriptionCard(
                subscription: ChatSubscription.fromJson(subscription()),
                messageId: 'message-1',
                repository: repo,
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Set renewal reminder'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.byType(TimePickerDialog), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      verifyNever(() => repo.scheduleSubscriptionReminder(any(), any(), any()));
      expect(
        find.textContaining('will not renew, charge or cancel'),
        findsOneWidget,
      );
      await tester.tap(find.text('Schedule'));
      await tester.pumpAndSettle();
      final captured =
          verify(
                () => repo.scheduleSubscriptionReminder(
                  'message-1',
                  'subscription-1',
                  captureAny(),
                ),
              ).captured.single
              as DateTime;
      expect(captured.isAfter(DateTime.now()), isTrue);
      expect(captured.hour, 9);
      expect(find.textContaining('Reminder scheduled for'), findsOneWidget);

      final api = _ApiClient();
      when(
        () => api.delete<dynamic>('/subscription-reminders/reminder-1'),
      ).thenAnswer(
        (_) async => Response<dynamic>(
          data: {'cancelled': true},
          requestOptions: RequestOptions(
            path: '/subscription-reminders/reminder-1',
          ),
          statusCode: 200,
        ),
      );
      await ChatsRepository(api).cancelSubscriptionReminder('reminder-1');
      await tester.pumpAndSettle();

      expect(find.textContaining('Reminder scheduled for'), findsNothing);
    },
  );
  for (final service in expectedServices.keys) {
    for (final intent in ['NEW', 'RENEW']) {
      test(
        'historical $service $intent messages preserve assistance without product prices',
        () {
          final parsed = message(
            subscription(service: service, intent: intent),
          );
          expect(parsed.subscriptions.single.serviceId, service);
          expect(parsed.subscriptions.single.intent, intent);
          expect(
            parsed.subscriptions.single.name,
            expectedServices[service]![0],
          );
          expect(
            parsed.subscriptions.single.checkoutUrl,
            expectedServices[service]![intent == 'NEW' ? 1 : 2],
          );
          expect(parsed.items, isEmpty);
          expect(
            parsed.withDecision('unrelated', 'DECLINED').subscriptions,
            hasLength(1),
          );
        },
      );
    }
  }
  test('user messages cannot create subscription cards', () {
    expect(message(subscription(), role: 'USER').subscriptions, isEmpty);
  });
  test('rejects forged destinations and activation claims', () {
    for (final change in [
      {'checkoutUrl': 'https://netflix.com.evil.test/signup'},
      {'checkoutUrl': 'javascript:alert(1)'},
      {'activationStatus': 'ACTIVE'},
      {'serviceId': 'unknown'},
    ]) {
      final parsed = message({...subscription(), ...change});
      expect(parsed.subscriptions, isEmpty);
      expect(parsed.text, contains('could not be displayed'));
    }
  });
  for (final service in expectedServices.keys) {
    for (final intent in ['NEW', 'RENEW']) {
      testWidgets('$service $intent opens its own official page inside Bonde', (
        tester,
      ) async {
        final routes = _Routes();
        await tester.pumpWidget(
          MaterialApp(
            builder: (_, child) => BlocProvider<SessionCubit>.value(
              value: aiSession.cubit,
              child: child!,
            ),
            navigatorObservers: [routes],
            home: Scaffold(
              body: SingleChildScrollView(
                child: ChatSubscriptionCard(
                  subscription: ChatSubscription.fromJson(
                    subscription(service: service, intent: intent),
                  ),
                  messageId: 'message-1',
                  repository: _Repository(),
                ),
              ),
            ),
          ),
        );
        final action = find.text(
          'Continue to ${expectedServices[service]![0]}',
        );
        await tester.ensureVisible(action);
        await tester.tap(action);
        final route = routes.pushed.last as MaterialPageRoute;
        expect(route.settings.name, '/merchant/subscription');
        expect(
          route.settings.arguments,
          expectedServices[service]![intent == 'NEW' ? 1 : 2],
        );
        final scope =
            route.builder(tester.element(find.byType(ChatSubscriptionCard)))
                as AiAccountScope;
        final destination = scope.child as MerchantBrowserScreen;
        expect(destination.merchant, expectedServices[service]![0]);
        expect(destination.url, route.settings.arguments);
      });
    }
    testWidgets(
      '$service card shows official checkout and user-controlled reminder actions',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            builder: (_, child) => BlocProvider<SessionCubit>.value(
              value: aiSession.cubit,
              child: child!,
            ),
            home: Scaffold(
              body: SingleChildScrollView(
                child: ChatSubscriptionCard(
                  subscription: ChatSubscription.fromJson(
                    subscription(service: service),
                  ),
                  messageId: 'message-1',
                  repository: _Repository(),
                ),
              ),
            ),
          ),
        );
        expect(find.text('Account billing country: NG'), findsOneWidget);
        expect(
          find.text('Checkout assistance · Activation not verified'),
          findsOneWidget,
        );
        expect(
          find.text('Continue to ${expectedServices[service]![0]}'),
          findsOneWidget,
        );
        expect(find.text('Set renewal reminder'), findsOneWidget);
        expect(
          find.textContaining('Confirm the current price'),
          findsOneWidget,
        );
        if (service == 'google-one' || service == 'youtube-premium') {
          expect(
            find.textContaining('Google sign-in may be unavailable'),
            findsOneWidget,
          );
        }
        if (service == 'apple-music') {
          expect(
            find.textContaining('Account → Settings → Subscriptions'),
            findsOneWidget,
          );
        }
        await tester.ensureVisible(find.text('Set renewal reminder'));
        await tester.tap(find.text('Set renewal reminder'));
        await tester.pumpAndSettle();
        expect(find.byType(DatePickerDialog), findsOneWidget);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(find.byType(DatePickerDialog), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }
  for (final service in expectedServices.keys) {
    testWidgets(
      'scheduled $service reminders can be managed without AI credits',
      (tester) async {
        final repo = _Repository();
        var cancelled = false;
        when(repo.subscriptionReminders).thenAnswer(
          (_) async => cancelled
              ? []
              : [
                  {
                    'id': 'reminder-1',
                    'serviceId': service,
                    'countryCode': 'NG',
                    'dueAt': '2026-12-14T09:00:00Z',
                  },
                ],
        );
        when(() => repo.cancelSubscriptionReminder('reminder-1')).thenAnswer((
          _,
        ) async {
          cancelled = true;
        });
        await tester.pumpWidget(
          MaterialApp(
            builder: (_, child) => BlocProvider<SessionCubit>.value(
              value: aiSession.cubit,
              child: child!,
            ),
            home: SubscriptionRemindersScreen(repository: repo),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(expectedServices[service]![0]), findsOneWidget);
        await tester.tap(find.text('Cancel reminder'));
        await tester.pumpAndSettle();
        verify(() => repo.cancelSubscriptionReminder('reminder-1')).called(1);
        verifyNever(repo.credits);
        expect(
          find.text('No scheduled subscription reminders.'),
          findsOneWidget,
        );
        expect(
          find.text('Could not cancel the reminder. Please retry.'),
          findsNothing,
        );
      },
    );
  }
}

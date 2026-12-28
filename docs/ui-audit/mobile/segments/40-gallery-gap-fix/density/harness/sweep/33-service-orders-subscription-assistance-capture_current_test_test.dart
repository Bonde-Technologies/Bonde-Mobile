import '../../../../39-consolidated-final-mobile-fix/harness/sweep/capture_fonts.dart';
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/chats/data/chat_models.dart';
import 'package:bonde/features/chats/data/chats_repository.dart';
import 'package:bonde/features/chats/presentation/service_orders_screen.dart';
import 'package:bonde/features/chats/presentation/service_purchase_screen.dart';
import 'package:bonde/features/chats/presentation/subscription_reminders_screen.dart';
import 'package:bonde/features/chats/presentation/widgets/chat_subscription_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../../../../test/helpers/passcode_entry_fakes.dart';
import '../../../../32-standalone-frame-reconciliation/harness/captures_test.dart'
    as c;

class Repo extends Mock implements ChatsRepository {}

const phase = String.fromEnvironment('PHASE', defaultValue: 'before');
const out =
    'docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/33-service-orders-subscription-assistance/$phase';
Map<String, dynamic> sampleQuote() => {
  'id': 'quote-1',
  'name': 'Ikeja prepaid electricity',
  'beneficiary': '1234567890',
  'beneficiaryName': 'Verified customer',
  'phone': '08000000003',
  'amount': '1000.00',
  'fee': '25.00',
  'total': '1025.00',
  'expiresAt': '2030-01-02T09:00:00Z',
};
Map<String, dynamic> sampleOrder(String status) => {
  'id': 'order-1',
  'status': status,
  'quote': sampleQuote(),
  'createdAt': '2026-12-27T09:30:00Z',
  'confirmedAt': status == 'PENDING' ? null : '2026-12-27T09:32:00Z',
  'providerTransactionId': status == 'SUCCEEDED'
      ? 'provider-receipt-1234567890'
      : null,
  'rechargeToken': status == 'SUCCEEDED' ? '1234-5678-9012-3456' : null,
};
Future<void> snap(WidgetTester t, GlobalKey key, String name) async {
  await t.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 40));
  });
  await t.pump();
  await t.runAsync(() async {
    final im =
        await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary)
            .toImage(pixelRatio: 1);
    final data = await im.toByteData(format: ui.ImageByteFormat.png);
    File('$out/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    im.dispose();
  });
  expect(t.takeException(), isNull);
}

void main() { setUpAll(loadFallbackFont);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/33-service-orders-subscription-assistance/after').createSync(recursive:true);
  WidgetController.hitTestWarningShouldBeFatal = true;
  for (final cfg in c.configs) {
    group(cfg.name, () {
      late EntrySession session;
      late Repo repo;
      setUp(() {
        session = EntrySession(unlocked: true);
        repo = Repo();
        when(repo.subscriptionReminders).thenAnswer(
          (_) async => [
            {
              'id': 'reminder-1',
              'serviceId': 'adobe-creative-cloud',
              'countryCode': 'NG',
              'dueAt': '2027-01-27T09:00:00Z',
            },
            {
              'id': 'reminder-2',
              'serviceId': 'netflix',
              'countryCode': 'NG',
              'dueAt': '2027-01-28T10:30:00Z',
            },
          ],
        );
        when(repo.serviceOrders).thenAnswer(
          (_) async => [
            sampleOrder('SUCCEEDED'),
            {...sampleOrder('PENDING'), 'id': 'order-2'},
          ],
        );
        when(() => repo.serviceOrder(any())).thenAnswer(
          (inv) async => {
            ...sampleOrder('PENDING'),
            'id': inv.positionalArguments.first,
          },
        );
      });
      tearDown(() async {
        await session.close();
      });
      Future<void> capture(
        WidgetTester t,
        Widget child,
        String scene, {
        bool loading = false,
        bool lower = true,
      }) async {
        await c.setupCapture(t, cfg);
        final key = GlobalKey();
        await t.pumpWidget(
          RepaintBoundary(
            key: key,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: BondeTheme.dark(),
              builder: (_, child) => BlocProvider<SessionCubit>.value(
                value: session.cubit,
                child: child!,
              ),
              home: child,
            ),
          ),
        );
        if (loading) {
          await t.pump(const Duration(milliseconds: 200));
        } else {
          await t.pumpAndSettle();
        }
        await snap(t, key, '${cfg.name}-$scene-top');
        if (lower) {
          final scroll = find.byType(SingleChildScrollView);
          final list = find.byType(ListView);
          // Reach the actual bottom, including long receipts at200% text.
          final surface = scroll.evaluate().isNotEmpty
              ? scroll.first
              : list.first;
          for (var pass = 0; pass < 3; pass++) {
            await t.drag(surface, const Offset(0, -2000));
            await t.pumpAndSettle();
          }
          if (phase == 'after') {
            final label = scene == 'bill-review'
                ? 'Approve and pay'
                : scene == 'receipt-succeeded'
                ? 'Set payment reminder'
                : (scene == 'receipt-pending' || scene == 'order-link')
                ? 'Refresh status'
                : scene.startsWith('assistance-')
                ? 'Manage reminders'
                : null;
            if (label != null)
              expect(find.text(label).hitTestable(), findsOneWidget);
          }
          await snap(t, key, '${cfg.name}-$scene-lower');
        }
        await t.pumpWidget(const SizedBox());
        await t.pump();
      }

      testWidgets(
        'purchase history',
        (t) async =>
            capture(t, ServiceOrdersScreen(repository: repo), 'history'),
      );
      testWidgets(
        'selected order link',
        (t) async => capture(
          t,
          ServiceOrdersScreen(repository: repo, orderId: 'order-1'),
          'order-link',
        ),
      );
      for (final status in ['PENDING', 'SUCCEEDED', 'FAILED']) {
        testWidgets(
          'service receipt $status',
          (t) async => capture(
            t,
            ServicePurchaseScreen(
              quote: sampleQuote(),
              repository: repo,
              existingOrder: sampleOrder(status),
            ),
            'receipt-${status.toLowerCase()}',
          ),
        );
      }
      testWidgets(
        'bill approval review',
        (t) async => capture(
          t,
          ServicePurchaseScreen(quote: sampleQuote(), repository: repo),
          'bill-review',
        ),
      );
      for (final intent in ['NEW', 'RENEW']) {
        testWidgets(
          'subscription assistance $intent',
          (t) async => capture(
            t,
            Scaffold(
              appBar: AppBar(title: const Text('Bonde AI')),
              body: SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: ChatSubscriptionCard(
                    subscription: ChatSubscription(
                      id: 'subscription-1',
                      serviceId: intent == 'NEW'
                          ? 'adobe-creative-cloud'
                          : 'google-one',
                      countryCode: 'NG',
                      intent: intent,
                    ),
                    messageId: 'message-1',
                    repository: repo,
                  ),
                ),
              ),
            ),
            'assistance-${intent.toLowerCase()}',
          ),
        );
      }
      testWidgets(
        'scheduled reminders',
        (t) async => capture(
          t,
          SubscriptionRemindersScreen(repository: repo),
          'reminders',
        ),
      );
      if (cfg.name == '390' || cfg.name == '320200') {
        for (final state in ['loading', 'error', 'empty']) {
          testWidgets('orders $state', (t) async {
            when(repo.serviceOrders).thenAnswer(
              (_) => state == 'loading'
                  ? Completer<List<Map<String, dynamic>>>().future
                  : state == 'error'
                  ? Future.error(StateError('Controlled outage'))
                  : Future.value([]),
            );
            await capture(
              t,
              ServiceOrdersScreen(repository: repo),
              'orders-$state',
              loading: state == 'loading',
              lower: false,
            );
          });
          testWidgets('reminders $state', (t) async {
            when(repo.subscriptionReminders).thenAnswer(
              (_) => state == 'loading'
                  ? Completer<List<Map<String, dynamic>>>().future
                  : state == 'error'
                  ? Future.error(StateError('Controlled outage'))
                  : Future.value([]),
            );
            await capture(
              t,
              SubscriptionRemindersScreen(repository: repo),
              'reminders-$state',
              loading: state == 'loading',
              lower: false,
            );
          });
        }
      }
    });
  }
}

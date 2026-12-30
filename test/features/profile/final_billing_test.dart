import 'dart:async';
import 'package:bonde/core/services/profile_preferences.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/features/profile/presentation/billing_screens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import '../../helpers/billing_fixtures.dart';

void main() {
  late BillingFixture f;
  setUp(() async {
    f = BillingFixture();
    await f.setup();
  });
  tearDown(() async => f.dispose());
  testWidgets('manual renewal opens guidance without cancellation command', (
    t,
  ) async {
    f.summary['renewalMethod'] = 'EXTERNAL_MANUAL';
    await f.mount(t, const BillingScreen());
    await billingReveal(t, 'Manual renewal');
    await t.tap(find.text('Manual renewal'));
    await t.pumpAndSettle();
    expect(find.text('Bank-transfer payments'), findsOneWidget);
    expect(f.cancels, 0);
  });
  testWidgets(
    'cancel race retains authoritative success and purchase identity',
    (t) async {
      await f.rememberOrder();
      f.cancelStatus = 'SUCCESS';
      await f.mount(t, const PurchaseScreen(productId: 'pack-20'));
      await billingReveal(t, 'Cancel pending purchase');
      await t.tap(find.text('Cancel pending purchase'));
      await t.pumpAndSettle();
      expect(find.text('Purchase successful'), findsOneWidget);
      expect(find.text('Purchase ID'), findsOneWidget);
      expect(find.text('Transaction ID'), findsNothing);
      expect(
        (ProfilePreferences.instance.value['purchase.pack-20'] as Map)['id'],
        'order-1',
      );
      expect(f.cancels, 1);
    },
  );
  testWidgets('unknown cancellation retains order until explicit status read', (
    t,
  ) async {
    await f.rememberOrder();
    f.failCancel = true;
    await f.mount(t, const PurchaseScreen(productId: 'pack-20'));
    await billingReveal(t, 'Cancel pending purchase');
    await t.tap(find.text('Cancel pending purchase'));
    await t.pumpAndSettle();
    expect(
      find.textContaining('Cancellation could not be confirmed'),
      findsOneWidget,
    );
    expect(
      (ProfilePreferences.instance.value['purchase.pack-20'] as Map)['id'],
      'order-1',
    );
    await billingReveal(t, 'Check payment status');
    await t.tap(find.text('Check payment status'));
    await t.pumpAndSettle();
    expect(
      find.textContaining('Cancellation could not be confirmed'),
      findsNothing,
    );
    expect(f.cancels, 1);
  });
  testWidgets(
    'confirmed cancellation clears ID and creates a fresh explicit intent',
    (t) async {
      await f.rememberOrder();
      await f.mount(t, const PurchaseScreen(productId: 'pack-20'));
      await billingReveal(t, 'Cancel pending purchase');
      await t.tap(find.text('Cancel pending purchase'));
      await t.pumpAndSettle();
      final saved =
          ProfilePreferences.instance.value['purchase.pack-20'] as Map;
      expect(saved['id'], isNull);
      expect(saved['key'], isNot('synthetic-stable-identity'));
    },
  );
  testWidgets('pending cancellation disables duplicate controls', (t) async {
    await f.rememberOrder();
    f.cancelGate = Completer<void>();
    await f.mount(t, const PurchaseScreen(productId: 'pack-20'));
    await billingReveal(t, 'Cancel pending purchase');
    await t.tap(find.text('Cancel pending purchase'));
    await t.pump();
    final cancel = find.byWidgetPredicate(
      (w) => w is BondeButton && w.label == 'Cancel pending purchase',
    );
    expect(t.widget<BondeButton>(cancel).onPressed, isNull);
    expect(f.cancels, 1);
    f.cancelGate!.complete();
    await t.pumpAndSettle();
  });
  testWidgets(
    'selected packs expose checked semantics and empty catalogue guidance',
    (t) async {
      await f.mount(t, const CreditPacksScreen());
      await t.tap(find.text('10 credits'));
      await t.pumpAndSettle();
      expect(
        find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.checked == true,
        ),
        findsOneWidget,
      );
      await t.pumpWidget(const SizedBox());
      f.catalog['packs'] = <Map<String, dynamic>>[];
      await f.mount(t, const CreditPacksScreen());
      expect(find.textContaining('No credit packs'), findsOneWidget);
      final button = find.byWidgetPredicate(
        (w) => w is BondeButton && w.label == 'Continue',
      );
      expect(t.widget<BondeButton>(button).onPressed, isNull);
    },
  );
  testWidgets('changed payment method clears verified cancelled order', (
    t,
  ) async {
    await f.rememberOrder();
    await f.mount(t, const PurchaseScreen(productId: 'pack-20'));
    await billingReveal(t, 'Change');
    await t.tap(find.text('Change'));
    await t.pumpAndSettle();
    expect(
      (ProfilePreferences.instance.value['purchase.pack-20'] as Map)['id'],
      isNull,
    );
    expect(f.cancels, 1);
    verifyNever(
      () => f.api.post<dynamic>('/billing/orders', data: any(named: 'data')),
    );
  });
  testWidgets('billing summary refreshes after an owned child return', (
    t,
  ) async {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const BillingScreen()),
        GoRoute(
          path: '/app/profile/credits',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () {
                f.summary['billingEmail'] = 'updated@example.test';
                context.pop();
              },
              child: const Text('Finish synthetic child'),
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await f.mount(t, MaterialApp.router(routerConfig: router));
    final reads = f.reads;
    await billingReveal(t, 'Manage AI credits');
    await t.tap(find.text('Manage AI credits'));
    await t.pumpAndSettle();
    await t.tap(find.text('Finish synthetic child'));
    await t.pumpAndSettle();
    expect(f.reads, greaterThan(reads));
    expect(find.text('updated@example.test'), findsOneWidget);
  });
  testWidgets('removed pack selection cannot continue after refreshed return', (
    t,
  ) async {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const CreditPacksScreen()),
        GoRoute(
          path: '/app/profile/purchase/starter-10',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () {
                f.catalog['packs'] = <Map<String, dynamic>>[];
                context.pop();
              },
              child: const Text('Refresh catalogue'),
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await f.mount(t, MaterialApp.router(routerConfig: router));
    await t.tap(find.text('10 credits'));
    await t.pumpAndSettle();
    await t.tap(find.text('Continue'));
    await t.pumpAndSettle();
    await t.tap(find.text('Refresh catalogue'));
    await t.pumpAndSettle();
    expect(find.textContaining('No credit packs'), findsOneWidget);
    final button = find.byWidgetPredicate(
      (w) => w is BondeButton && w.label == 'Continue',
    );
    expect(t.widget<BondeButton>(button).onPressed, isNull);
  });
  testWidgets('billing history retains a completed cancellation race', (
    t,
  ) async {
    f.cancelStatus = 'SUCCESS';
    await f.mount(t, const BillingHistoryScreen());
    await t.tap(find.text('AI credits'));
    await t.pumpAndSettle();
    await billingReveal(t, 'Cancel pending purchase');
    await t.tap(find.text('Cancel pending purchase'));
    await t.pumpAndSettle();
    await billingReveal(t, 'Cancel purchase');
    await t.tap(find.text('Cancel purchase'));
    await t.pumpAndSettle();
    expect(find.text('SUCCESS'), findsOneWidget);
    expect(f.cancels, 1);
    expect(find.text('Cancel pending purchase'), findsNothing);
  });
  testWidgets('uncertain subscription cancellation requires a status read', (
    t,
  ) async {
    f.failCancel = true;
    await f.mount(t, const BillingScreen());
    await billingReveal(t, 'Cancel subscription');
    await t.tap(find.text('Cancel subscription'));
    await t.pumpAndSettle();
    await t.tap(find.text('Cancel subscription').last);
    await t.pumpAndSettle();
    expect(
      find.textContaining('The cancellation result could not be confirmed'),
      findsOneWidget,
    );
    await billingReveal(t, 'Check subscription status');
    await t.tap(find.text('Check subscription status'));
    await t.pumpAndSettle();
    expect(f.cancels, 1);
    expect(
      find.textContaining('The cancellation result could not be confirmed'),
      findsNothing,
    );
  });
  testWidgets(
    'manual guidance remains available after a legacy cancellation flag',
    (t) async {
      f.summary['renewalMethod'] = 'EXTERNAL_MANUAL';
      f.summary['cancelAtPeriodEnd'] = true;
      await f.mount(t, const BillingScreen());
      await billingReveal(t, 'Manual renewal');
      await t.tap(find.text('Manual renewal'));
      await t.pumpAndSettle();
      expect(find.text('Bank-transfer payments'), findsOneWidget);
      expect(f.cancels, 0);
    },
  );
  for (final method in [
    ('CARD', 'Bonde card'),
    ('BANK_TRANSFER', 'Bank transfer'),
    ('OTHER', 'Unavailable'),
  ]) {
    testWidgets(
      'history labels ${method.$1} without guessing another payment method',
      (t) async {
        f.order['paymentMethod'] = method.$1;
        await f.mount(t, const BillingHistoryScreen());
        await t.tap(find.text('AI credits'));
        await t.pumpAndSettle();
        expect(find.text(method.$2), findsOneWidget);
      },
    );
  }
  testWidgets(
    'retained unsupported card is labelled accurately and cannot pay',
    (t) async {
      f.order['paymentMethod'] = 'CARD';
      await f.rememberOrder();
      await f.mount(t, const PurchaseScreen(productId: 'pack-20'));
      expect(find.text('Bonde card'), findsNWidgets(2));
      expect(find.text('Bank transfer'), findsNothing);
      final pay = find.byWidgetPredicate(
        (w) => w is BondeButton && w.label == 'Pay ₦2,000.00',
      );
      expect(t.widget<BondeButton>(pay).onPressed, isNull);
      verifyNever(
        () => f.api.post<dynamic>('/billing/orders', data: any(named: 'data')),
      );
    },
  );
}

import 'dart:async';
import 'package:bonde/features/approvals/presentation/approval_action_owner.dart';
import 'package:bonde/features/profile/presentation/hosted_checkout_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';
import '../../helpers/billing_fixtures.dart';
import '../../helpers/checkout_webview_fixture.dart';

void main() {
  late BillingFixture f;
  late CheckoutWebView platform;
  setUp(() async {
    f = BillingFixture();
    await f.setup();
    platform = CheckoutWebView();
    WebViewPlatform.instance = platform;
  });
  tearDown(() async => f.dispose());
  const screen = HostedCheckoutScreen(
    checkout: checkoutData,
    returnHost: 'api.example.test',
  );
  testWidgets('platform setup failure offers return to purchase', (t) async {
    platform.failSetup = true;
    await f.mount(t, screen);
    expect(find.textContaining('Checkout could not load'), findsOneWidget);
    expect(find.text('Return to purchase'), findsOneWidget);
    expect(
      platform.urls.where((u) => u.host == 'checkout.flutterwave.com'),
      isEmpty,
    );
  });
  testWidgets(
    'uncompleted setup times out and late completion cannot load checkout',
    (t) async {
      platform.setupGate = Completer<void>();
      // Progress is indeterminate, so avoid pumpAndSettle while setup is held.
      await f.mount(t, screen, settle: false);
      await t.pump();
      await t.pump(const Duration(seconds: 31));
      platform.setupGate!.complete();
      await t.pump();
      await t.pumpAndSettle();
      expect(find.text('Return to purchase'), findsOneWidget);
      expect(
        platform.urls.where((u) => u.host == 'checkout.flutterwave.com'),
        isEmpty,
      );
    },
  );
  testWidgets('background conceals provider and cannot revive checkout', (
    t,
  ) async {
    await f.mount(t, screen);
    expect(
      platform.urls.any((u) => u.host == 'checkout.flutterwave.com'),
      true,
    );
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await t.pump();
    expect(platform.wipes, greaterThan(0));
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(find.textContaining('Checkout was interrupted'), findsOneWidget);
  });
  testWidgets('captured opening lease rejects account revision before mount', (
    t,
  ) async {
    late ApprovalSessionLease lease;
    await f.mount(
      t,
      Builder(
        builder: (context) {
          lease = ApprovalSessionLease(context);
          return const Text('Purchase');
        },
      ),
    );
    f.owner.revision++;
    await f.mount(
      t,
      HostedCheckoutScreen(
        checkout: checkoutData,
        returnHost: 'api.example.test',
        openingLease: lease,
      ),
    );
    expect(platform.creations, 0);
    expect(find.textContaining('Checkout was interrupted'), findsOneWidget);
  });
  testWidgets('explicit port return and unrelated destinations are blocked', (
    t,
  ) async {
    await f.mount(t, screen);
    for (final url in [
      'https://api.example.test:8443/api/billing/checkout/return',
      'http://api.example.test/api/billing/checkout/return',
      'https://elsewhere.example.test/payment',
    ]) {
      expect(
        await platform.navigation.request!(
          NavigationRequest(url: url, isMainFrame: true),
        ),
        NavigationDecision.prevent,
      );
      expect(find.byType(HostedCheckoutScreen), findsOneWidget);
    }
  });
  testWidgets('covering and uncovering checkout does not revive the provider', (
    t,
  ) async {
    await f.mount(t, screen);
    final navigator = t.state<NavigatorState>(find.byType(Navigator).first);
    unawaited(
      navigator.push<void>(
        MaterialPageRoute(builder: (_) => const Scaffold(body: Text('Cover'))),
      ),
    );
    await t.pumpAndSettle();
    navigator.pop();
    await t.pumpAndSettle();
    expect(find.textContaining('Checkout was interrupted'), findsOneWidget);
    expect(platform.wipes, greaterThan(0));
  });
  testWidgets(
    'page load without a finished callback reaches bounded recovery',
    (t) async {
      platform.autoFinish = false;
      await f.mount(t, screen, settle: false);
      await t.pump();
      await t.pump(const Duration(seconds: 31));
      await t.pumpAndSettle();
      expect(find.text('Return to purchase'), findsOneWidget);
      expect(platform.wipes, greaterThan(0));
    },
  );
  testWidgets('failed navigation presents persistent recovery', (t) async {
    platform.failLoad = true;
    await f.mount(t, screen);
    expect(find.textContaining('Checkout could not load'), findsOneWidget);
    expect(find.text('Return to purchase'), findsOneWidget);
  });
}

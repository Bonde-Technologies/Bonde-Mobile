import 'dart:io';
import 'dart:ui' as ui;
import 'package:bonde/core/config/app_config.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/services/profile_preferences.dart';
import 'package:bonde/features/profile/presentation/billing_screens.dart';
import 'package:bonde/features/profile/presentation/hosted_checkout_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';
import '../../../../../../../test/helpers/billing_fixtures.dart';
import '../../../../../../../test/helpers/checkout_webview_fixture.dart';
import '../../../32-standalone-frame-reconciliation/harness/captures_test.dart'
    as matrix;

const out = 'docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/checkout';
Future<void> snap(WidgetTester t, GlobalKey key, String name) async {
  await t.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 40));
    final im =
        await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary)
            .toImage(pixelRatio: 1);
    final bytes = await im.toByteData(format: ui.ImageByteFormat.png);
    File('$out/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    im.dispose();
  });
  expect(t.takeException(), isNull);
}

void main() {
  Directory(out).createSync(recursive: true);
  for (final cfg in matrix.configs) {
    testWidgets(
      '${cfg.name}: actual purchase -> checkout error -> same pending order',
      (t) async {
        final f = BillingFixture();
        await f.setup();
        addTearDown(f.dispose);
        await matrix.setupCapture(t, cfg);
        final platform = CheckoutWebView()..failSetup = true;
        WebViewPlatform.instance = platform;
        getIt.registerSingleton<AppConfig>(
          const AppConfig(
            apiBaseUrl: 'https://api.example.test/api',
            supabaseUrl: '',
            socketUrl: '',
            flavor: AppFlavor.dev,
            appName: 'Bonde',
          ),
        );
        f.order['paymentMethod'] = 'BANK_TRANSFER';
        await f.rememberOrder();
        when(
          () => f.api.post<dynamic>(
            '/billing/orders/order-1/confirm',
            data: any(named: 'data'),
          ),
        ).thenAnswer(
          (_) async => f.response({...f.order, 'checkout': checkoutData}),
        );
        final key = GlobalKey();
        await f.mount(
          t,
          const PurchaseScreen(productId: 'pack-50'),
          size: cfg.size,
          rootKey: key,
        );
        await billingReveal(t, 'Resume checkout');
        await t.tap(find.text('Resume checkout'));
        await t.pumpAndSettle();
        for (final digit in ['1', '2', '3', '4']) {
          await t.ensureVisible(find.text(digit).last);
          await t.tap(find.text(digit).last);
          await t.pumpAndSettle();
        }
        expect(find.byType(HostedCheckoutScreen), findsOneWidget);
        expect(
          Navigator.canPop(t.element(find.byType(HostedCheckoutScreen))),
          true,
        );
        expect(find.textContaining('Checkout could not load'), findsOneWidget);
        await snap(t, key, '${cfg.name}-error');
        await t.ensureVisible(find.text('Return to purchase'));
        await t.tap(find.text('Return to purchase'));
        await t.pumpAndSettle();
        expect(find.byType(HostedCheckoutScreen), findsNothing);
        expect(find.byType(PurchaseScreen), findsOneWidget);
        verify(
          () => f.api.post<dynamic>(
            '/billing/orders/order-1/reconcile',
            data: <String, dynamic>{},
          ),
        ).called(1);
        final saved =
            ProfilePreferences.instance.value['purchase.pack-50'] as Map;
        expect(saved['id'], 'order-1');
        expect(saved['key'], 'synthetic-stable-identity');
        expect(find.textContaining('successful'), findsNothing);
        await snap(t, key, '${cfg.name}-returned');
      },
    );
  }
}

import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bonde/core/theme/app_theme.dart' as current_theme;
import 'package:bonde/features/profile/presentation/billing_screens.dart'
    as current;
import 'package:bonde/features/profile/presentation/hosted_checkout_screen.dart'
    as checkout;
import '../../../../../../../test/helpers/billing_fixtures.dart' as fixture;
import '../../../39-consolidated-final-mobile-fix/before-widgets/billing_screens.dart' as before;
import '../../../39-consolidated-final-mobile-fix/before-widgets/hosted_checkout_screen.dart' as old_checkout;
import 'package:bonde/core/theme/app_theme.dart' as old_theme;
import '../../../32-standalone-frame-reconciliation/harness/captures_test.dart'
    as matrix;

// Current-only capture. Baseline images are retained from commit 9426d4f2.
const baseline = false;
const root = 'docs/ui-audit/mobile/segments/40-gallery-gap-fix/density';
Future<void> snap(WidgetTester t, GlobalKey key, String name) async {
  await t.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 35));
  });
  await t.pump();
  await t.runAsync(() async {
    final im =
        await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary)
            .toImage(pixelRatio: 1);
    final bytes = await im.toByteData(format: ui.ImageByteFormat.png);
    final path = '$root/billing/${baseline ? 'before' : 'after'}/$name.png';
    File(path).parent.createSync(recursive: true);
    File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
    im.dispose();
  });
  expect(t.takeException(), isNull);
}

void main() {
  WidgetController.hitTestWarningShouldBeFatal = true;
  for (final cfg in matrix.configs) {
    for (final scene in [
      'packs',
      'packs-empty',
      'manual-renewal',
      'cancel-race',
      'cancel-unknown',
      'history-detail',
      'credits',
      'checkout-error',
    ]) {
      testWidgets('${cfg.name} $scene', (t) async {
        final f = fixture.BillingFixture();
        await f.setup();
        addTearDown(f.dispose);
        await matrix.setupCapture(t, cfg);
        if (scene == 'manual-renewal')
          f.summary['renewalMethod'] = 'EXTERNAL_MANUAL';
        if (scene == 'packs-empty')
          f.catalog['packs'] = <Map<String, dynamic>>[];
        if (scene.startsWith('cancel-')) {
          await f.rememberOrder();
          f.cancelStatus = scene == 'cancel-race' ? 'SUCCESS' : null;
          f.failCancel = scene == 'cancel-unknown';
        }
        final Widget screen = switch (scene) {
          'packs' || 'packs-empty' =>
            baseline
                ? const before.CreditPacksScreen()
                : const current.CreditPacksScreen(),
          'manual-renewal' =>
            baseline
                ? const before.BillingScreen()
                : const current.BillingScreen(),
          'cancel-race' || 'cancel-unknown' =>
            baseline
                ? const before.PurchaseScreen(productId: 'pack-50')
                : const current.PurchaseScreen(productId: 'pack-50'),
          'history-detail' =>
            baseline
                ? const before.BillingHistoryScreen()
                : const current.BillingHistoryScreen(),
          'credits' =>
            baseline
                ? const before.CreditsScreen()
                : const current.CreditsScreen(),
          _ =>
            baseline
                ? const old_checkout.HostedCheckoutScreen(
                    checkout: {
                      'provider': 'flutterwave',
                      'authorizationUrl':
                          'https://invalid.example.test/checkout',
                    },
                    returnHost: 'api.example.test',
                  )
                : const checkout.HostedCheckoutScreen(
                    checkout: {
                      'provider': 'flutterwave',
                      'authorizationUrl':
                          'https://invalid.example.test/checkout',
                    },
                    returnHost: 'api.example.test',
                  ),
        };
        final key = GlobalKey();
        await f.mount(
          t,
          screen,
          size: cfg.size,
          rootKey: key,
          theme: baseline
              ? old_theme.BondeTheme.dark()
              : current_theme.BondeTheme.dark(),
        );
        if (scene == 'packs') {
          await t.ensureVisible(find.text('10 credits'));
          await t.tap(find.text('10 credits'));
          await t.pumpAndSettle();
        }
        if (scene == 'manual-renewal') {
          await fixture.billingReveal(t, 'Manual renewal');
          await t.tap(find.text('Manual renewal'));
          await t.pumpAndSettle();
        }
        if (scene.startsWith('cancel-')) {
          await fixture.billingReveal(t, 'Cancel pending purchase');
          await t.tap(find.text('Cancel pending purchase'));
          await t.pumpAndSettle();
        }
        if (scene == 'history-detail') {
          await t.tap(find.text('AI credits'));
          await t.pumpAndSettle();
        }
        if (scene == 'packs' || scene.startsWith('cancel-')) {
          for (final scroll in t.stateList<ScrollableState>(
            find.byType(Scrollable),
          )) {
            scroll.position.jumpTo(scroll.position.minScrollExtent);
          }
          await t.pumpAndSettle();
        }
        // Capture the whole Navigator, including a sheet or history detail route.
        await snap(t, key, '${cfg.name}-$scene');
        final scrolls = find.byType(SingleChildScrollView);
        if (scrolls.evaluate().isNotEmpty) {
          await t.drag(scrolls.last, const Offset(0, -1800));
          await t.pumpAndSettle();
        }
        await snap(t, key, '${cfg.name}-$scene-lower');
        await t.pumpWidget(const SizedBox());
        await t.pump();
      });
    }
  }
}

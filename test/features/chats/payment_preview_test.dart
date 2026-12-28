import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/features/chats/data/chat_models.dart';
import 'package:bonde/features/chats/presentation/widgets/chat_product_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../helpers/asset_mock.dart';
import '../../helpers/viewport.dart';
import 'payment_preview_samples.dart';

void main() {
  Future<void> pump(
    WidgetTester tester,
    ChatProduct product, {
    VoidCallback? approve,
  }) async {
    mockImageAssets(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: BondeTheme.dark(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: ChatProductCard(
              product: product,
              onApprove: approve ?? () {},
              onModify: () {},
              onCancel: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final scale in [1.0, 2.0]) {
    testWidgets(
      'streaming attributes preserve readable hierarchy at text scale $scale',
      (tester) async {
        setDesignViewport(tester);
        tester.view.physicalSize = const Size(390, 844);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pump(tester, previewProduct('SUBSCRIPTION'));
        final value = find.text('4K + HDR');
        final second = find.text('4 screens');
        expect(tester.widget<Text>(value).style?.fontWeight, FontWeight.w600);
        expect(find.text('Streaming resolution'), findsOneWidget);
        expect(find.text(r'$22.00 / month'), findsNWidgets(2));
        if (scale == 1) {
          expect(tester.getTopLeft(value).dy, tester.getTopLeft(second).dy);
        } else {
          expect(
            tester.getTopLeft(second).dy,
            greaterThan(
              tester.getBottomLeft(find.text('Streaming resolution')).dy,
            ),
          );
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'retail separates selection, specifications, delivery and payable total',
    (tester) async {
      setDesignViewport(tester);
      await pump(tester, previewProduct('RETAIL'));
      expect(find.text('Your selection'), findsOneWidget);
      expect(find.text('Color: Cream'), findsOneWidget);
      expect(find.text('100% cotton'), findsOneWidget);
      expect(find.text('Delivery & returns'), findsOneWidget);
      expect(find.text(r'$90.32'), findsNWidgets(2));
    },
  );

  testWidgets(
    'flight shows the itinerary with local dates, timezones and baggage',
    (tester) async {
      setDesignViewport(tester);
      await pump(tester, previewProduct('FLIGHT'));
      for (final text in [
        'JFK',
        'LHR',
        '21:30 EDT',
        '09:30 BST',
        'Arrival • next day',
        'BA 178 • Nonstop',
        '7h 00m',
      ]) {
        expect(find.text(text), findsOneWidget);
      }
      expect(find.textContaining('Baggage:'), findsOneWidget);
      expect(find.text('Product specifications'), findsNothing);
    },
  );

  testWidgets('subscription requires renewal acknowledgement before approval', (
    tester,
  ) async {
    setDesignViewport(tester);
    var approvals = 0;
    await pump(
      tester,
      previewProduct('SUBSCRIPTION'),
      approve: () => approvals++,
    );
    expect(find.text('Premium plan'), findsOneWidget);
    expect(find.text('Next renewal • 20 Nov 2026'), findsOneWidget);
    expect(find.text(r'$22.00 / month'), findsNWidgets(2));
    expect(
      tester.widget<BondeButton>(find.byType(BondeButton)).onPressed,
      isNull,
    );
    await tester.ensureVisible(find.byType(Checkbox));
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Approve purchase'));
    await tester.tap(find.text('Approve purchase'));
    expect(approvals, 1);
  });

  testWidgets(
    'software shows seat, features and its actual total independently of rate',
    (tester) async {
      setDesignViewport(tester);
      final original = previewProduct('SOFTWARE');
      final product = ChatProduct(
        id: original.id,
        title: original.title,
        merchant: original.merchant,
        amount: '17.50',
        currency: 'USD',
        approvalId: original.approvalId,
        preview: original.preview,
      );
      await pump(tester, product);
      expect(find.text('1 seat'), findsOneWidget);
      expect(find.text('1 TB cloud storage'), findsOneWidget);
      expect(find.text(r'$15.00 / month'), findsOneWidget);
      expect(find.text(r'$17.50'), findsOneWidget);
      expect(
        identical(product.withDecision('APPROVED').preview, product.preview),
        isTrue,
      );
    },
  );

  for (final mode in previewSamples.keys) {
    testWidgets('$mode fits a narrow screen with large text', (tester) async {
      setConstrainedViewport(tester);
      await pump(tester, previewProduct(mode));
      expect(tester.takeException(), isNull);
    });
  }

  test(
    'unknown preview modes are rejected rather than shown as an unrelated item',
    () {
      expect(
        () => ChatProduct.fromJson({
          'id': 'item',
          'title': 'Unknown',
          'merchant': 'Shop',
          'amount': '10.00',
          'currency': 'USD',
          'preview': {'mode': 'UNKNOWN'},
        }),
        throwsFormatException,
      );
    },
  );
}

import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/chats/presentation/merchant_browser_screen.dart';
import 'package:bonde/features/chats/presentation/widgets/chat_discovery_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Routes extends NavigatorObserver {
  final pushed = <Route<dynamic>>[];
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pushed.add(route);
  }
}

void main() {
  const item = <String, dynamic>{
    'title': 'Headphones',
    'merchant': 'Jumia',
    'url': 'https://jumia.com.ng/item-123.html',
    'amount': '25000',
    'currency': 'NGN',
    'description': 'Wireless headphones',
    'availability': 'InStock',
    'specifications': {'Battery': '30 hours'},
  };
  test('merchant browsing accepts HTTPS without credentials', () {
    expect(isMerchantWebUrl(item['url'] as String), isTrue);
    for (final url in [
      'http://jumia.com.ng',
      'javascript:alert(1)',
      'https://user:pass@jumia.com.ng',
      'https://jumia.com.ng:8080',
    ]) {
      expect(isMerchantWebUrl(url), isFalse);
    }
  });
  for (final price in [
    ('25000.5', 'NGN', '₦25,000.50'),
    ('349.99', 'USD', r'$349.99'),
    ('120.00', 'GBP', '£120.00'),
    ('349,99', 'NGN', 'Check price at merchant'),
    ('-1', 'NGN', 'Check price at merchant'),
    ('0', 'NGN', 'Check price at merchant'),
    ('25000', '', 'Check price at merchant'),
  ]) {
    testWidgets('formats ${price.$1} ${price.$2} without changing its value', (
      tester,
    ) async {
      final product = Map<String, dynamic>.of(item)
        ..['amount'] = price.$1
        ..['currency'] = price.$2;
      await tester.pumpWidget(
        MaterialApp(
          theme: BondeTheme.dark(),
          home: Scaffold(body: ChatDiscoveryCard(result: product)),
        ),
      );
      expect(find.text(price.$3), findsOneWidget);
    });
  }
  testWidgets('long prices and details fit a narrow screen with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final product = Map<String, dynamic>.of(item)
      ..['title'] =
          'Long product title with specific colour and model information'
      ..['amount'] = '9999999999999.99'
      ..['priceNote'] = 'Confirm the selected options at checkout.';
    await tester.pumpWidget(
      MaterialApp(
        theme: BondeTheme.dark(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.5)),
          child: child!,
        ),
        home: ChatItemDetailsScreen(result: product),
      ),
    );
    expect(find.text('₦9,999,999,999,999.99'), findsOneWidget);
    expect(find.text('Availability: In stock'), findsOneWidget);
    expect(find.byTooltip('Back to chat'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('a single item opens full details with a way back to chat', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: BondeTheme.dark(),
        home: const Scaffold(body: ChatDiscoveryList(results: [item])),
      ),
    );
    expect(find.text('Wireless headphones'), findsOneWidget);
    expect(find.text('Battery: 30 hours'), findsNothing);
    await tester.tap(find.text('View details'));
    await tester.pumpAndSettle();
    expect(find.text('Item details'), findsOneWidget);
    expect(find.text('Battery: 30 hours'), findsOneWidget);
    expect(find.text('View item in merchant browser'), findsOneWidget);
    await tester.tap(find.byTooltip('Back to chat'));
    await tester.pumpAndSettle();
    expect(find.byType(ChatItemDetailsScreen), findsNothing);
    expect(find.text('View details'), findsOneWidget);
  });
  testWidgets('displays sourced product images and the full detail sections', (
    tester,
  ) async {
    final visualItem = Map<String, dynamic>.of(item)
      ..['imageUrl'] = 'https://cdn.example/front.jpg'
      ..['imageUrls'] = [
        'https://cdn.example/front.jpg',
        'https://cdn.example/back.jpg',
      ];
    await tester.pumpWidget(
      MaterialApp(
        theme: BondeTheme.dark(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: ChatDiscoveryCard(result: visualItem, expanded: true),
          ),
        ),
      ),
    );
    expect(find.byType(Image), findsWidgets);
    final sources = tester
        .widgetList<Image>(find.byType(Image))
        .map((image) => (image.image as NetworkImage).url);
    expect(sources, contains('https://cdn.example/front.jpg'));
    expect(find.text('Swipe to view product images'), findsOneWidget);
    expect(find.text('Product details'), findsOneWidget);
    expect(find.text('Specifications'), findsOneWidget);
    expect(find.text('Battery: 30 hours'), findsOneWidget);
    await tester.drag(find.byType(PageView), const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image && widget.semanticLabel == 'Product image 2 of 2',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'compact selection opens one details route and Back restores results',
    (tester) async {
      final routes = _Routes();
      final speaker = Map<String, dynamic>.of(item)..['title'] = 'Speaker';
      await tester.pumpWidget(
        MaterialApp(
          theme: BondeTheme.dark(),
          navigatorObservers: [routes],
          home: Scaffold(body: ChatDiscoveryList(results: [item, speaker])),
        ),
      );
      final tap = tester
          .widget<InkWell>(
            find
                .ancestor(
                  of: find.text('Speaker'),
                  matching: find.byType(InkWell),
                )
                .first,
          )
          .onTap!;
      tap();
      tap();
      await tester.pumpAndSettle();
      expect(
        routes.pushed.where(
          (route) => route.settings.name == '/chat/item-details',
        ),
        hasLength(1),
      );
      expect(find.text('Item details'), findsOneWidget);
      await tester.tap(find.byTooltip('Back to chat'));
      await tester.pumpAndSettle();
      expect(find.byType(ChatDiscoveryList), findsOneWidget);
      expect(find.byType(ChatItemDetailsScreen), findsNothing);
    },
  );
  for (final multiple in [false, true]) {
    testWidgets(
      '${multiple ? 'multiple' : 'single'} item opens its own merchant product page',
      (tester) async {
        final routes = _Routes();
        final speaker = Map<String, dynamic>.of(item)
          ..['title'] = 'Speaker'
          ..['url'] = 'https://jumia.com.ng/speaker-456.html';
        await tester.pumpWidget(
          MaterialApp(
            theme: BondeTheme.dark(),
            navigatorObservers: [routes],
            home: Scaffold(
              body: ChatDiscoveryList(
                results: multiple ? [item, speaker] : [speaker],
              ),
            ),
          ),
        );
        await tester.tap(
          multiple
              ? find.text('Speaker')
              : find.text('View item in merchant browser'),
        );
        if (multiple) {
          expect(routes.pushed.last.settings.name, '/chat/item-details');
          expect(routes.pushed.last.settings.arguments, speaker['url']);
          await tester.pumpAndSettle();
          expect(find.text('Item details'), findsOneWidget);
          expect(find.text('Speaker').hitTestable(), findsOneWidget);
          await tester.tap(find.text('View item in merchant browser'));
        }
        final route = routes.pushed.last as MaterialPageRoute;
        expect(route.settings.name, '/merchant/item');
        expect(route.settings.arguments, speaker['url']);
        final destination =
            route.builder(tester.element(find.byType(Scaffold).last))
                as MerchantBrowserScreen;
        expect(destination.url, speaker['url']);
        expect(find.byType(BottomSheet), findsNothing);
        // Verify routing without starting a native WebView in a widget test.
        route.navigator!.removeRoute(route);
        await tester.pumpAndSettle();
      },
    );
  }
}

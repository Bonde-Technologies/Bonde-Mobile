import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/widgets/bonde_virtual_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/asset_mock.dart';
import '../../helpers/set_design_size.dart';

double blurSigmaOf(WidgetTester tester, Finder target) {
  final widget = tester.widget<ImageFiltered>(
    find.ancestor(of: target, matching: find.byType(ImageFiltered)).first,
  );
  return (widget.imageFilter as dynamic).sigmaX as double;
}

void main() {
  Widget wrap(Widget child) => MaterialApp(
    home: Scaffold(body: Center(child: child)),
  );

  testWidgets('renders brand, number, name, expiry, cvv and lock badge', (
    tester,
  ) async {
    mockImageAssets(tester);
    await tester.pumpWidget(
      wrap(
        const BondeVirtualCard(
          cardColor: Color(0xFF6155F5),
          cardNumber: '1253  5432  3521  3090',
          cardName: 'Netflix on-time',
          expiryDate: '09/24',
          cvv: '341',
          lockType: 'Self-Destruct',
        ),
      ),
    );
    await tester.pump();

    expect(find.text('VISA'), findsOneWidget);
    expect(find.text('1253  5432  3521  3090'), findsOneWidget);
    expect(find.text('Netflix on-time'), findsOneWidget);
    expect(find.text('Exp '), findsOneWidget);
    expect(find.text('09/24'), findsOneWidget);
    expect(find.text('CVV'), findsOneWidget);
    expect(find.text('341'), findsOneWidget);
    expect(find.text('Self-Destruct'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('is 360x210 by default and honors an explicit color', (
    tester,
  ) async {
    mockImageAssets(tester);
    await tester.pumpWidget(
      wrap(
        const BondeVirtualCard(
          cardColor: Color(0xFFAC7F5E),
          cardNumber: '1',
          cardName: 'n',
          expiryDate: '09/24',
          cvv: '3',
          lockType: 'L',
        ),
      ),
    );
    await tester.pump();

    final size = tester.getSize(find.byType(BondeVirtualCard));
    expect(size.width, 360);
    expect(size.height, 210);

    final container = tester.widget<Container>(find.byType(Container).first);
    expect(
      (container.decoration! as BoxDecoration).color,
      const Color(0xFFAC7F5E),
    );
  });

  testWidgets('omitted color is picked from the virtual card palette', (
    tester,
  ) async {
    mockImageAssets(tester);
    await tester.pumpWidget(
      wrap(
        const BondeVirtualCard(
          cardNumber: '1',
          cardName: 'n',
          expiryDate: '09/24',
          cvv: '3',
          lockType: 'L',
        ),
      ),
    );
    await tester.pump();

    final container = tester.widget<Container>(find.byType(Container).first);
    final fill = (container.decoration! as BoxDecoration).color!;
    expect(Brand.virtualCardColors, contains(fill));
  });

  testWidgets('eye toggle blurs number and details, then unblurs', (
    tester,
  ) async {
    mockImageAssets(tester);
    bool? reported;
    await tester.pumpWidget(
      wrap(
        BondeVirtualCard(
          cardColor: const Color(0xFF6155F5),
          cardNumber: '1253',
          cardName: 'Netflix on-time',
          expiryDate: '09/24',
          cvv: '341',
          lockType: 'Self-Destruct',
          onVisibilityToggled: (blurred) => reported = blurred,
        ),
      ),
    );
    await tester.pump();

    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
    expect(blurSigmaOf(tester, find.text('1253')), 0);

    await tester.tap(find.byIcon(Icons.visibility_outlined));
    await tester.pump();

    expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
    expect(blurSigmaOf(tester, find.text('1253')), 8);
    expect(blurSigmaOf(tester, find.text('341')), 8);
    expect(reported, isTrue);

    await tester.tap(find.byIcon(Icons.visibility_off_outlined));
    await tester.pump();

    expect(blurSigmaOf(tester, find.text('1253')), 0);
    expect(reported, isFalse);
  });

  testWidgets('starts blurred when initiallyBlurred is true', (tester) async {
    setDesignSize(tester);
    mockImageAssets(tester);
    await tester.pumpWidget(
      wrap(
        const BondeVirtualCard(
          cardColor: Color(0xFF34C759),
          cardNumber: '1253',
          cardName: 'n',
          expiryDate: '09/24',
          cvv: '3',
          lockType: 'L',
          initiallyBlurred: true,
        ),
      ),
    );
    await tester.pump();

    expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
    expect(blurSigmaOf(tester, find.text('1253')), 8);
  });

  testWidgets('renders a custom brand label and the pattern image', (
    tester,
  ) async {
    mockImageAssets(tester);
    await tester.pumpWidget(
      wrap(
        const BondeVirtualCard(
          cardColor: Color(0xFF6155F5),
          cardNumber: '1',
          cardName: 'n',
          expiryDate: '09/24',
          cvv: '3',
          lockType: 'L',
          brandLabel: 'MASTERCARD',
        ),
      ),
    );
    await tester.pump();

    expect(find.text('MASTERCARD'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Image &&
            (w.image as AssetImage).assetName ==
                'assets/images/card/card_pattern.png',
      ),
      findsOneWidget,
    );
    expect(
      find.ancestor(
        of: find.byWidgetPredicate(
          (w) =>
              w is Image &&
              (w.image as AssetImage).assetName ==
                  'assets/images/card/card_pattern.png',
        ),
        matching: find.byType(ColorFiltered),
      ),
      findsOneWidget,
    );
  });
}

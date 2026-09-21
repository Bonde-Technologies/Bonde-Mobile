import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:bonde/core/widgets/bonde_screen_background.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(
    theme: BondeTheme.dark(),
    home: Scaffold(body: child),
  );

  testWidgets('solid background paints the app base color', (tester) async {
    await tester.pumpWidget(
      wrap(
        const Stack(
          fit: StackFit.expand,
          children: [
            BondeSolidBackground(),
            Center(child: Text('content')),
          ],
        ),
      ),
    );

    final box = tester.widget<ColoredBox>(
      find.descendant(
        of: find.byType(BondeSolidBackground),
        matching: find.byType(ColoredBox),
      ),
    );
    expect(box.color, Brand.background);
    expect(find.text('content'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('blur background paints the radial glow over the base', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        const Stack(
          fit: StackFit.expand,
          children: [
            BondeBlurBackground(),
            Center(child: Text('content')),
          ],
        ),
      ),
    );

    final decor = tester.widget<DecoratedBox>(
      find.descendant(
        of: find.byType(BondeBlurBackground),
        matching: find.byType(DecoratedBox),
      ),
    );
    final decoration = decor.decoration as BoxDecoration;
    final gradient = decoration.gradient as RadialGradient;
    expect(gradient.center, BondeBlurBackground.glowCenter);
    expect(gradient.radius, BondeBlurBackground.glowRadius);
    expect(gradient.colors, <Color>[
      BondeBlurBackground.glowColor,
      Brand.background,
    ]);
    expect(find.text('content'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('blur background can be disabled with zero opacity', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(const BondeBlurBackground(overlayOpacity: 0)));

    final decor = tester.widget<DecoratedBox>(
      find.descendant(
        of: find.byType(BondeBlurBackground),
        matching: find.byType(DecoratedBox),
      ),
    );
    final decoration = decor.decoration as BoxDecoration;
    final gradient = decoration.gradient as RadialGradient;
    // Flat fill: glow tint lerps all the way to the base color.
    expect(gradient.colors.first, Brand.background);
    expect(gradient.colors.last, Brand.background);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('scaffold defaults to solid and honors a custom background', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(const BondeScaffold(body: Text('page'))));

    expect(find.byType(BondeSolidBackground), findsOneWidget);
    expect(find.byType(BondeBlurBackground), findsNothing);
    expect(find.text('page'), findsOneWidget);

    await tester.pumpWidget(
      wrap(
        const BondeScaffold(
          background: BondeBlurBackground(),
          body: Text('page'),
        ),
      ),
    );

    expect(find.byType(BondeBlurBackground), findsOneWidget);
    expect(find.text('page'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

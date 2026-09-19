import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:bonde/core/widgets/bonde_screen_background.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/asset_mock.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(
    theme: BondeTheme.dark(),
    home: Scaffold(body: child),
  );

  testWidgets('solid background paints the app base color', (tester) async {
    await tester.pumpWidget(
      wrap(const Stack(fit: StackFit.expand, children: [
        BondeSolidBackground(),
        Center(child: Text('content')),
      ])),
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

  testWidgets('blur background layers the glare image over the base', (
    tester,
  ) async {
    mockImageAssets(tester);
    await tester.pumpWidget(
      wrap(const Stack(fit: StackFit.expand, children: [
        BondeBlurBackground(),
        Center(child: Text('content')),
      ])),
    );

    final baseBox = tester.widget<ColoredBox>(
      find.descendant(
        of: find.byType(BondeSolidBackground),
        matching: find.byType(ColoredBox),
      ),
    );
    expect(baseBox.color, Brand.background);

    final image = tester.widget<Image>(
      find.byWidgetPredicate(
        (w) => w is Image && w.image is AssetImage,
      ),
    );
    expect((image.image as AssetImage).assetName, BondeBlurBackground.blurAsset);
    expect(find.text('content'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pump(); // let the image frame decode.
    expect(tester.takeException(), isNull);
  });

  testWidgets('blur background can be disabled with zero opacity', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(const BondeBlurBackground(overlayOpacity: 0)),
    );

    expect(find.byType(Opacity), findsNothing);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('scaffold defaults to solid and honors a custom background', (
    tester,
  ) async {
    mockImageAssets(tester);
    await tester.pumpWidget(
      wrap(const BondeScaffold(body: Text('page'))),
    );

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
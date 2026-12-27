import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_amount.dart';
import 'package:bonde/core/widgets/bonde_heading.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/viewport.dart';

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Geist',
    )..addFont(rootBundle.load('assets/fonts/Geist-Variable.ttf'))).load();
  });
  for (final title in [
    'Enable Biometrics',
    'Verification Not Completed',
    'No transactions yet',
  ]) {
    testWidgets('$title keeps words whole at 320px/200%', (t) async {
      setViewport(t, const Size(320, 568));
      setTextScale(t, 2);
      await t.pumpWidget(
        MaterialApp(
          theme: BondeTheme.dark(),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: BondeHeading(
                title,
                style: TextStyle(
                  fontSize: title.startsWith('No ') ? 22 : 28,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      );
      final paragraph = t.renderObject<RenderParagraph>(find.byType(RichText));
      var start = 0;
      for (final word in title.split(' ')) {
        final boxes = paragraph.getBoxesForSelection(
          TextSelection(baseOffset: start, extentOffset: start + word.length),
        );
        expect(boxes.map((box) => box.top).toSet(), hasLength(1), reason: word);
        start += word.length + 1;
      }
      expect(
        MediaQuery.textScalerOf(t.element(find.text(title))).scale(10),
        20,
      );
      expect(t.takeException(), isNull);
    });
  }
  for (final amount in ['₦125,000.50', '-₦9,999,999,999.99', '₦0.00']) {
    testWidgets(
      '$amount retains precision, text scale and readable horizontal access',
      (t) async {
        setViewport(t, const Size(320, 568));
        setTextScale(t, 2);
        final semantics = t.ensureSemantics();

        await t.pumpWidget(
          MaterialApp(
            theme: BondeTheme.dark(),
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: BondeAmount(
                  amount,
                  style: const TextStyle(fontSize: 34),
                ),
              ),
            ),
          ),
        );
        expect(find.bySemanticsLabel(amount), findsOneWidget);
        final text = t.widget<Text>(find.text(amount));
        expect(text.softWrap, false);
        expect(text.style!.fontSize, 34);
        final scroll = t.state<ScrollableState>(find.byType(Scrollable));
        if (scroll.position.maxScrollExtent > 0) {
          expect(
            t.widget<Scrollbar>(find.byType(Scrollbar)).thumbVisibility,
            true,
          );
          await t.drag(
            find.byType(SingleChildScrollView),
            const Offset(-500, 0),
          );
          await t.pumpAndSettle();
          expect(scroll.position.pixels, greaterThan(0));
        }
        expect(t.takeException(), isNull);
        semantics.dispose();
      },
    );
  }
}

import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/viewport.dart';

/// The contract being pinned here: a button's label is always *contained*.
///
/// Containment means both axes. Horizontally the label is scaled down rather
/// than ellipsised, because a truncated label reads as a different, shorter
/// action. Vertically the button grows with the platform font scale instead of
/// clipping, because a fixed pixel height cannot hold a 2x font.
/// Long enough that it cannot fit a narrow button at any reasonable size.
const String longLabel =
    'Complete your phone verification now to unlock every feature';

void main() {
  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    Size size = BondeMetrics.designSize,
    double textScale = 1.0,
  }) async {
    setViewport(tester, size);
    setTextScale(tester, textScale);
    await tester.pumpWidget(
      MaterialApp(
        theme: BondeTheme.dark(),
        home: Scaffold(body: Center(child: child)),
      ),
    );
    await tester.pump();
  }

  /// Asserts the label's painted box sits inside the button's painted box.
  ///
  /// This is the property the requirement is actually about, so it is measured
  /// rather than inferred: an overflowing child paints outside its parent's
  /// bounds, which is exactly what would look broken on device.
  void expectLabelContained(WidgetTester tester) {
    final Rect button = tester.getRect(
      find.byWidgetPredicate((Widget w) => w is ButtonStyleButton),
    );
    final Rect label = tester.getRect(find.byType(Text).first);

    expect(
      label.left,
      greaterThanOrEqualTo(button.left - 0.01),
      reason: 'label starts before the button',
    );
    expect(
      label.right,
      lessThanOrEqualTo(button.right + 0.01),
      reason: 'label runs past the right edge of the button',
    );
    expect(
      label.top,
      greaterThanOrEqualTo(button.top - 0.01),
      reason: 'label sits above the button',
    );
    expect(
      label.bottom,
      lessThanOrEqualTo(button.bottom + 0.01),
      reason: 'label is clipped by the bottom of the button',
    );
  }

  group('label containment', () {
    final variants =
        <String, Widget Function({required VoidCallback onPressed})>{
          'primary': ({required onPressed}) =>
              BondeButton.primary(onPressed: onPressed, label: 'Verify'),
          'outlined': ({required onPressed}) =>
              BondeButton.outlined(onPressed: onPressed, label: 'Verify'),
          'text': ({required onPressed}) =>
              BondeButton.text(onPressed: onPressed, label: 'Verify'),
        };

    variants.forEach((name, build) {
      testWidgets('$name contains its label at the default scale', (
        tester,
      ) async {
        await pump(tester, build(onPressed: () {}));
        expectLabelContained(tester);
      });

      for (final scale in kTextScales) {
        testWidgets('$name contains its label at ${scale.label} text scale', (
          tester,
        ) async {
          await pump(tester, build(onPressed: () {}), textScale: scale.scale);
          expectLabelContained(tester);
        });
      }
    });
  });

  group('long labels', () {
    testWidgets(
      'a primary button scales the label down instead of truncating',
      (tester) async {
        await pump(
          tester,
          BondeButton.primary(onPressed: () {}, label: longLabel),
        );

        final Text text = tester.widget<Text>(find.byType(Text).first);
        expect(
          text.overflow,
          isNot(TextOverflow.ellipsis),
          reason: 'truncating a label misrepresents the action',
        );
        expectLabelContained(tester);
      },
    );

    testWidgets('a long label stays contained at the smallest viewport', (
      tester,
    ) async {
      await pump(
        tester,
        BondeButton.primary(onPressed: () {}, label: longLabel),
        size: const Size(320, 568),
      );
      expectLabelContained(tester);
    });

    testWidgets('a long label stays contained at accessibility text scale', (
      tester,
    ) async {
      await pump(
        tester,
        BondeButton.primary(onPressed: () {}, label: longLabel),
        textScale: 2.0,
      );
      expectLabelContained(tester);
    });
  });

  group('height responds to the font', () {
    testWidgets('a taller font makes the button taller', (tester) async {
      await pump(tester, BondeButton.primary(onPressed: () {}, label: 'Login'));

      final double base = tester.getSize(find.byType(FilledButton)).height;

      setTextScale(tester, 2.0);
      await tester.pump();
      await tester.pump();

      final double scaled = tester.getSize(find.byType(FilledButton)).height;

      expect(
        scaled,
        greaterThan(base),
        reason: 'a fixed pixel height would clip the larger label',
      );
    });

    testWidgets('an icon does not push the label out of the button', (
      tester,
    ) async {
      await pump(
        tester,
        BondeButton.primary(
          onPressed: () {},
          label: 'Continue',
          icon: Icons.arrow_forward,
        ),
      );
      expectLabelContained(tester);
    });

    testWidgets('a long label with an icon stays contained', (tester) async {
      await pump(
        tester,
        BondeButton.primary(
          onPressed: () {},
          label: longLabel,
          icon: Icons.arrow_forward,
        ),
        textScale: 1.6,
      );
      expectLabelContained(tester);
    });
  });

  group('behaviour is unchanged', () {
    testWidgets('an enabled button fires its callback', (tester) async {
      var taps = 0;
      await pump(
        tester,
        BondeButton.primary(onPressed: () => taps++, label: 'Login'),
      );

      await tester.tap(find.text('Login'));
      expect(taps, 1);
    });

    testWidgets('a null callback is disabled', (tester) async {
      await pump(
        tester,
        const BondeButton.primary(onPressed: null, label: 'Login'),
      );

      final FilledButton button = tester.widget<FilledButton>(
        find.byType(FilledButton),
      );
      expect(button.onPressed, isNull);
    });

    testWidgets(
      'the loading state shows a spinner, keeps the label, blocks taps',
      (tester) async {
        var taps = 0;
        await pump(
          tester,
          BondeButton.primary(
            onPressed: () => taps++,
            label: 'Login',
            isLoading: true,
          ),
        );

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        // The label stays so the user still knows *what* is loading, and so the
        // button does not change width mid-request.
        expect(find.text('Login'), findsOneWidget);
        expectLabelContained(tester);

        await tester.tap(find.text('Login'), warnIfMissed: false);
        expect(taps, 0);
      },
    );
  });
}

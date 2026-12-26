import 'dart:math' as math;

import 'package:bonde/features/onboarding/presentation/splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/asset_mock.dart';

double luminance(Color color) {
  final channels = [color.r, color.g, color.b]
      .map(
        (v) => v <= .04045
            ? v / 12.92
            : math.pow((v + .055) / 1.055, 2.4).toDouble(),
      )
      .toList();
  return channels[0] * .2126 + channels[1] * .7152 + channels[2] * .0722;
}

void main() {
  testWidgets('completes its 1.2 second entrance exactly once', (tester) async {
    mockImageAssets(tester);
    var completions = 0;
    await tester.pumpWidget(
      MaterialApp(home: SplashScreen(onFinished: () => completions++)),
    );
    await tester.pump(const Duration(milliseconds: 1100));
    expect(completions, 0);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(completions, 1);
    await tester.pump(const Duration(seconds: 3));
    expect(completions, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'reduced motion shows final branding and completes after the frame',
    (tester) async {
      mockImageAssets(tester);
      var completions = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: SplashScreen(onFinished: () => completions++),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(completions, 1);
      for (final transition in tester.widgetList<FadeTransition>(
        find.byType(FadeTransition),
      )) {
        expect(transition.opacity.value, 1);
      }
      await tester.pump(const Duration(seconds: 3));
      expect(completions, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('leaving during entrance cancels completion', (tester) async {
    mockImageAssets(tester);
    var completions = 0;
    await tester.pumpWidget(
      MaterialApp(home: SplashScreen(onFinished: () => completions++)),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 3));
    expect(completions, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('caption has readable contrast at both orange endpoints', (
    tester,
  ) async {
    mockImageAssets(tester);
    await tester.pumpWidget(const MaterialApp(home: SplashScreen()));
    await tester.pumpAndSettle();
    final caption = tester.widget<Text>(find.text('AI-POWERED WALLET'));
    final backing =
        tester
                .widgetList<DecoratedBox>(
                  find.ancestor(
                    of: find.text('AI-POWERED WALLET'),
                    matching: find.byType(DecoratedBox),
                  ),
                )
                .first
                .decoration
            as BoxDecoration;
    for (final stop in SplashScreen.backgroundGradient.colors) {
      final background = Color.alphaBlend(backing.color!, stop);
      final values = [luminance(caption.style!.color!), luminance(background)]
        ..sort();
      expect(
        (values.last + .05) / (values.first + .05),
        greaterThanOrEqualTo(4.5),
      );
    }
  });
}

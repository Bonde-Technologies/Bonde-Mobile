import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/widgets/bonde_balance_card.dart';
import 'package:bonde/core/widgets/grain_painter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../helpers/set_design_size.dart';

double blurSigmaOf(WidgetTester tester, Finder target) {
  final widget = tester.widget<ImageFiltered>(
    find.ancestor(of: target, matching: find.byType(ImageFiltered)).first,
  );
  return (widget.imageFilter as dynamic).sigmaX as double;
}

void main() {
  testWidgets('hidden balances and gains are excluded from accessibility', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    setDesignSize(tester);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: BondeBalanceCard(
            balance: '12345.67',
            gain: '987.65 today',
            initiallyBlurred: true,
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Balance hidden'), findsOneWidget);
    expect(find.bySemanticsLabel('12345.67'), findsNothing);
    expect(find.bySemanticsLabel('987.65 today'), findsNothing);
    await tester.tap(find.byTooltip('Show balance'));
    await tester.pump();
    expect(find.bySemanticsLabel('12345.67'), findsOneWidget);
    semantics.dispose();
  });
  Widget wrap({bool initiallyBlurred = false}) => MaterialApp(
    home: Scaffold(
      body: Center(
        child: BondeBalanceCard(
          balance: '\$24,589.50',
          initiallyBlurred: initiallyBlurred,
        ),
      ),
    ),
  );

  testWidgets('renders label, balance, gain and tag', (tester) async {
    setDesignSize(tester);
    await tester.pumpWidget(wrap());

    expect(find.text('Total Balance'), findsOneWidget);
    expect(find.text('\$24,589.50'), findsOneWidget);
    expect(find.text('+\$1,280.44 today'), findsOneWidget);
    expect(find.text('ACTIVE'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });

  testWidgets('is unblurred by default and shows the eye-open icon', (
    tester,
  ) async {
    await tester.pumpWidget(wrap());

    expect(blurSigmaOf(tester, find.text('\$24,589.50')), 0);
    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
    expect(find.byIcon(Icons.visibility_off_outlined), findsNothing);
  });

  testWidgets('tapping the eye blurs amount and row, then unblurs', (
    tester,
  ) async {
    bool? reported;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: BondeBalanceCard(
              balance: '\$24,589.50',
              onVisibilityToggled: (blurred) => reported = blurred,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byIcon(Icons.visibility_outlined));
    await tester.pump();

    expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
    expect(blurSigmaOf(tester, find.text('\$24,589.50')), 8);
    expect(blurSigmaOf(tester, find.text('+\$1,280.44 today')), 8);
    expect(reported, isTrue);

    await tester.tap(find.byIcon(Icons.visibility_off_outlined));
    await tester.pump();

    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
    expect(blurSigmaOf(tester, find.text('\$24,589.50')), 0);
    expect(reported, isFalse);
  });

  testWidgets('starts blurred when initiallyBlurred is true', (tester) async {
    setDesignSize(tester);
    await tester.pumpWidget(wrap(initiallyBlurred: true));

    expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
    expect(blurSigmaOf(tester, find.text('\$24,589.50')), 8);
  });

  testWidgets('card uses the primary-to-darker gradient and a grain painter', (
    tester,
  ) async {
    setDesignSize(tester);
    await tester.pumpWidget(wrap());

    final container = tester.widget<Container>(find.byType(Container).first);
    final decoration = container.decoration! as BoxDecoration;
    expect(
      decoration.gradient,
      const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: <Color>[Brand.primary, Brand.primaryDarker],
      ),
    );
    expect(decoration.borderRadius, BorderRadius.circular(28 * 0.9));

    final grain = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .where((p) => p.painter is GrainPainter);
    expect(grain.length, 1);
  });
}

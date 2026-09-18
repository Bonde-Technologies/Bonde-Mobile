import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_filter_pill.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(
    theme: BondeTheme.dark(),
    home: Scaffold(body: Center(child: child)),
  );

  Color? fillColor(WidgetTester tester) {
    final container = tester.widget<AnimatedContainer>(
      find.byType(AnimatedContainer),
    );
    return (container.decoration as BoxDecoration?)?.color;
  }

  TextStyle? labelStyle(WidgetTester tester) {
    final text = tester.widget<Text>(find.text('Pending'));
    return text.style;
  }

  testWidgets('renders the label', (tester) async {
    await tester.pumpWidget(
      wrap(BondeFilterPill(label: 'Pending', isSelected: false, onTap: () {})),
    );
    await tester.pump();

    expect(find.text('Pending'), findsOneWidget);
  });

  testWidgets('selected pill uses brand primary and w600 white text', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(BondeFilterPill(label: 'Pending', isSelected: true, onTap: () {})),
    );
    await tester.pump();

    expect(fillColor(tester), Brand.primary);
    expect(labelStyle(tester)?.color, Colors.white);
    expect(labelStyle(tester)?.fontWeight, FontWeight.w600);
  });

  testWidgets('unselected pill uses pillInactive and hint w400 text', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(BondeFilterPill(label: 'Pending', isSelected: false, onTap: () {})),
    );
    await tester.pump();

    expect(fillColor(tester), Brand.pillInactive);
    expect(labelStyle(tester)?.color, Brand.fieldHint);
    expect(labelStyle(tester)?.fontWeight, FontWeight.w400);
  });

  testWidgets('fires onTap when tapped', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      wrap(
        BondeFilterPill(
          label: 'Pending',
          isSelected: false,
          onTap: () => tapped = true,
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Pending'));
    expect(tapped, isTrue);
  });

  testWidgets('null onTap is not tappable', (tester) async {
    await tester.pumpWidget(
      wrap(const BondeFilterPill(label: 'Pending', isSelected: false)),
    );
    await tester.pump();

    await tester.tap(find.text('Pending'), warnIfMissed: false);
    expect(tester.takeException(), isNull);
  });

  testWidgets('renders icon and count badge', (tester) async {
    await tester.pumpWidget(
      wrap(
        BondeFilterPill(
          label: 'Pending',
          isSelected: false,
          onTap: () {},
          icon: Icons.schedule_rounded,
          count: 12,
        ),
      ),
    );
    await tester.pump();

    expect(find.byIcon(Icons.schedule_rounded), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
  });

  testWidgets('custom colors override palette defaults', (tester) async {
    await tester.pumpWidget(
      wrap(
        BondeFilterPill(
          label: 'Pending',
          isSelected: true,
          onTap: () {},
          selectedColor: Colors.purple,
          selectedTextColor: Colors.yellow,
        ),
      ),
    );
    await tester.pump();

    expect(fillColor(tester), Colors.purple);
    expect(labelStyle(tester)?.color, Colors.yellow);
  });

  testWidgets('animates color transition on selection change', (tester) async {
    var selected = false;
    await tester.pumpWidget(
      wrap(
        BondeFilterPill(
          label: 'Pending',
          isSelected: selected,
          onTap: () => selected = true,
        ),
      ),
    );
    await tester.pump();

    // Trigger rebuild with new isSelected via a stateful harness would be
    // cleaner, but re-pumping with the flag flips drives AnimatedContainer.
    await tester.pumpWidget(
      wrap(BondeFilterPill(label: 'Pending', isSelected: true, onTap: () {})),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 200));

    expect(fillColor(tester), Brand.primary);
    expect(tester.takeException(), isNull);
  });
}

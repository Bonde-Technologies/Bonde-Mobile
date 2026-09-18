import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_filter_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const options = [
    BondeFilterOption('All'),
    BondeFilterOption('Pending', count: 3),
    BondeFilterOption('Approved'),
    BondeFilterOption('Declined'),
  ];

  Widget wrap(Widget child) => MaterialApp(
    theme: BondeTheme.dark(),
    home: Scaffold(body: Center(child: child)),
  );

  testWidgets('renders all option labels and counts', (tester) async {
    await tester.pumpWidget(
      wrap(
        BondeFilterBar(options: options, selectedIndex: 0, onChanged: (_) {}),
      ),
    );
    await tester.pump();

    expect(find.text('All'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('Approved'), findsOneWidget);
    expect(find.text('Declined'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.byType(SingleChildScrollView), findsWidgets);
  });

  testWidgets('tapping an option reports its index', (tester) async {
    int? changed;
    await tester.pumpWidget(
      wrap(
        BondeFilterBar(
          options: const [
            BondeFilterOption('All'),
            BondeFilterOption('Pending'),
            BondeFilterOption('Approved'),
          ],
          selectedIndex: 0,
          onChanged: (index) => changed = index,
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Approved'));
    expect(changed, 2);
  });
}

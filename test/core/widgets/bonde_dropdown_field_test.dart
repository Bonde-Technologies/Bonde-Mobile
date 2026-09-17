import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_dropdown_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final items = [
    const DropdownMenuItem(value: 'NGN', child: Text('Nigerian Naira')),
    const DropdownMenuItem(value: 'USD', child: Text('US Dollar')),
    const DropdownMenuItem(value: 'GBP', child: Text('British Pound')),
  ];

  Widget wrap(Widget child) => MaterialApp(
    theme: BondeTheme.dark(),
    home: Scaffold(body: Center(child: child)),
  );

  testWidgets('renders label, hint and chevron', (tester) async {
    await tester.pumpWidget(
      wrap(
        BondeDropdownField<String>(
          items: items,
          hint: 'Select currency',
          label: 'Currency',
        ),
      ),
    );

    expect(find.text('Currency'), findsOneWidget);
    expect(find.text('Select currency'), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsOneWidget);
  });

  testWidgets('shows the selected value', (tester) async {
    await tester.pumpWidget(
      wrap(
        BondeDropdownField<String>(
          items: items,
          value: 'USD',
          hint: 'Select currency',
        ),
      ),
    );

    expect(find.text('US Dollar'), findsOneWidget);
    expect(find.text('Select currency'), findsNothing);
  });

  testWidgets('opening the sheet and picking an item fires onChanged', (
    tester,
  ) async {
    String? picked;
    await tester.pumpWidget(
      wrap(
        BondeDropdownField<String>(
          items: items,
          hint: 'Select currency',
          onChanged: (value) => picked = value,
        ),
      ),
    );

    await tester.tap(find.byIcon(Icons.keyboard_arrow_down_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Nigerian Naira'), findsOneWidget);
    expect(find.text('US Dollar'), findsOneWidget);
    expect(find.text('British Pound'), findsOneWidget);

    await tester.tap(find.text('British Pound'));
    await tester.pumpAndSettle();

    expect(picked, 'GBP');
    expect(find.text('British Pound'), findsOneWidget);
  });

  testWidgets('disabled field does not open the sheet', (tester) async {
    await tester.pumpWidget(
      wrap(
        BondeDropdownField<String>(
          items: items,
          hint: 'Select currency',
          enabled: false,
        ),
      ),
    );

    await tester.tap(
      find.byIcon(Icons.keyboard_arrow_down_rounded),
      warnIfMissed: false,
    );
    await tester.pumpAndSettle();

    expect(find.text('Nigerian Naira'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

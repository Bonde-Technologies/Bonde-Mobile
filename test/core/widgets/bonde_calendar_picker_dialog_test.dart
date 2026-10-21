import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/widgets/bonde_calendar_picker_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../helpers/set_design_size.dart';

void main() {
  final initialDate = DateTime(2023, 1, 18);
  final eventDates = {DateTime(2023, 1, 20), DateTime(2023, 1, 24)};

  Future<void> pumpPicker(
    WidgetTester tester, {
    DateTime? date,
    Set<DateTime>? events,
    void Function(DateTime?)? onResult,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Align(
            alignment: Alignment.topCenter,
            child: ElevatedButton(
              onPressed: () async {
                final result = await showDialog<DateTime>(
                  context: context,
                  builder: (_) => BondeCalendarPickerDialog(
                    initialDate: date ?? initialDate,
                    eventDates: events ?? eventDates,
                  ),
                );
                onResult?.call(result);
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('renders month header, weekdays and day cells', (tester) async {
    setDesignSize(tester);
    await pumpPicker(tester);

    expect(find.text('January 2023'), findsOneWidget);
    expect(find.text('Mo'), findsOneWidget);
    expect(find.text('Su'), findsOneWidget);
    for (final day in [1, 15, 31]) {
      expect(find.text('$day'), findsWidgets);
    }
  });

  testWidgets('tapping a day and Save returns that date', (tester) async {
    setDesignSize(tester);
    DateTime? result;
    await pumpPicker(tester, onResult: (r) => result = r);

    await tester.tap(find.text('20'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(result, DateTime(2023, 1, 20));
  });

  testWidgets('renders one event dot per event date', (tester) async {
    setDesignSize(tester);
    await pumpPicker(tester);

    final dots = find.byWidgetPredicate(
      (w) =>
          w is Container &&
          (w.decoration as BoxDecoration?)?.shape == BoxShape.circle &&
          (w.decoration as BoxDecoration?)?.color == Brand.primary &&
          w.constraints ==
              const BoxConstraints.tightFor(width: 3.6, height: 3.6),
    );
    expect(dots, findsNWidgets(2));
  });

  testWidgets('next/previous chevrons change the displayed month', (
    tester,
  ) async {
    await pumpPicker(tester);

    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pump();
    expect(find.text('February 2023'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pump();
    expect(find.text('January 2023'), findsOneWidget);
  });

  testWidgets('header toggle opens months view, then years view', (
    tester,
  ) async {
    await pumpPicker(tester);

    await tester.tap(find.text('January 2023'));
    await tester.pump();

    expect(find.text('Jan'), findsOneWidget);
    expect(find.text('Dec'), findsOneWidget);
    expect(find.text('Select Year'), findsOneWidget);

    await tester.tap(find.text('Select Year'));
    await tester.pump();

    expect(find.text('2018 - 2029'), findsOneWidget);
    expect(find.text('2018'), findsOneWidget);
    expect(find.text('2029'), findsOneWidget);

    await tester.tap(find.text('2025'));
    await tester.pump();

    expect(find.text('Select Year'), findsOneWidget);
    expect(find.text('January 2025'), findsOneWidget);
  });

  testWidgets('selecting a month returns to the day grid', (tester) async {
    setDesignSize(tester);
    await pumpPicker(tester);

    await tester.tap(find.text('January 2023'));
    await tester.pump();
    await tester.tap(find.text('Mar'));
    await tester.pump();

    expect(find.text('March 2023'), findsOneWidget);
    expect(find.text('Mo'), findsOneWidget);
  });

  testWidgets('Cancel pops null', (tester) async {
    setDesignSize(tester);
    DateTime? result = DateTime(2000);
    await pumpPicker(tester, onResult: (r) => result = r);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(result, isNull);
  });

  testWidgets('initial date is visually selected', (tester) async {
    setDesignSize(tester);
    await pumpPicker(tester);

    final selectedCell = tester.widget<Container>(
      find
          .ancestor(of: find.text('18'), matching: find.byType(Container))
          .first,
    );
    final decoration = selectedCell.decoration! as BoxDecoration;
    expect(decoration.color, Brand.calendarSelected);
    expect((decoration.border! as Border).top.color, Brand.primary);
  });
}

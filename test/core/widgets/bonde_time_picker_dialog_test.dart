import 'package:bonde/core/widgets/bonde_time_picker_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../helpers/set_design_size.dart';

void main() {
  Future<void> pumpPicker(
    WidgetTester tester, {
    void Function(BondeTimePickerResult?)? onResult,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Align(
            alignment: Alignment.topCenter,
            child: ElevatedButton(
              onPressed: () async {
                final result = await showDialog<BondeTimePickerResult>(
                  context: context,
                  builder: (_) => const BondeTimePickerDialog(),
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

  test('BondeTimePickerResult converts to 24-hour TimeOfDay', () {
    const pm = BondeTimePickerResult(
      hour: 6,
      minute: 28,
      second: 55,
      isAm: false,
    );
    final timeOfDay = pm.toTimeOfDay();
    expect(timeOfDay.hour, 18);
    expect(timeOfDay.minute, 28);

    const am = BondeTimePickerResult(
      hour: 12,
      minute: 0,
      second: 0,
      isAm: true,
    );
    expect(am.toTimeOfDay().hour, 0);
  });

  testWidgets('renders title and the initial wheel values', (tester) async {
    setDesignSize(tester);
    await pumpPicker(tester);

    expect(find.text('Set time'), findsOneWidget);
    for (final label in ['06', '28', '55', 'PM']) {
      expect(find.text(label), findsWidgets);
    }
    expect(find.byType(ListWheelScrollView), findsNWidgets(4));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Save returns the initial selection', (tester) async {
    setDesignSize(tester);
    BondeTimePickerResult? result;
    await pumpPicker(tester, onResult: (r) => result = r);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(
      result,
      const BondeTimePickerResult(hour: 6, minute: 28, second: 55, isAm: false),
    );
  });

  testWidgets('Cancel pops null', (tester) async {
    setDesignSize(tester);
    BondeTimePickerResult? result = const BondeTimePickerResult(
      hour: 1,
      minute: 1,
      second: 1,
      isAm: true,
    );
    await pumpPicker(tester, onResult: (r) => result = r);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(result, isNull);
  });

  testWidgets('scrolling the minute wheel changes the saved value', (
    tester,
  ) async {
    setDesignSize(tester);
    BondeTimePickerResult? result;
    await pumpPicker(tester, onResult: (r) => result = r);

    final wheels = find.byType(ListWheelScrollView);
    await tester.drag(wheels.at(1), const Offset(0, -60), warnIfMissed: false);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.minute, 29);
  });

  testWidgets('scrolling the AM/PM wheel flips the period', (tester) async {
    setDesignSize(tester);
    BondeTimePickerResult? result;
    await pumpPicker(tester, onResult: (r) => result = r);

    final wheels = find.byType(ListWheelScrollView);
    await tester.drag(wheels.at(3), const Offset(0, 200), warnIfMissed: false);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.isAm, isTrue);
  });
}

import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/features/transactions/data/transaction_filter.dart';
import 'package:bonde/features/transactions/presentation/transaction_filter_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/finance_owner_fixture.dart';
import '../../helpers/viewport.dart';

void main() {
  TransactionFilter? result;
  Future<void> open(
    WidgetTester tester, {
    TransactionFilter initial = const TransactionFilter(),
    bool small = false,
  }) async {
    result = null;
    if (small) {
      setConstrainedViewport(tester);
    } else {
      setDesignViewport(tester);
    }
    await tester.pumpWidget(
      ownedFinance(
        MaterialApp(
          theme: BondeTheme.dark(),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  result = await showTransactionFilterSheet(context, initial);
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  testWidgets('apply and reset are visible above the navigation inset', (
    tester,
  ) async {
    await open(tester);
    tester.view.padding = const FakeViewPadding(bottom: 24);
    addTearDown(tester.view.resetPadding);
    await tester.pumpAndSettle();

    expect(find.text('Apply Filter').hitTestable(), findsOneWidget);
    expect(find.text('Reset').hitTestable(), findsOneWidget);
    final reset = tester.getRect(find.widgetWithText(TextButton, 'Reset'));
    final height =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;
    expect(reset.bottom, lessThanOrEqualTo(height - 24));
  });

  testWidgets('apply returns every selected criterion', (tester) async {
    await open(tester);
    await tap(tester, 'Outflow');
    await tap(tester, 'Completed');
    await tap(tester, 'Shopping');
    await tap(tester, 'Apply Filter');
    expect(result!.direction, TransactionDirection.outflow);
    expect(result!.status, TransactionFilterStatus.completed);
    expect(result!.category, TransactionCategory.shopping);
    expect(result!.startDate, null);
  });

  testWidgets('reset clears dates and all restrictions; close discards draft', (
    tester,
  ) async {
    await open(
      tester,
      initial: TransactionFilter(
        startDate: DateTime(2026, 10, 1),
        endDate: DateTime(2026, 10, 16),
        direction: TransactionDirection.inflow,
        status: TransactionFilterStatus.completed,
        category: TransactionCategory.shopping,
      ),
    );
    expect(find.text('01/10/26'), findsOneWidget);
    await tap(tester, 'Reset');
    await tap(tester, 'Apply Filter');
    expect(result!.isDefault, true);
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tap(tester, 'Outflow');
    await tester.ensureVisible(find.byTooltip('Close filter'));
    await tester.tap(find.byTooltip('Close filter'));
    await tester.pumpAndSettle();
    expect(result, null);
  });

  testWidgets('calendar changes dates and invalid range prevents apply', (
    tester,
  ) async {
    await open(
      tester,
      initial: TransactionFilter(
        startDate: DateTime(2026, 10, 16),
        endDate: DateTime(2026, 10, 16),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('End date')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('15'));
    await tap(tester, 'Save');
    expect(
      find.text('End date must be on or after start date.'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<BondeButton>(find.widgetWithText(BondeButton, 'Apply Filter'))
          .onPressed,
      null,
    );
    await tester.tap(find.byKey(const ValueKey('End date')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('17'));
    await tap(tester, 'Save');
    await tap(tester, 'Apply Filter');
    expect(result!.endDate, DateTime(2026, 10, 17));
  });

  testWidgets(
    'two-column layout wraps and scrolls on small screens with large text',
    (tester) async {
      await open(tester, small: true);
      await tap(tester, 'Bill & utilities');
      await tap(tester, 'Apply Filter');
      expect(result!.category, TransactionCategory.utilities);
      expect(tester.takeException(), null);
    },
  );
}

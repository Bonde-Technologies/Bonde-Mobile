import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_amount.dart';
import 'package:bonde/features/transactions/data/transaction_record.dart';
import 'package:bonde/features/transactions/presentation/transaction_receipt_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../helpers/viewport.dart';
import 'transaction_samples.dart';

void main() {
  for (final amount in ['125000.50', '-9999999999.99']) {
    for (final exporting in [false, true]) {
      testWidgets(
        '$amount: complete receipt amount at 320px/200%, exporting=$exporting',
        (t) async {
          setViewport(t, const Size(320, 568));
          setTextScale(t, 2);
          final record = TransactionRecord.fromJson({
            ...transactionJson(),
            'amount': amount,
          });
          await t.pumpWidget(
            MaterialApp(
              theme: BondeTheme.dark(),
              home: Scaffold(
                body: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: TransactionReceiptPaper(
                      transaction: record,
                      exporting: exporting,
                    ),
                  ),
                ),
              ),
            ),
          );
          await t.pumpAndSettle();
          final mainAmount = find.text(record.formattedAmount).first;
          expect(t.widget<Text>(mainAmount).softWrap, false);
          if (exporting) {
            expect(find.byType(BondeAmount), findsNothing);
            expect(t.widget<Text>(mainAmount).textScaler, TextScaler.noScaling);
            expect(
              find.ancestor(of: mainAmount, matching: find.byType(FittedBox)),
              findsOneWidget,
            );
          } else {
            expect(find.byType(BondeAmount), findsOneWidget);
            expect(
              MediaQuery.textScalerOf(t.element(mainAmount)).scale(10),
              20,
            );
          }
          expect(t.takeException(), isNull);
        },
      );
    }
  }
}

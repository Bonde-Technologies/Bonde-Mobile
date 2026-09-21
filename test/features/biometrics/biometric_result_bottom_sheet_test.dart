import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/biometrics/presentation/widgets/biometric_result_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/set_design_size.dart';

void main() {
  Future<void> pumpSheet(
    WidgetTester tester, {
    required bool isSuccess,
    VoidCallback? onPrimary,
  }) async {
    setDesignSize(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: BondeTheme.dark(),
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () => BiometricResultBottomSheet.show(
                  context,
                  isSuccess: isSuccess,
                  onPrimaryAction: onPrimary ?? () {},
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'success variant renders title, body, check badge and badge row',
    (tester) async {
      await pumpSheet(tester, isSuccess: true);

      expect(find.text('Biometrics Enabled'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);
      expect(find.byIcon(Icons.check), findsOneWidget);
      expect(find.byIcon(Icons.close), findsOneWidget);
      expect(
        find.text('Biometrics active for secure transactions'),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('biometric-sheet-close')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'failure variant renders title, body and Retry without the badge row',
    (tester) async {
      await pumpSheet(tester, isSuccess: false);

      expect(find.text('Biometrics Failed'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.byIcon(Icons.check), findsNothing);
      // Close X + failure badge icon.
      expect(find.byIcon(Icons.close), findsNWidgets(2));
      expect(
        find.text('Biometrics active for secure transactions'),
        findsNothing,
      );
    },
  );

  testWidgets('primary action runs the callback and dismisses the sheet', (
    tester,
  ) async {
    var acted = false;
    await pumpSheet(tester, isSuccess: true, onPrimary: () => acted = true);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(acted, isTrue);
    expect(find.text('Biometrics Enabled'), findsNothing);
    expect(find.text('open'), findsOneWidget);
  });
}

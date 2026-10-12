import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/set_design_size.dart';

void main() {
  for (final type in FeedbackType.values) {
    testWidgets('$type toast uses the global snackbar and preserves severity', (
      tester,
    ) async {
      setDesignSize(tester);
      await tester.pumpWidget(
        MaterialApp(
          theme: BondeTheme.dark(),
          scaffoldMessengerKey: AppGlobals.scaffoldMessengerKey,
          home: const Scaffold(body: SizedBox.expand()),
        ),
      );

      UiFeedbackService().showToast('Shared feedback', type: type);
      await tester.pumpAndSettle();

      final snackbar = tester.widget<BondeSnackBar>(find.byType(BondeSnackBar));
      expect(snackbar.message, 'Shared feedback');
      expect(snackbar.type, type);
      expect(find.text('Shared feedback'), findsOneWidget);

      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.byType(BondeSnackBar), findsNothing);
    });
  }
}

import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('tapping outside a focused text field dismisses focus', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: BondeTheme.dark(),
        home: BondeScaffold(body: TextField(focusNode: focus)),
      ),
    );

    // Tapping the field itself focuses it (the outer dismiss gesture must not
    // steal the tap).
    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(focus.hasFocus, isTrue);

    // Tapping empty screen space dismisses focus.
    await tester.tapAt(const Offset(20, 200));
    await tester.pump();
    expect(focus.hasFocus, isFalse);
  });
}

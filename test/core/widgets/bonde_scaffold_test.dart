import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_back_button.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/set_design_size.dart';

void main() {
  testWidgets('headers center titles and use the shared rounded back control', (
    tester,
  ) async {
    setDesignSize(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: BondeTheme.dark(),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => BondeScaffold(
                    title: 'Settings',
                    actions: [
                      IconButton(
                        onPressed: () {},
                        icon: const Icon(Icons.more_horiz),
                      ),
                    ],
                    body: const SizedBox.shrink(),
                  ),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final appBar = tester.widget<AppBar>(find.byType(AppBar));
    expect(appBar.centerTitle, isTrue);
    expect(
      tester.getCenter(find.text('Settings')).dx,
      closeTo(tester.getCenter(find.byType(AppBar)).dx, 0.1),
    );
    final icon = tester.widget<IconButton>(
      find.descendant(
        of: find.byType(BondeBackButton),
        matching: find.byType(IconButton),
      ),
    );
    expect(icon.style!.backgroundColor!.resolve({}), Brand.surfaceContainer);
    expect(find.byIcon(Icons.arrow_back_ios_new), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Open'), findsOneWidget);
    expect(find.text('Settings'), findsNothing);
  });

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

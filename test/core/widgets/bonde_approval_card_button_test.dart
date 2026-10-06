import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_approval_card_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(
    theme: BondeTheme.dark(),
    home: Scaffold(body: Center(child: child)),
  );

  Color? fillOf(ButtonStyleButton button) =>
      button.style?.backgroundColor?.resolve(<WidgetState>{});

  Color? sideColorOf(ButtonStyleButton button) =>
      button.style?.side?.resolve(<WidgetState>{})?.color;

  testWidgets('renders default labels per variant', (tester) async {
    await tester.pumpWidget(
      wrap(
        const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BondeApprovalCardButton.solid(onPressed: null),
            BondeApprovalCardButton.subtle(onPressed: null),
            BondeApprovalCardButton.destructive(onPressed: null),
          ],
        ),
      ),
    );

    expect(find.text('Approve'), findsNWidgets(2));
    expect(find.text('Reject'), findsOneWidget);
  });

  testWidgets('renders a custom label', (tester) async {
    await tester.pumpWidget(
      wrap(
        BondeApprovalCardButton.solid(
          onPressed: () {},
          label: 'Confirm Payment',
        ),
      ),
    );

    expect(find.text('Confirm Payment'), findsOneWidget);
    expect(find.text('Approve'), findsNothing);
  });

  testWidgets('solid uses brand primary fill', (tester) async {
    await tester.pumpWidget(
      wrap(BondeApprovalCardButton.solid(onPressed: () {})),
    );

    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(fillOf(button), Brand.primary);
  });

  testWidgets('subtle uses translucent fill and border', (tester) async {
    await tester.pumpWidget(
      wrap(BondeApprovalCardButton.subtle(onPressed: () {})),
    );

    final button = tester.widget<OutlinedButton>(find.byType(OutlinedButton));
    expect(fillOf(button), Brand.fieldFill);
    expect(sideColorOf(button), Brand.fieldBorder);
  });

  testWidgets('destructive uses red fill and border', (tester) async {
    await tester.pumpWidget(
      wrap(BondeApprovalCardButton.destructive(onPressed: () {})),
    );

    final button = tester.widget<OutlinedButton>(find.byType(OutlinedButton));
    expect(fillOf(button), Brand.rejectFill);
    expect(sideColorOf(button), Brand.rejectBorder);
  });

  testWidgets('fires onPressed when tapped', (tester) async {
    var pressed = false;
    await tester.pumpWidget(
      wrap(BondeApprovalCardButton.solid(onPressed: () => pressed = true)),
    );

    await tester.tap(find.text('Approve'));
    expect(pressed, isTrue);
  });

  testWidgets('shows spinner while loading and suppresses taps', (
    tester,
  ) async {
    var pressed = false;
    await tester.pumpWidget(
      wrap(
        BondeApprovalCardButton.solid(
          onPressed: () => pressed = true,
          isLoading: true,
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.tap(find.text('Approve'));
    expect(pressed, isFalse);
  });

  testWidgets('is disabled when onPressed is null', (tester) async {
    await tester.pumpWidget(
      wrap(const BondeApprovalCardButton.solid(onPressed: null)),
    );

    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);

    await tester.tap(find.text('Approve'), warnIfMissed: false);
    expect(tester.takeException(), isNull);
  });

  testWidgets('expanded false sizes intrinsically', (tester) async {
    await tester.pumpWidget(
      wrap(BondeApprovalCardButton.solid(onPressed: () {}, expanded: false)),
    );
    await tester.pump();

    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    final minSize = button.style?.minimumSize?.resolve(<WidgetState>{});
    expect(minSize?.width, 0);
  });
}

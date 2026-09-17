import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(
    theme: BondeTheme.dark(),
    home: Scaffold(body: Center(child: child)),
  );

  testWidgets('multiline constructor creates an auto-height textarea', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(BondeTextField.multiline(controller: TextEditingController())),
    );

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.maxLines, 6);
    expect(field.minLines, 3);
    expect(field.textInputAction, TextInputAction.newline);
    expect(field.textAlignVertical, TextAlignVertical.top);
  });

  testWidgets('emailOrPhone sets hint, keyboard and mail icon', (tester) async {
    await tester.pumpWidget(
      wrap(BondeTextField.emailOrPhone(controller: TextEditingController())),
    );

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.keyboardType, TextInputType.emailAddress);
    expect(find.text('Email or Phone Number'), findsOneWidget);
    expect(find.byIcon(Icons.mail_outline_rounded), findsOneWidget);
  });

  testWidgets('name sets hint, keyboard and person icon', (tester) async {
    await tester.pumpWidget(
      wrap(BondeTextField.name(controller: TextEditingController())),
    );

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.keyboardType, TextInputType.name);
    expect(find.text('Name'), findsOneWidget);
    expect(find.byIcon(Icons.person_outline_rounded), findsOneWidget);
  });

  testWidgets('password constructor obscures and toggles visibility', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        BondeTextField.password(
          controller: TextEditingController(text: 'secret'),
        ),
      ),
    );

    var field = tester.widget<TextField>(find.byType(TextField));
    expect(field.obscureText, isTrue);
    expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
    expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);

    await tester.tap(find.byIcon(Icons.visibility_off_outlined));
    await tester.pump();

    field = tester.widget<TextField>(find.byType(TextField));
    expect(field.obscureText, isFalse);
    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
  });
}

import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/asset_mock.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(
    theme: BondeTheme.dark(),
    home: Scaffold(body: Center(child: child)),
  );

  Finder assetIcon(String asset) => find.byWidgetPredicate(
    (w) =>
        w is Image &&
        w.image is AssetImage &&
        (w.image as AssetImage).assetName == asset,
  );

  testWidgets('long validation messages wrap without truncation', (
    tester,
  ) async {
    mockImageAssets(tester);
    await tester.pumpWidget(
      wrap(
        SizedBox(
          width: 280,
          child: BondeTextField(
            controller: TextEditingController(),
            errorText:
                'Enter a valid international phone number, e.g. +2348012345678',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final error = tester.widget<Text>(
      find.textContaining('Enter a valid international'),
    );
    expect(error.maxLines, 3);
    expect(tester.takeException(), isNull);
  });

  testWidgets('multiline constructor creates an auto-height textarea', (
    tester,
  ) async {
    mockImageAssets(tester);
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
    mockImageAssets(tester);
    await tester.pumpWidget(
      wrap(BondeTextField.emailOrPhone(controller: TextEditingController())),
    );

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.keyboardType, TextInputType.emailAddress);
    expect(find.text('Email or Phone Number'), findsOneWidget);
    expect(assetIcon('assets/icons/input/email.png'), findsOneWidget);
  });

  testWidgets('name sets hint, keyboard and person icon', (tester) async {
    mockImageAssets(tester);
    await tester.pumpWidget(
      wrap(BondeTextField.name(controller: TextEditingController())),
    );

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.keyboardType, TextInputType.name);
    expect(find.text('Name'), findsOneWidget);
    expect(assetIcon('assets/icons/input/user.png'), findsOneWidget);
  });

  testWidgets('password constructor obscures and toggles visibility', (
    tester,
  ) async {
    mockImageAssets(tester);
    await tester.pumpWidget(
      wrap(
        BondeTextField.password(
          controller: TextEditingController(text: 'secret'),
        ),
      ),
    );

    var field = tester.widget<TextField>(find.byType(TextField));
    expect(field.obscureText, isTrue);
    expect(assetIcon('assets/icons/input/padlock.png'), findsOneWidget);
    expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);

    await tester.tap(find.byIcon(Icons.visibility_off_outlined));
    await tester.pump();

    field = tester.widget<TextField>(find.byType(TextField));
    expect(field.obscureText, isFalse);
    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
  });
}

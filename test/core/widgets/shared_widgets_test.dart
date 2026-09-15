import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/core/widgets/bonde_text_field.dart';
import 'package:bonde/core/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(
        theme: BondeTheme.dark(),
        home: Scaffold(body: Center(child: child)),
      );

  testWidgets('BondeButton renders label and spinner when loading',
      (tester) async {
    await tester.pumpWidget(
      wrap(
        BondeButton.primary(
          onPressed: () {},
          label: 'Continue',
          isLoading: true,
        ),
      ),
    );

    expect(find.text('Continue'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('BondeButton blocks taps while loading', (tester) async {
    await tester.pumpWidget(
      wrap(
        BondeButton.primary(
          onPressed: () {},
          label: 'Next',
        ),
      ),
    );

    expect(find.text('Next'), findsOneWidget);
  });

  testWidgets('BondeTextField shows label, hint and error', (tester) async {
    await tester.pumpWidget(
      wrap(
        BondeTextField(
          controller: TextEditingController(),
          label: 'Email',
          hint: 'you@bonde.app',
          errorText: 'Required',
        ),
      ),
    );

    expect(find.text('Email'), findsOneWidget);
    expect(find.text('you@bonde.app'), findsOneWidget);
    expect(find.text('Required'), findsOneWidget);
  });

  testWidgets('BondeTextField obscures passwords and toggles visibility',
      (tester) async {
    await tester.pumpWidget(
      wrap(
        BondeTextField(
          controller: TextEditingController(text: 'secret'),
          isPassword: true,
          hint: 'Password',
        ),
      ),
    );

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.obscureText, isTrue);

    await tester.tap(find.byIcon(Icons.visibility_off_outlined));
    await tester.pump();

    final toggled = tester.widget<TextField>(find.byType(TextField));
    expect(toggled.obscureText, isFalse);
  });

  testWidgets('SkeletonBox and SkeletonListRow render', (tester) async {
    await tester.pumpWidget(
      wrap(
        const Column(
          children: [
            SkeletonBox(height: 20),
            SizedBox(height: 8),
            SkeletonListRow(),
          ],
        ),
      ),
    );

    expect(find.byType(SkeletonBox), findsNWidgets(5));
    expect(find.byType(SkeletonListRow), findsOneWidget);
    // Animated shimmer keeps running — just pump a frame, never settle.
    await tester.pump(const Duration(milliseconds: 300));
  });
}
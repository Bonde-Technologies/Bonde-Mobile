import 'package:bonde/features/onboarding/presentation/splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/asset_mock.dart';

void main() {
  testWidgets('fires onFinished once the entrance animation completes', (
    tester,
  ) async {
    mockImageAssets(tester);
    var finished = false;
    await tester.pumpWidget(
      MaterialApp(
        home: SplashScreen(onFinished: () => finished = true),
      ),
    );

    expect(finished, isFalse);

    await tester.pump(const Duration(milliseconds: 2600));
    await tester.pumpAndSettle();

    expect(finished, isTrue);
    expect(tester.takeException(), isNull);
  });
}
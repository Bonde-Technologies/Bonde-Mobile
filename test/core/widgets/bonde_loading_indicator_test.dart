import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_loading_indicator.dart';
import 'package:bonde/core/widgets/loading_view.dart';
import 'package:bonde/core/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/asset_mock.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(
    theme: BondeTheme.dark(),
    home: Scaffold(body: child),
  );

  testWidgets('renders the app icon pulse and an optional label', (
    tester,
  ) async {
    mockImageAssets(tester);

    await tester.pumpWidget(
      wrap(const BondeLoadingIndicator(label: 'Loading your wallet')),
    );
    await tester.pump();

    expect(find.byType(BondeLoadingIndicator), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    expect(find.text('Loading your wallet'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Animation is repeating — advance a frame, never settle.
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
  });

  testWidgets('renders with no label', (tester) async {
    mockImageAssets(tester);

    await tester.pumpWidget(wrap(const BondeLoadingIndicator()));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byType(Image), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('LoadingView uses skeleton rows', (tester) async {
    mockImageAssets(tester);

    await tester.pumpWidget(wrap(const LoadingView()));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byType(SkeletonListRow), findsNWidgets(4));
    expect(find.byType(BondeLoadingIndicator), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

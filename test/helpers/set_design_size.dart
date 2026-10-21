import 'package:bonde/core/utils/responsive.dart';
import 'package:flutter_test/flutter_test.dart';

/// Runs [tester] on Bonde's design-size surface with the standard compact
/// density, without any additional scaling from a smaller viewport.
///
/// Call at the start of a `testWidgets` body, before `pumpWidget`.
void setDesignSize(WidgetTester tester) {
  tester.view.physicalSize = BondeMetrics.designSize;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

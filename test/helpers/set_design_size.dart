import 'package:bonde/core/utils/responsive.dart';
import 'package:flutter_test/flutter_test.dart';

/// Runs [tester] on Bonde's design-size surface so responsive scale factors
/// (`dsW/dsH/dsR/dsSp`) are all 1.0 and widgets render "true to the design".
///
/// Call at the start of a `testWidgets` body, before `pumpWidget`.
void setDesignSize(WidgetTester tester) {
  tester.view.physicalSize = BondeMetrics.designSize;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

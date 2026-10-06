import 'package:bonde/core/utils/responsive.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Viewports smaller or larger than the design size.
///
/// [BondeMetrics] derives every `ds*` scale factor from a device size that is
/// *clamped* (see `_cappedSize`): width to 320..520, height to 568..932. Below
/// those floors the scale stops shrinking while the real viewport keeps
/// shrinking, so a screen that is comfortable at the design size can still
/// overflow on a short device. These are the sizes that expose that.
const List<({String label, Size size})> kConstrainedViewports = [
  (label: 'iPhone SE (smallest supported)', size: Size(320, 568)),
  (label: 'small Android', size: Size(360, 640)),
  (label: 'short/landscape phone', size: Size(640, 360)),
];

/// System font scales worth checking.
///
/// Text grows with the platform text scale, but the boxes around it are sized
/// with `dsW`/`dsH`, which only follow the viewport. A large font is therefore
/// the most likely way for a screen to overflow while still looking correct at
/// scale 1.0.
const List<({String label, double scale})> kTextScales = [
  (label: 'large', scale: 1.3),
  (label: 'largest', scale: 1.6),
  (label: 'accessibility', scale: 2.0),
];

/// Pins the surface to [size] for the duration of the test.
///
/// Replaces the direct `tester.view.physicalSize` assignments so that the
/// device pixel ratio and the tear-down reset are always handled together.
void setViewport(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

/// Pins the surface to Bonde's design size (390x844).
///
/// This is the happy path. A screen that only ever passes at this size has not
/// been tested for overflow — see [kConstrainedViewports].
void setDesignViewport(WidgetTester tester) =>
    setViewport(tester, BondeMetrics.designSize);

/// Applies a system font scale for the duration of the test.
void setTextScale(WidgetTester tester, double scale) {
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// Convenience for the common worst case: a small screen at a large font.
void setConstrainedViewport(
  WidgetTester tester, {
  Size size = const Size(320, 568),
  double textScale = 1.6,
}) {
  setViewport(tester, size);
  setTextScale(tester, textScale);
}

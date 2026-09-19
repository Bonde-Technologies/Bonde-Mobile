import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Design-baseline, capped scaling for Bonde.
///
/// All layout is authored against [designSize] (390×844). These helpers map
/// those values to the running device while keeping the scale factor bounded:
/// below [minRealWidth]/[minRealHeight] (the smallest supported phone) or above
/// [maxRealWidth]/[maxRealHeight] (tablets, large foldables) the factor
/// freezes. Components therefore render true to the design on the design
/// phone, adapt down to a 320dp-wide device, and never balloon into tablet
/// sizes.
///
/// Shared widgets must size themselves through these helpers (via the
/// [BondeResponsive] extension) instead of raw literals. Safe areas and
/// system insets should keep using [MediaQuery] directly.
abstract final class BondeMetrics {
  BondeMetrics._();

  /// The device Bonde UI is designed for.
  static const Size designSize = Size(390, 844);

  /// Narrowest fully-supported device (iPhone SE class).
  static const double minRealWidth = 320;

  /// Beyond this width the scale factor stops growing.
  static const double maxRealWidth = 520;

  static const double minRealHeight = 568;
  static const double maxRealHeight = 932;

  /// Page content is capped to this width on wide screens.
  static const double maxContentWidth = 600;

  static Size _deviceSize(BuildContext? context) {
    final Size? size = context == null
        ? null
        : MediaQuery.maybeOf(context)?.size;
    return size ?? designSize;
  }

  static Size _cappedSize(BuildContext context) => Size(
    _deviceSize(context).width.clamp(minRealWidth, maxRealWidth),
    _deviceSize(context).height.clamp(minRealHeight, maxRealHeight),
  );

  static double _scaleWidth(BuildContext context) =>
      _cappedSize(context).width / designSize.width;

  static double _scaleHeight(BuildContext context) =>
      _cappedSize(context).height / designSize.height;

  /// Radius scale keeps round shapes round (uses the smaller axis).
  static double _scaleRadius(BuildContext context) =>
      math.min(_scaleWidth(context), _scaleHeight(context));

  /// Scales a horizontal dimension authored in design dp.
  static double w(BuildContext context, double dp) =>
      dp * _scaleWidth(context);

  /// Scales a vertical dimension authored in design dp.
  static double h(BuildContext context, double dp) =>
      dp * _scaleHeight(context);

  /// Scales radii/corners/spacing authored in design dp.
  static double r(BuildContext context, double dp) =>
      dp * _scaleRadius(context);

  /// Scales a font size authored in design dp.
  static double sp(BuildContext context, double dp) =>
      dp * _scaleWidth(context);

  /// True on wide screens (tablets / big foldables) where content should be
  /// centered and constrained to [maxContentWidth].
  static bool isTablet(BuildContext context) =>
      _deviceSize(context).width >= maxContentWidth;
}

/// Readable shorthand for [BondeMetrics] inside build methods:
/// `context.dsW(200)`, `context.dsSp(14)`, `context.dsR(28)`, etc.
extension BondeResponsive on BuildContext {
  double dsW(double dp) => BondeMetrics.w(this, dp);
  double dsH(double dp) => BondeMetrics.h(this, dp);
  double dsR(double dp) => BondeMetrics.r(this, dp);
  double dsSp(double dp) => BondeMetrics.sp(this, dp);
}
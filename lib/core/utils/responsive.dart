import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Design-baseline, capped scaling for Bonde.
///
/// Layout is authored against [designSize] (390×844), then rendered at
/// [compactScale] to keep the original proportions with less visual bulk.
/// Smaller phones still adapt down; larger phones and tablets gain room
/// instead of enlarging every component. Typography keeps a readable floor
/// and leaves the platform's accessibility text scaling untouched.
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

  /// Compact density shared by typography, spacing, icons and surfaces.
  static const double compactScale = 0.9;

  /// Beyond the design viewport, components stop growing.
  static const double maxRealWidth = 390;

  static const double minRealHeight = 568;
  static const double maxRealHeight = 844;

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
      _cappedSize(context).width / designSize.width * compactScale;

  static double _scaleHeight(BuildContext context) =>
      _cappedSize(context).height / designSize.height * compactScale;

  /// Radius scale keeps round shapes round (uses the smaller axis).
  static double _scaleRadius(BuildContext context) =>
      math.min(_scaleWidth(context), _scaleHeight(context));

  /// Scales a horizontal dimension authored in design dp.
  static double w(BuildContext context, double dp) => dp * _scaleWidth(context);

  /// Scales a vertical dimension authored in design dp.
  static double h(BuildContext context, double dp) =>
      dp * _scaleHeight(context);

  /// Scales radii/corners/spacing authored in design dp.
  static double r(BuildContext context, double dp) =>
      dp * _scaleRadius(context);

  /// Compacts larger type while preserving existing small captions.
  static double compactFontSize(double dp) =>
      math.min(dp, math.max(12, dp * compactScale));

  /// Main bottom-sheet illustrations stay prominent at compact UI density.
  /// Use width alone so short screens keep the same icon proportions.
  static double sheetIconSize(BuildContext context) =>
      (112 * _cappedSize(context).width / designSize.width).clamp(96, 112);

  /// Scales type independently of layout so small labels remain readable.
  static double sp(BuildContext context, double dp) => math.max(
    math.min(dp, 12),
    compactFontSize(dp) * (_cappedSize(context).width / designSize.width),
  );

  /// The platform font scale as a plain multiplier (1.0 at the system default).
  ///
  /// Flutter applies this to text automatically; nothing in the `ds*` layout
  /// helpers accounts for it, so any fixed height that has to contain text
  /// must be multiplied by it or the text outgrows its box.
  static double textScale(BuildContext context) =>
      MediaQuery.maybeTextScalerOf(context)?.scale(1.0) ?? 1.0;

  /// A height large enough to contain one line of [fontSize] at the current
  /// platform font scale, plus [verticalPadding].
  ///
  /// [fontSize] is authored in design dp and is scaled by width like any other
  /// font size here. The line box is approximated at 1.25em, which covers the
  /// default text themes in this app without measuring a laid-out string.
  static double fitTextHeight(
    BuildContext context,
    double fontSize, {
    double verticalPadding = 16,
  }) {
    final double effective = sp(context, fontSize) * textScale(context);
    return effective * 1.25 + h(context, verticalPadding);
  }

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

  /// The platform font scale as a plain multiplier (1.0 at the default).
  ///
  /// Text is scaled by `MediaQuery` automatically, but the boxes around it are
  /// sized with the `ds*` helpers, which only follow the viewport. This is the
  /// factor that reconciles the two: multiply any fixed height that has to
  /// accommodate text by it, or the text outgrows its box.
  double get textScale => BondeMetrics.textScale(this);

  /// A height that is guaranteed to fit one line of [fontSize] at the current
  /// platform font scale, plus [verticalPadding].
  ///
  /// Use for anything that must contain text at an exact height — buttons,
  /// badges, chips. A fixed `Size.fromHeight(...)` cannot do this: it is
  /// authored against the default font and clips as soon as the OS font grows.
  double fitTextHeight(double fontSize, {double verticalPadding = 16}) =>
      BondeMetrics.fitTextHeight(
        this,
        fontSize,
        verticalPadding: verticalPadding,
      );
}

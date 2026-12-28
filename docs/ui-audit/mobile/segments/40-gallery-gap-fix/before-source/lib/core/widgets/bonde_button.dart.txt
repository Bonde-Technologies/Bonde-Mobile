import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../utils/responsive.dart';
import 'bonde_processing_scope.dart';

/// Primary action button for Bonde.
///
/// Variants: `primary` (brand orange), `outlined`, `text`. Shows an inline
/// spinner while [isLoading] and blocks taps while loading or disabled.
///
/// ## Text containment
///
/// The label is guaranteed to stay inside the button at any platform font
/// scale and on any viewport:
///
///  * the button's minimum height is derived from the *scaled* font size
///    ([BondeMetrics.fitTextHeight]) rather than a fixed pixel height, so the
///    label can never be clipped vertically;
///  * the label is wrapped in a [FittedBox] that scales it down when it is too
///    wide, instead of truncating it with an ellipsis. A truncated label reads
///    as a different, shorter action, which is worse than slightly smaller
///    text — and a button that clips its own label is worse still.
class BondeButton extends StatelessWidget {
  const BondeButton.primary({
    super.key,
    required this.onPressed,
    required this.label,
    this.isLoading = false,
    this.showProcessing = true,
    this.icon,
    this.leading,
    this.borderRadius,
    this.backgroundColor,
    this.foregroundColor,
    this.borderColor,
    this.expanded = true,
    this.labelFontSize = _labelSize,
  }) : _variant = _BondeButtonVariant.primary;

  const BondeButton.outlined({
    super.key,
    required this.onPressed,
    required this.label,
    this.isLoading = false,
    this.showProcessing = true,
    this.icon,
    this.leading,
    this.borderRadius,
    this.backgroundColor,
    this.foregroundColor,
    this.borderColor,
    this.expanded = true,
    this.labelFontSize = _labelSize,
  }) : _variant = _BondeButtonVariant.outlined;

  const BondeButton.text({
    super.key,
    required this.onPressed,
    required this.label,
    this.isLoading = false,
    this.showProcessing = true,
    this.icon,
    this.leading,
    this.borderRadius,
    this.backgroundColor,
    this.foregroundColor,
    this.borderColor,
    this.expanded = false,
    this.labelFontSize = _labelSize,
  }) : _variant = _BondeButtonVariant.text;

  final VoidCallback? onPressed;
  final String label;
  final bool isLoading;

  /// Whether loading also displays the app-wide processing overlay.
  final bool showProcessing;
  final IconData? icon;
  final Widget? leading;
  final double? borderRadius;
  final Color? backgroundColor, foregroundColor, borderColor;
  final bool expanded;
  final double labelFontSize;
  final _BondeButtonVariant _variant;

  /// Font size the label is authored at. Matches the button themes in
  /// `app_theme.dart` so inheriting the theme colour still applies.
  static const double _labelSize = 16;

  /// Vertical breathing room around the label, in design dp.
  static const double _verticalPadding = 8;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null && !isLoading;

    final double height = context.fitTextHeight(
      labelFontSize,
      verticalPadding: _verticalPadding * 2,
    );

    // The spinner is square, so it must scale with width, not height.
    final double indicatorSize = context.dsW(20);

    final Widget child = Row(
      mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        if (isLoading) ...[
          SizedBox(
            width: indicatorSize,
            height: indicatorSize,
            child: const CircularProgressIndicator(strokeWidth: 2.4),
          ),
          SizedBox(width: context.dsW(10)),
        ] else if (leading != null) ...[
          leading!,
          SizedBox(width: context.dsW(8)),
        ] else if (icon != null) ...[
          Icon(icon, size: indicatorSize),
          SizedBox(width: context.dsW(8)),
        ],
        Flexible(
          child: FittedBox(
            // Scale down rather than truncate. `scaleDown` never enlarges, so
            // a short label keeps its intended size.
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: context.dsSp(labelFontSize),
                fontFamily: Theme.of(context).textTheme.labelLarge?.fontFamily,
              ),
            ),
          ),
        ),
      ],
    );

    // Only the *minimum* grows with the font: a label that fits keeps the
    // compact height it has at the default scale, so this changes nothing for
    // the common case.
    final Size minimumSize = Size(
      0,
      math.max(kMinInteractiveDimension, height),
    );
    final EdgeInsets padding = EdgeInsets.symmetric(
      horizontal: context.dsW(expanded ? 20 : 12),
      vertical: context.dsH(_verticalPadding),
    );

    final shape = borderRadius == null
        ? null
        : RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(context.dsR(borderRadius!)),
          );
    return BondeProcessingScope(
      isProcessing: isLoading && showProcessing,
      child: switch (_variant) {
        _BondeButtonVariant.primary => FilledButton(
          onPressed: enabled ? onPressed : null,
          style: FilledButton.styleFrom(
            backgroundColor: backgroundColor,
            foregroundColor: foregroundColor,
            shape: shape,
            minimumSize: minimumSize,
            padding: padding,
          ),
          child: child,
        ),
        _BondeButtonVariant.outlined => OutlinedButton(
          onPressed: enabled ? onPressed : null,
          style: OutlinedButton.styleFrom(
            backgroundColor: backgroundColor,
            foregroundColor: foregroundColor,
            shape: shape,
            side: borderColor == null ? null : BorderSide(color: borderColor!),
            minimumSize: minimumSize,
            padding: padding,
          ),
          child: child,
        ),
        _BondeButtonVariant.text => TextButton(
          onPressed: enabled ? onPressed : null,
          style: TextButton.styleFrom(
            foregroundColor: foregroundColor ?? Brand.primary,
            backgroundColor: backgroundColor,
            shape: shape,
            minimumSize: minimumSize,
            padding: padding,
          ),
          child: child,
        ),
      },
    );
  }
}

enum _BondeButtonVariant { primary, outlined, text }

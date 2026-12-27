import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../utils/responsive.dart';
import 'bonde_processing_scope.dart';

/// Primary action button for Bonde.
///
/// Variants: `primary` (brand orange), `outlined`, `text`. Shows an inline
/// spinner while [isLoading] and blocks taps while loading or disabled.
///
/// Labels wrap at the requested OS text scale. The reference baseline is
/// 56px; longer labels grow the button instead of being scaled down.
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
  static const double _verticalPadding = 16;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null && !isLoading;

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
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: labelFontSize,
              height: 1.25,
              fontWeight: FontWeight.w600,
              fontFamily: 'Geist',
              fontFamilyFallback: const ['Inter'],
            ),
          ),
        ),
      ],
    );

    final Size minimumSize = Size(
      0,
      _variant == _BondeButtonVariant.text ? 48 : 56,
    );
    final EdgeInsets padding = EdgeInsets.symmetric(
      horizontal: expanded ? 20 : 12,
      vertical: _verticalPadding,
    );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(borderRadius ?? 28),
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

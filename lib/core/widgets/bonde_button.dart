import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// Primary action button for Bonde.
///
/// Variants: `primary` (brand orange), `outlined`, `text`. Shows an inline
/// spinner while [isLoading] and blocks taps while loading or disabled.
class BondeButton extends StatelessWidget {
  const BondeButton.primary({
    super.key,
    required this.onPressed,
    required this.label,
    this.isLoading = false,
    this.icon,
    this.expanded = true,
  }) : _variant = _BondeButtonVariant.primary;

  const BondeButton.outlined({
    super.key,
    required this.onPressed,
    required this.label,
    this.isLoading = false,
    this.icon,
    this.expanded = true,
  }) : _variant = _BondeButtonVariant.outlined;

  const BondeButton.text({
    super.key,
    required this.onPressed,
    required this.label,
    this.isLoading = false,
    this.icon,
    this.expanded = false,
  }) : _variant = _BondeButtonVariant.text;

  final VoidCallback? onPressed;
  final String label;
  final bool isLoading;
  final IconData? icon;
  final bool expanded;
  final _BondeButtonVariant _variant;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;

    final child = Row(
      mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading) ...[
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2.4),
          ),
          const SizedBox(width: 10),
        ] else if (icon != null) ...[
          Icon(icon, size: 20),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );

    return switch (_variant) {
      _BondeButtonVariant.primary => FilledButton(
        onPressed: enabled ? onPressed : null,
        child: child,
      ),
      _BondeButtonVariant.outlined => OutlinedButton(
        onPressed: enabled ? onPressed : null,
        child: child,
      ),
      _BondeButtonVariant.text => TextButton(
        onPressed: enabled ? onPressed : null,
        style: TextButton.styleFrom(
          foregroundColor: Brand.primary,
          minimumSize: const Size(48, 40),
        ),
        child: child,
      ),
    };
  }
}

enum _BondeButtonVariant { primary, outlined, text }

import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// Approval-card action button used on cards/sheets to confirm, decline or
/// neutralize an action. Three tonal variants backed by an enum:
/// - [BondeApprovalCardButton.solid] — solid brand fill (primary action)
/// - [BondeApprovalCardButton.subtle] — translucent white outline
/// - [BondeApprovalCardButton.destructive] — translucent red (decline)
///
/// Supports an optional leading [icon], an inline [isLoading] spinner (taps
/// are suppressed while loading), a disabled state via null [onPressed] and
/// [expanded] full-width vs intrinsic sizing.
class BondeApprovalCardButton extends StatelessWidget {
  const BondeApprovalCardButton.solid({
    super.key,
    this.onPressed,
    this.label = 'Approve',
    this.icon,
    this.isLoading = false,
    this.expanded = true,
  }) : _variant = _BondeApprovalVariant.solid;

  const BondeApprovalCardButton.subtle({
    super.key,
    this.onPressed,
    this.label = 'Approve',
    this.icon,
    this.isLoading = false,
    this.expanded = true,
  }) : _variant = _BondeApprovalVariant.subtle;

  const BondeApprovalCardButton.destructive({
    super.key,
    this.onPressed,
    this.label = 'Reject',
    this.icon,
    this.isLoading = false,
    this.expanded = true,
  }) : _variant = _BondeApprovalVariant.destructive;

  final VoidCallback? onPressed;
  final String label;
  final IconData? icon;
  final bool isLoading;
  final bool expanded;
  final _BondeApprovalVariant _variant;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;

    final child = Row(
      mainAxisSize: mainAxisSize(expanded),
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
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );

    const double radius = 16;
    const minSize = Size(0, 52);
    final style = ButtonStyle(
      minimumSize: WidgetStateProperty.all(
        expanded ? const Size(double.infinity, 52) : minSize,
      ),
      shape: WidgetStateProperty.all(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
      ),
      textStyle: WidgetStateProperty.all(
        const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
      foregroundColor: WidgetStateProperty.all(Colors.white),
    );

    return SizedBox(
      height: 52,
      width: expanded ? double.infinity : null,
      child: switch (_variant) {
        _BondeApprovalVariant.solid => FilledButton(
          onPressed: enabled ? onPressed : null,
          style: FilledButton.styleFrom(
            backgroundColor: Brand.primary,
            elevation: 0,
          ).merge(style),
          child: child,
        ),
        _BondeApprovalVariant.subtle => OutlinedButton(
          onPressed: enabled ? onPressed : null,
          style: OutlinedButton.styleFrom(
            backgroundColor: Brand.fieldFill,
            side: const BorderSide(color: Brand.fieldBorder, width: 1),
          ).merge(style),
          child: child,
        ),
        _BondeApprovalVariant.destructive => OutlinedButton(
          onPressed: enabled ? onPressed : null,
          style: OutlinedButton.styleFrom(
            backgroundColor: Brand.rejectFill,
            side: const BorderSide(color: Brand.rejectBorder, width: 1),
          ).merge(style),
          child: child,
        ),
      },
    );
  }

  MainAxisSize mainAxisSize(bool expanded) =>
      expanded ? MainAxisSize.max : MainAxisSize.min;
}

enum _BondeApprovalVariant { solid, subtle, destructive }

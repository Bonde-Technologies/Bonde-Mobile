import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../utils/responsive.dart';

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
      mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading) ...[
          SizedBox(
            width: context.dsW(20),
            height: context.dsH(20),
            child: const CircularProgressIndicator(strokeWidth: 2.4),
          ),
          SizedBox(width: context.dsW(10)),
        ] else if (icon != null) ...[
          Icon(icon, size: context.dsW(20)),
          SizedBox(width: context.dsW(8)),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: context.dsSp(16),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );

    final radius = context.dsR(16);
    // The minimum grows with the platform font so the label never clips, while
    // the common case keeps the compact 52dp height (mirrors `BondeButton`).
    final double height = math.max(
      context.dsH(52),
      context.fitTextHeight(16, verticalPadding: 8),
    );
    final Size minimumSize = Size(expanded ? double.infinity : 0, height);
    final style = ButtonStyle(
      minimumSize: WidgetStateProperty.all(minimumSize),
      shape: WidgetStateProperty.all(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
      ),
      textStyle: WidgetStateProperty.all(
        TextStyle(fontSize: context.dsSp(16), fontWeight: FontWeight.w600),
      ),
      foregroundColor: WidgetStateProperty.all(Colors.white),
    );

    return switch (_variant) {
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
    };
  }
}

enum _BondeApprovalVariant { solid, subtle, destructive }

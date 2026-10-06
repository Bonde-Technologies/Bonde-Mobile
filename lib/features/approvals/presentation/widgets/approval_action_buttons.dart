import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/bonde_approval_card_button.dart';
import '../../data/approval_item.dart';

/// Decision controls for the Approval Detail screen.
///
/// The security-review flow replaces the standard primary with a
/// verify-and-approve button (biometric hint) per the reference design; a
/// purchase/subscription/renewal uses the solid Approve CTA. All flows get a
/// subtle [onModify] and a destructive [onDecline].
class ApprovalActionButtons extends StatelessWidget {
  const ApprovalActionButtons({
    super.key,
    required this.item,
    this.onApprove,
    this.onDecline,
    this.onModify,
    this.isApproving = false,
    this.isDeclining = false,
  });

  final ApprovalItem item;
  final VoidCallback? onApprove;
  final VoidCallback? onDecline;
  final VoidCallback? onModify;
  final bool isApproving;
  final bool isDeclining;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      if (item.kind == ApprovalKind.securityReview)
        _securityApproveButton(context)
      else
        BondeApprovalCardButton.solid(
          label: 'Approve Request',
          icon: Icons.thumb_up_alt_outlined,
          onPressed: onApprove,
          isLoading: isApproving,
        ),
      SizedBox(height: context.dsH(12)),
      Row(
        children: <Widget>[
          Expanded(
            child: BondeApprovalCardButton.subtle(
              label: 'Modify',
              icon: Icons.edit_outlined,
              onPressed: onModify,
            ),
          ),
          SizedBox(width: context.dsW(12)),
          Expanded(
            child: BondeApprovalCardButton.destructive(
              label: 'Decline',
              icon: Icons.thumb_down_alt_outlined,
              onPressed: onDecline,
              isLoading: isDeclining,
            ),
          ),
        ],
      ),
    ],
  );

  Widget _securityApproveButton(BuildContext context) => SizedBox(
    width: double.infinity,
    // Two stacked lines (16 + 11) must stay inside the CTA as the platform
    // font grows, so the height tracks the scaled text rather than a fixed 60.
    height: math.max(
      context.dsH(60),
      context.fitTextHeight(27, verticalPadding: 10),
    ),
    child: FilledButton(
      onPressed: isApproving ? null : onApprove,
      style: FilledButton.styleFrom(
        backgroundColor: Brand.primary,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(context.dsR(16)),
        ),
      ),
      child: isApproving
          ? SizedBox(
              width: context.dsW(20),
              height: context.dsH(20),
              child: const CircularProgressIndicator(strokeWidth: 2.4),
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(Icons.fingerprint_rounded, size: context.dsW(22)),
                SizedBox(width: context.dsW(10)),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Verify & Approve',
                      style: TextStyle(
                        fontSize: context.dsSp(16),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Use Face ID or fingerprint',
                      style: TextStyle(
                        fontSize: context.dsSp(11),
                        color: Brand.primaryContainer,
                      ),
                    ),
                  ],
                ),
              ],
            ),
    ),
  );
}

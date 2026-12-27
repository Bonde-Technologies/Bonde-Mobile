import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_approval_card_button.dart';
import '../../data/approval_item.dart';

/// Decision controls for the Approval Detail screen.
///
/// The security-review flow replaces the standard primary with a
/// verify-and-approve button (biometric hint) per the reference design; a
/// purchase/subscription/renewal uses the solid Approve CTA. All flows get a
/// destructive [onDecline] action.
class ApprovalActionButtons extends StatelessWidget {
  const ApprovalActionButtons({
    super.key,
    required this.item,
    this.onApprove,
    this.onDecline,
    this.isApproving = false,
    this.isDeclining = false,
  });

  final ApprovalItem item;
  final VoidCallback? onApprove;
  final VoidCallback? onDecline;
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
    child: FilledButton(
      onPressed: isApproving ? null : onApprove,
      style: FilledButton.styleFrom(
        minimumSize: Size(
          double.infinity,
          math.max(
            context.dsH(60),
            context.fitTextHeight(27, verticalPadding: 10),
          ),
        ),
        padding: EdgeInsets.symmetric(
          horizontal: context.dsW(16),
          vertical: context.dsH(12),
        ),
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
                Icon(Icons.lock_outline, size: context.dsW(22)),
                SizedBox(width: context.dsW(10)),
                Expanded(
                  child: Column(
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
                        'Enter your transaction passcode',
                        style: TextStyle(
                          fontSize: context.dsSp(11),
                          color: Brand.primaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    ),
  );
}

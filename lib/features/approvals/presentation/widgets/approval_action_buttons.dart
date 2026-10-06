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
    height: context.dsH(60),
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
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2.4),
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const Icon(Icons.fingerprint_rounded, size: 22),
                SizedBox(width: context.dsW(10)),
                const Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Verify & Approve',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Use Face ID or fingerprint',
                      style: TextStyle(
                        fontSize: 11,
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

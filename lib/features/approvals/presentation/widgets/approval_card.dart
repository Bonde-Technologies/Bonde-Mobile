import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/date_helpers.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/bonde_approval_card_button.dart';
import '../../data/approval_item.dart';
import 'approval_avatar.dart';

/// Approval Center row card.
///
/// While an approval is [ApprovalStatus.pending] the card shows the
/// inline Approve/Decline actions (an optimistic `PATCH` re-tints it on tap);
/// decided cards render as a single tinted row — green for approved, red for
/// declined — matching the reference feed.
class ApprovalCard extends StatelessWidget {
  const ApprovalCard({
    super.key,
    required this.item,
    this.onTap,
    this.onApprove,
    this.onDecline,
    this.isApproving = false,
    this.isDeclining = false,
  });

  final ApprovalItem item;
  final VoidCallback? onTap;
  final VoidCallback? onApprove;
  final VoidCallback? onDecline;
  final bool isApproving;
  final bool isDeclining;

  @override
  Widget build(BuildContext context) {
    final pending = item.status == ApprovalStatus.pending;

    final (Color fill, Color border) = switch (item.status) {
      ApprovalStatus.pending => (Brand.surfaceContainer, Brand.outline),
      ApprovalStatus.approved => (
        Brand.success.withValues(alpha: 0.16),
        Brand.success.withValues(alpha: 0.45),
      ),
      ApprovalStatus.declined => (
        Brand.error.withValues(alpha: 0.16),
        Brand.error.withValues(alpha: 0.45),
      ),
    };

    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(context.dsR(16)),
        border: Border.all(color: border),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(context.dsR(16)),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              context.dsW(14),
              context.dsH(14),
              context.dsW(14),
              context.dsH(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _topRow(context),
                SizedBox(height: context.dsH(10)),
                _noteRow(context),
                if (pending) ...<Widget>[
                  SizedBox(height: context.dsH(14)),
                  _actions(context),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _topRow(BuildContext context) => Row(
    children: <Widget>[
      ApprovalAvatar(
        letter: item.avatarLetter,
        seed: item.avatarSeed,
        size: context.dsR(40),
      ),
      SizedBox(width: context.dsW(12)),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              item.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Brand.onSurface,
                fontSize: context.dsSp(15),
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: context.dsH(4)),
            Row(
              children: <Widget>[
                _statusChip(context),
                SizedBox(width: context.dsW(8)),
                Flexible(
                  child: Text(
                    item.billingTag,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Brand.onSurfaceVariant,
                      fontSize: context.dsSp(11),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      SizedBox(width: context.dsW(8)),
      Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          Text(
            item.amountDisplay,
            style: TextStyle(
              color: Brand.onSurface,
              fontSize: context.dsSp(15),
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            DateHelpers.timeAgo(item.createdAt),
            style: TextStyle(
              color: Brand.onSurfaceVariant,
              fontSize: context.dsSp(11),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    ],
  );

  Widget _statusChip(BuildContext context) {
    final (String label, Color color) = switch (item.status) {
      ApprovalStatus.pending => ('REQUESTED', Brand.secondary),
      ApprovalStatus.approved => ('APPROVED', Brand.success),
      ApprovalStatus.declined => ('DECLINED', Brand.error),
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.dsW(8),
        vertical: context.dsH(3),
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(context.dsR(6)),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: context.dsSp(10),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _noteRow(BuildContext context) {
    final note = item.notes?.trim();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(
          Icons.auto_awesome_rounded,
          size: context.dsW(14),
          color: Brand.secondary.withValues(alpha: 0.9),
        ),
        SizedBox(width: context.dsW(8)),
        Expanded(
          child: Text(
            note?.isNotEmpty ?? false
                ? note!
                : 'This approval is waiting for your decision.',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Brand.onSurfaceVariant,
              fontSize: context.dsSp(13),
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }

  Widget _actions(BuildContext context) => Row(
    children: <Widget>[
      Expanded(
        child: BondeApprovalCardButton.solid(
          label: 'Approve',
          icon: Icons.thumb_up_alt_outlined,
          onPressed: onApprove,
          isLoading: isApproving,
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
  );
}

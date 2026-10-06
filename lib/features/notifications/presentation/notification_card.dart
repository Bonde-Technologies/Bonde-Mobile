import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/date_helpers.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_approval_card_button.dart';
import 'package:flutter/material.dart';

import '../data/notification_item.dart';
import 'notification_icon.dart';

/// A single notification row: type icon, title/content, relative time, an
/// unread tint, and — only for approval decisions — Approve/Decline actions.
///
/// The on-item loading state is scoped per notification id via [isApproving]/
/// [isDeclining]: while one card is sending a decision the other cards'
/// buttons stay live.
class NotificationCard extends StatelessWidget {
  const NotificationCard({
    super.key,
    required this.item,
    required this.onTap,
    required this.onApprove,
    required this.onDecline,
    this.isApproving = false,
    this.isDeclining = false,
  });

  final NotificationItem item;
  final VoidCallback onTap;
  final VoidCallback onApprove;
  final VoidCallback onDecline;

  /// Whether this card's Approve/Decline is in flight; the matching button
  /// spins while both are disabled.
  final bool isApproving;
  final bool isDeclining;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bool unread = item.isUnread;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        context.dsW(16),
        context.dsH(14),
        context.dsW(16),
        context.dsH(14),
      ),
      decoration: BoxDecoration(
        color: unread ? Brand.primaryContainer : Brand.surfaceContainer,
        borderRadius: BorderRadius.circular(context.dsR(16)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(context.dsR(16)),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _IconTile(item: item, unread: unread),
                SizedBox(width: context.dsW(12)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: Brand.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: context.dsH(4)),
                      Text(
                        item.content,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: Brand.onSurfaceVariant,
                        ),
                      ),
                      SizedBox(height: context.dsH(6)),
                      Text(
                        DateHelpers.relative(item.createdAt),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Brand.onSurfaceVariant,
                          fontSize: context.dsSp(12),
                        ),
                      ),
                    ],
                  ),
                ),
                if (unread) ...<Widget>[
                  SizedBox(width: context.dsW(8)),
                  Padding(
                    padding: EdgeInsets.only(top: context.dsH(6)),
                    child: Container(
                      width: context.dsW(8),
                      height: context.dsW(8),
                      decoration: const BoxDecoration(
                        color: Brand.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            if (item.isApprovalDecision) ...<Widget>[
              SizedBox(height: context.dsH(14)),
              Row(
                children: <Widget>[
                  Expanded(
                    child: BondeApprovalCardButton.solid(
                      label: 'Approve',
                      isLoading: isApproving,
                      onPressed: isApproving || isDeclining ? null : onApprove,
                    ),
                  ),
                  SizedBox(width: context.dsW(12)),
                  Expanded(
                    child: BondeApprovalCardButton.destructive(
                      label: 'Decline',
                      isLoading: isDeclining,
                      onPressed: isApproving || isDeclining ? null : onDecline,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _IconTile extends StatelessWidget {
  const _IconTile({required this.item, required this.unread});

  final NotificationItem item;
  final bool unread;

  @override
  Widget build(BuildContext context) => Container(
    width: context.dsW(44),
    height: context.dsW(44),
    decoration: BoxDecoration(
      color: unread
          ? Brand.primary.withValues(alpha: 0.18)
          : Brand.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(context.dsR(14)),
    ),
    padding: EdgeInsets.all(context.dsW(10)),
    child: Image.asset(notificationIconAsset(item), fit: BoxFit.contain),
  );
}

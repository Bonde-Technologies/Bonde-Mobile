import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/date_helpers.dart';
import 'package:bonde/core/utils/responsive.dart';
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
      padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 16.0),
      decoration: BoxDecoration(
        color: unread ? const Color(0x14FF4B00) : Brand.surfaceContainer,
        borderRadius: BorderRadius.circular(16.0),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16.0),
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

                        style: theme.textTheme.titleSmall?.copyWith(
                          color: Brand.onSurface,
                          fontSize: 14,
                          height: 1.3,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: context.dsH(4)),
                      Text(
                        item.content,

                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: const Color(0xFFC8C8C9),
                          fontSize: 12,
                          height: 1.5,
                        ),
                      ),
                      SizedBox(height: context.dsH(6)),
                      Text(
                        DateHelpers.timeAgo(item.createdAt),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Brand.onSurfaceVariant,
                          fontSize: context.dsSp(12),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (item.isApprovalDecision) ...<Widget>[
              const SizedBox(height: 16.0),
              const Divider(color: Color(0xFF38302D)),
              Text(
                'This alert may have been resolved. Review the current request before deciding.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: isApproving || isDeclining ? null : onApprove,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(44, 44),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    textStyle: const TextStyle(
                      fontFamily: 'Geist',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: const Text(
                    'Review request',
                    textAlign: TextAlign.center,
                  ),
                ),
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
      shape: BoxShape.circle,
    ),
    padding: EdgeInsets.all(context.dsW(10)),
    child: Image.asset(notificationIconAsset(item), fit: BoxFit.contain),
  );
}

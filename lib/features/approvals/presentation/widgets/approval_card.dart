import 'package:flutter/material.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/date_helpers.dart';
import '../../data/approval_item.dart';
import 'approval_avatar.dart';
import 'approval_design.dart';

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
  final VoidCallback? onTap, onApprove, onDecline;
  final bool isApproving, isDeclining;
  static String _age(DateTime created) {
    final elapsed = DateHelpers.display(
      DateTime.now(),
    ).difference(DateHelpers.display(created));
    if (elapsed.inMinutes < 1) return 'Just now';
    if (elapsed.inMinutes < 60) {
      return '${elapsed.inMinutes} min${elapsed.inMinutes == 1 ? '' : 's'} ago';
    }
    if (elapsed.inHours < 24) {
      return '${elapsed.inHours} hour${elapsed.inHours == 1 ? '' : 's'} ago';
    }
    return DateHelpers.relative(created);
  }

  @override
  Widget build(BuildContext context) {
    final pending = item.status == ApprovalStatus.pending,
        busy = isApproving || isDeclining;
    final color = switch (item.status) {
      ApprovalStatus.pending => const Color(0xFF1B1B1D),
      ApprovalStatus.approved => const Color(0xFF192013),
      ApprovalStatus.declined => const Color(0xFF291819),
    };
    final border = switch (item.status) {
      ApprovalStatus.pending => const Color(0xFF232225),
      ApprovalStatus.approved => const Color(0xFF344A2B),
      ApprovalStatus.declined => const Color(0xFF4E272B),
    };
    final header = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ApprovalAvatar(
          letter: item.avatarLetter,
          seed: item.avatarSeed,
          size: 40,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.title,
                style: approvalType(14, weight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF29292B),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  item.billingTag,
                  style: approvalType(10, color: Brand.onSurfaceVariant),
                ),
              ),
              if (!pending)
                Text(
                  item.status.name.toUpperCase(),
                  style: approvalType(
                    10,
                    color: item.status == ApprovalStatus.approved
                        ? Brand.success
                        : Brand.error,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
    final amount = Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          item.amountDisplay,
          style: approvalType(14, weight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          _age(item.createdAt),
          style: approvalType(11, color: Brand.onSurfaceVariant),
        ),
      ],
    );
    return Material(
      color: color,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: busy ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LayoutBuilder(
                builder: (_, box) {
                  final stack =
                      box.maxWidth < 310 ||
                      MediaQuery.textScalerOf(context).scale(14) > 20;
                  return stack
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            header,
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerRight,
                              child: amount,
                            ),
                          ],
                        )
                      : Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: header),
                            const SizedBox(width: 8),
                            amount,
                          ],
                        );
                },
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Divider(height: 1, color: Color(0xFF242326)),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.auto_awesome_outlined,
                    size: 16,
                    color: Brand.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      pending
                          ? (item.notes?.trim().isNotEmpty == true
                                ? item.notes!
                                : item.decisionSummary)
                          : item.decisionSummary,
                      style: approvalType(12, color: Brand.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
              if (pending) ...[
                const SizedBox(height: 16),
                LayoutBuilder(
                  builder: (_, box) {
                    final buttons = [
                      ApprovalButton(
                        label: 'Decline',
                        onPressed: busy ? null : onDecline,
                      ),
                      ApprovalButton(
                        label: item.thresholdWarning
                            ? 'Review request'
                            : 'Approve',
                        primary: true,
                        onPressed: busy
                            ? null
                            : item.thresholdWarning
                            ? onTap
                            : onApprove,
                      ),
                    ];
                    if (box.maxWidth < 250 ||
                        MediaQuery.textScalerOf(context).scale(14) > 20) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          buttons[0],
                          const SizedBox(height: 8),
                          buttons[1],
                        ],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: buttons[0]),
                        const SizedBox(width: 8),
                        Expanded(child: buttons[1]),
                      ],
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

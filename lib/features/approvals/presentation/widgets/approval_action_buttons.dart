import 'package:flutter/material.dart';
import '../../../../core/theme/app_palette.dart';
import '../../data/approval_item.dart';
import 'approval_design.dart';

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
  final VoidCallback? onApprove, onDecline, onModify;
  final bool isApproving, isDeclining;
  @override
  Widget build(BuildContext context) {
    final busy = isApproving || isDeclining;
    final secondary = [
      if (onModify != null)
        ApprovalButton(
          label: 'Review card rules',
          onPressed: busy ? null : onModify,
        ),
      ApprovalButton(
        label: 'Decline',
        destructive: true,
        onPressed: busy ? null : onDecline,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (item.thresholdWarning) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF1B1B1D),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.lock_outline, color: Brand.primary, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Passcode verification required',
                        style: approvalType(13, weight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Enter your transaction passcode',
                        style: approvalType(12, color: Brand.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        ApprovalButton(
          label: item.thresholdWarning ? 'Verify & Approve' : 'Approve Request',
          primary: true,
          pill: true,
          onPressed: busy ? null : onApprove,
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (_, box) {
            if (secondary.length == 1) return secondary.single;
            if (box.maxWidth < 310 ||
                MediaQuery.textScalerOf(context).scale(14) > 20) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  secondary.first,
                  const SizedBox(height: 8),
                  secondary.last,
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: secondary.first),
                const SizedBox(width: 8),
                Expanded(child: secondary.last),
              ],
            );
          },
        ),
      ],
    );
  }
}

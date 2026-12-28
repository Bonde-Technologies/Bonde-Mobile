import 'package:flutter/material.dart';
import '../../../core/utils/date_helpers.dart';
import '../data/transaction_record.dart';
import 'transaction_style.dart';

class TransactionFeedTile extends StatelessWidget {
  const TransactionFeedTile({
    super.key,
    required this.item,
    required this.onTap,
  });
  final TransactionRecord item;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final success = item.statusLabel == 'Successful';
    final tone = success
        ? TransactionColors.success
        : item.statusLabel == 'Pending'
        ? TransactionColors.pending
        : TransactionColors.failed;
    final credit = success && item.isCredit;
    final amount = Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          item.formattedAmount,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: credit ? TransactionColors.success : Colors.white,
          ),
        ),
        if (!credit) ...[
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: tone.withValues(alpha: .08),
              border: Border.all(color: tone.withValues(alpha: .16)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              item.statusLabel,
              style: TextStyle(fontSize: 10, color: tone),
            ),
          ),
        ],
      ],
    );
    return Material(
      color: TransactionColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.white.withValues(alpha: .0824)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: LayoutBuilder(
            builder: (context, bounds) {
              final stack =
                  MediaQuery.textScalerOf(context).scale(1) > 1.3 ||
                  bounds.maxWidth < 285;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFF232225),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child:
                          item.kind == 'WALLET_FUNDING' ||
                              item.type == 'WITHDRAWAL'
                          ? const Icon(Icons.account_balance_outlined, size: 22)
                          : Image.asset(
                              'assets/icons/transaction/tv.png',
                              width: 22,
                              height: 22,
                            ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${DateHelpers.relative(item.createdAt)}, ${DateHelpers.time(item.createdAt)}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: TransactionColors.muted,
                            height: 1.3,
                          ),
                        ),
                        if (stack) ...[
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerRight,
                            child: amount,
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (!stack) ...[const SizedBox(width: 12), amount],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

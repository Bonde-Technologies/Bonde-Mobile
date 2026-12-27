import 'package:flutter/material.dart';
import '../../../../core/theme/app_palette.dart';
import '../../data/card_models.dart';

class TransactionItemTile extends StatelessWidget {
  const TransactionItemTile({super.key, required this.transaction, this.onTap});
  final CardTransaction transaction;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final label = transaction.status == CardTransactionStatus.fail
        ? 'Failed'
        : transaction.approvalStatus == CardApprovalStatus.declined
        ? 'Declined'
        : transaction.isSettled
        ? 'Successful'
        : 'Pending';
    final color = switch (label) {
      'Failed' || 'Declined' => Brand.error,
      'Successful' => Brand.success,
      _ => Brand.warning,
    };
    final amount = Text(
      '${transaction.isPositive ? '+' : '−'}${transaction.amountDisplay}',
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        fontFamilyFallback: const ['Inter'],
        color: transaction.isPositive ? Brand.success : Colors.white,
      ),
    );
    final status = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(label, style: TextStyle(fontSize: 10, color: color)),
    );
    return Material(
      color: const Color(0xFF1B1B1D),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFF29292C)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: LayoutBuilder(
            builder: (context, box) {
              final info = Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: const Color(0xFF252527),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(switch (transaction.type) {
                      CardTransactionType.payment => Icons.tv_outlined,
                      CardTransactionType.deposit => Icons.south_west,
                      CardTransactionType.withdrawal => Icons.north_east,
                      _ => Icons.swap_horiz,
                    }, size: 18),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          transaction.title,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          transaction.timestampDisplay,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Brand.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
              if (box.maxWidth < 310 ||
                  MediaQuery.textScalerOf(context).scale(14) > 20) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    info,
                    const SizedBox(height: 12),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: 12,
                      runSpacing: 8,
                      children: [amount, status],
                    ),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: info),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [amount, const SizedBox(height: 6), status],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

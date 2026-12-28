import 'package:flutter/material.dart';

import '../../../../core/utils/date_helpers.dart';
import '../../../../core/utils/money_formatter.dart';
import '../../data/home_models.dart';

/// Compact Home activity preview. Direction comes from the transaction, never
/// from merchant wording or Figma's sample. Unsettled rows retain a status.
class HomeTransactionCard extends StatelessWidget {
  const HomeTransactionCard({
    super.key,
    required this.transaction,
    required this.onTap,
  });
  final HomeTransaction transaction;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = transaction;
    final incoming = t.isPositive;
    final (status, color) = switch ((t.status, t.approvalStatus)) {
      (HomeTransactionStatus.fail, _) => ('Failed', const Color(0xFFFF163D)),
      (_, HomeApprovalStatus.declined) => ('Declined', const Color(0xFFFF163D)),
      _ when !t.isSettled => ('Pending', const Color(0xFFE2CC00)),
      _ => ('', Colors.white),
    };
    final amount =
        '${incoming ? '+' : '−'}${MoneyFormatter.format(t.amount.replaceFirst(RegExp(r'^-'), ''), prefix: t.currency.toUpperCase() == 'NGN' ? '₦' : '${t.currency} ')}';
    final money = Text(
      amount,
      key: ValueKey('home-amount-${t.id}'),
      style: TextStyle(
        fontSize: 14,
        height: 18 / 14,
        fontWeight: FontWeight.w600,
        color: incoming && t.isSettled ? const Color(0xFF46B037) : Colors.white,
        fontFamilyFallback: const ['Inter'],
      ),
    );
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          t.title,
          style: const TextStyle(
            fontSize: 14,
            height: 18 / 14,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${DateHelpers.relative(t.createdAt)}, ${DateHelpers.time(t.createdAt)}',
          style: const TextStyle(fontSize: 12, color: Color(0xFFC8C8C9)),
        ),
        if (status.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(status, style: TextStyle(fontSize: 12, color: color)),
          ),
      ],
    );
    return Semantics(
      button: true,
      child: Material(
        color: const Color(0xFF1B1B1D),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.white.withValues(alpha: .0824)),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final stacked =
                    constraints.maxWidth < 300 ||
                    MediaQuery.textScalerOf(context).scale(14) > 21 ||
                    amount.length > 18;
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 36,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFF232225),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        switch (t.type) {
                          HomeTransactionType.deposit =>
                            Icons.south_west_rounded,
                          HomeTransactionType.withdrawal =>
                            Icons.north_east_rounded,
                          HomeTransactionType.payment =>
                            Icons.shopping_bag_outlined,
                          HomeTransactionType.transfer =>
                            incoming
                                ? Icons.south_west_rounded
                                : Icons.north_east_rounded,
                        },
                        size: 20,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: stacked
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                details,
                                const SizedBox(height: 8),
                                money,
                              ],
                            )
                          : Row(
                              children: [
                                Expanded(child: details),
                                const SizedBox(width: 12),
                                money,
                              ],
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

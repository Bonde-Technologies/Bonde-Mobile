import 'package:flutter/material.dart';

import 'package:bonde/core/widgets/bonde_transaction_card.dart';
import 'package:bonde/core/widgets/bonde_transaction_tile.dart';
import '../../data/card_models.dart';
import '../card_assets.dart';

/// A [BondeTransactionTile] pre-configured from a [CardTransaction]: title,
/// relative timestamp, currency-formatted amount and the settled/pending/
/// failed/declined badge.
class TransactionItemTile extends StatelessWidget {
  const TransactionItemTile({super.key, required this.transaction, this.onTap});

  final CardTransaction transaction;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => BondeTransactionCard(
    title: transaction.title,
    subtitle: transaction.timestampDisplay,
    amount: transaction.amountDisplay,
    isPositive: transaction.isPositive,
    status: _statusFor(transaction),
    leadingAsset: transaction.type == CardTransactionType.payment
        ? CardAssets.transaction
        : null,
    leadingIcon: switch (transaction.type) {
      CardTransactionType.deposit => Icons.south_west_rounded,
      CardTransactionType.withdrawal => Icons.north_east_rounded,
      CardTransactionType.payment => Icons.payment_rounded,
      CardTransactionType.transfer => Icons.swap_horiz_rounded,
    },
    onTap: onTap,
  );

  /// Maps the transaction's server statuses onto the tile's badge enum. A
  /// hard `FAIL` wins, then a declined approval, then any unresolved state.
  static BondeTransactionStatus _statusFor(CardTransaction transaction) {
    if (transaction.status == CardTransactionStatus.fail) {
      return BondeTransactionStatus.failed;
    }
    if (transaction.approvalStatus == CardApprovalStatus.declined) {
      return BondeTransactionStatus.declined;
    }
    if (!transaction.isSettled) return BondeTransactionStatus.pending;
    return BondeTransactionStatus.successful;
  }
}

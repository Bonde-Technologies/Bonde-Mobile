import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:bonde/core/widgets/bonde_transaction_card.dart';
import 'package:bonde/core/widgets/bonde_transaction_tile.dart';
import 'package:bonde/features/home/data/home_models.dart';
import '../wallet_flow_screens.dart';

Widget walletTransactionTile(
  HomeTransaction transaction,
) => BondeTransactionCard(
  title: transaction.title,
  subtitle: DateFormat('MMM d, h:mm a').format(transaction.createdAt.toLocal()),
  amount: walletMoney(transaction.amount, transaction.currency),
  isPositive: transaction.isPositive,
  leadingIcon: transaction.isPositive
      ? Icons.south_west_rounded
      : Icons.north_east_rounded,
  status: transaction.approvalStatus == HomeApprovalStatus.declined
      ? BondeTransactionStatus.declined
      : switch (transaction.status) {
          HomeTransactionStatus.success => BondeTransactionStatus.successful,
          HomeTransactionStatus.pending => BondeTransactionStatus.pending,
          HomeTransactionStatus.fail => BondeTransactionStatus.failed,
        },
);

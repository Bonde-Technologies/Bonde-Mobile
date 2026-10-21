import 'package:flutter/material.dart';

import 'bonde_transaction_tile.dart';

/// The transaction-list card shared by Home, Wallet and card activity.
class BondeTransactionCard extends StatelessWidget {
  const BondeTransactionCard({
    super.key,
    required this.title,
    required this.amount,
    this.subtitle,
    this.leadingIcon,
    this.leadingAsset,
    this.isPositive = false,
    this.status,
    this.onTap,
  });

  final String title, amount;
  final String? subtitle, leadingAsset;
  final IconData? leadingIcon;
  final bool isPositive;
  final BondeTransactionStatus? status;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => BondeTransactionTile(
    title: title,
    amount: amount,
    subtitle: subtitle,
    isPositive: isPositive,
    status: status,
    onTap: onTap,
    leadingAsset:
        leadingAsset ??
        (leadingIcon == null ? 'assets/icons/transaction/tv.png' : null),
    leadingIcon: leadingIcon,
    leadingAssetSize: 20,
    titleFontSize: 13,
    subtitleFontSize: 11,
    amountFontSize: 13,
    statusFontSize: 9,
    radius: 20,
    leadingSize: 40,
    verticalPadding: 18,
    borderColor: const Color(0xFF2C2C2E),
    backgroundColor: const Color(0xFF1B1B1D),
    statusBorder: true,
    statusColor: switch (status) {
      BondeTransactionStatus.successful => const Color(0xFF43B02A),
      BondeTransactionStatus.pending => const Color(0xFFE2CC00),
      _ => const Color(0xFFFF163D),
    },
  );
}

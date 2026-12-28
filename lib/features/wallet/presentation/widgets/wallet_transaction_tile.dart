import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/date_helpers.dart';
import '../../../home/data/home_models.dart';
import '../../data/wallet_repository.dart';
import '../wallet_flow_screens.dart';
import '../wallet_ownership.dart';

Widget walletTransactionTile(
  HomeTransaction transaction, {
  VoidCallback? onTap,
}) => _WalletTransactionTile(transaction: transaction, onTap: onTap);

class _WalletTransactionTile extends StatelessWidget {
  const _WalletTransactionTile({required this.transaction, this.onTap});
  final HomeTransaction transaction;
  final VoidCallback? onTap;
  bool get valid => RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(transaction.id);
  Future<void> _open(BuildContext context) async {
    if (!valid) return;
    if (onTap != null) {
      onTap!();
      return;
    }
    await ownedWalletNavigate<Object?>(
      context,
      () => context.push<Object?>(
        AppRoutes.transactionDetail.withArg(transaction.id),
      ),
      onReturn: () {
        walletRevision.value++;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final pending =
        transaction.approvalStatus == HomeApprovalStatus.pending ||
        transaction.status == HomeTransactionStatus.pending;
    final declined = transaction.approvalStatus == HomeApprovalStatus.declined;
    final failed = transaction.status == HomeTransactionStatus.fail;
    final label = declined
        ? 'Declined'
        : failed
        ? 'Failed'
        : pending
        ? 'Pending'
        : 'Successful';
    final tone = declined || failed
        ? Brand.error
        : pending
        ? const Color(0xFFE2CC00)
        : const Color(0xFF43B02A);
    final showStatus = !(transaction.isPositive && transaction.isSettled);
    final amount = Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          walletMoney(transaction.amount, transaction.currency),
          textAlign: TextAlign.end,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: transaction.isPositive && transaction.isSettled
                ? const Color(0xFF43B02A)
                : Colors.white,
          ),
        ),
        if (showStatus) ...[
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: tone.withValues(alpha: .08),
              border: Border.all(color: tone.withValues(alpha: .18)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(label, style: TextStyle(fontSize: 10, color: tone)),
          ),
        ],
      ],
    );
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          transaction.title,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Text(
          '${DateHelpers.relative(transaction.createdAt)}, ${DateHelpers.time(transaction.createdAt)}',
          style: const TextStyle(fontSize: 12, color: Brand.onSurfaceVariant),
        ),
      ],
    );
    return Semantics(
      button: valid,
      child: Material(
        color: const Color(0xFF1B1B1D),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFF2C2C2E)),
        ),
        child: InkWell(
          onTap: valid ? () => _open(context) : null,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: LayoutBuilder(
              builder: (context, bounds) {
                final stacked =
                    bounds.maxWidth < 310 ||
                    MediaQuery.textScalerOf(context).scale(1) > 1.25;
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: const Color(0xFF232225),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.all(8),
                      child: transaction.type == HomeTransactionType.payment
                          ? Image.asset('assets/icons/transaction/tv.png')
                          : const Icon(
                              Icons.account_balance_outlined,
                              size: 20,
                            ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: stacked
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                details,
                                const SizedBox(height: 12),
                                amount,
                              ],
                            )
                          : Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(flex: 3, child: details),
                                const SizedBox(width: 12),
                                Flexible(flex: 2, child: amount),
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

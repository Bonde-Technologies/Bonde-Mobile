import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/errors/api_failure.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/bonde_button.dart';
import '../../../core/widgets/bonde_detail_row.dart';
import '../../../core/widgets/bonde_refreshable.dart';
import '../../../core/widgets/bonde_scaffold.dart';
import '../../../core/widgets/error_view.dart';
import '../data/transaction_record.dart';
import '../data/transactions_repository.dart';

import 'transaction_skeletons.dart';

class TransactionDetailScreen extends StatefulWidget {
  const TransactionDetailScreen({
    super.key,
    required this.transactionId,
    this.repository,
  });
  final String transactionId;
  final TransactionsRepository? repository;
  @override
  State<TransactionDetailScreen> createState() =>
      _TransactionDetailScreenState();
}

class _TransactionDetailScreenState extends State<TransactionDetailScreen> {
  late final _repository = widget.repository ?? transactionsRepository();
  TransactionRecord? _transaction;
  String? _error;
  bool _loading = true;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final transaction = await _repository.get(widget.transactionId);
      if (mounted) setState(() => _transaction = transaction);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is ApiFailure
              ? error.message
              : 'Could not load this transaction.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => BondeScaffold(
    title: 'Transaction Details',
    body: BondeRefreshable(
      onRefresh: _load,
      padding: EdgeInsets.all(context.dsW(20)),
      child: _loading
          ? const TransactionDetailSkeleton()
          : _error != null
          ? ErrorView(message: _error!, onRetry: _load)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TransactionHeading(transaction: _transaction!),
                SizedBox(height: context.dsH(24)),
                const Divider(),
                SizedBox(height: context.dsH(16)),
                const Text(
                  'Transaction activity',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                SizedBox(height: context.dsH(16)),
                for (final row in _transaction!.details)
                  TransactionDetailRow(detail: row),
                TransactionDetailRow(
                  detail: TransactionDetail(
                    'Date and time',
                    transactionDate(_transaction!),
                  ),
                ),
                TransactionDetailRow(
                  detail: TransactionDetail('Currency', _transaction!.currency),
                ),
                TransactionDetailRow(
                  detail: TransactionDetail(
                    'Amount',
                    _transaction!.formattedAmount,
                  ),
                ),
                TransactionDetailRow(
                  detail: TransactionDetail(
                    'Transaction ID',
                    _transaction!.id,
                    copy: true,
                  ),
                ),
                SizedBox(height: context.dsH(20)),
                BondeButton.outlined(
                  onPressed: () async {
                    await context.push(
                      AppRoutes.transactionReceipt.withArg(_transaction!.id),
                    );
                    if (mounted) await _load();
                  },
                  label: 'View Receipt',
                ),
                SizedBox(height: context.dsH(16)),
                Text(
                  'Transaction details are provided for reference. Information may vary depending on the transaction type and status.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Brand.onSurfaceVariant,
                    fontSize: context.dsSp(12),
                    height: 1.5,
                  ),
                ),
              ],
            ),
    ),
  );
}

String transactionDate(TransactionRecord transaction) =>
    DateFormat('d MMM yyyy, h:mm a').format(transaction.createdAt.toLocal());

Color transactionColor(TransactionRecord transaction) =>
    switch (transaction.statusLabel) {
      'Successful' => Brand.success,
      'Pending' => Brand.warning,
      _ => Brand.error,
    };

class TransactionHeading extends StatelessWidget {
  const TransactionHeading({super.key, required this.transaction});
  final TransactionRecord transaction;
  @override
  Widget build(BuildContext context) {
    final color = transactionColor(transaction);
    return Column(
      children: [
        if (transaction.statusLabel == 'Successful')
          Image.asset(
            'assets/icons/wallet/withdrawal_successful.png',
            width: context.dsR(72),
            height: context.dsR(72),
            fit: BoxFit.contain,
          )
        else
          Container(
            width: context.dsR(72),
            height: context.dsR(72),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: .15),
              border: Border.all(
                color: color.withValues(alpha: .4),
                width: context.dsR(2),
              ),
            ),
            child: Icon(
              switch (transaction.statusLabel) {
                'Pending' => Icons.schedule_rounded,
                _ => Icons.close_rounded,
              },
              color: color,
              size: context.dsR(36),
            ),
          ),
        SizedBox(height: context.dsH(16)),
        Text(
          transaction.title,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: context.dsSp(22),
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: context.dsH(4)),
        Text(
          transaction.typeLabel,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Brand.onSurfaceVariant),
        ),
        SizedBox(height: context.dsH(8)),
        Text(
          transaction.signedAmount,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: context.dsSp(28),
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: context.dsH(6)),
        Text(
          transaction.statusLabel,
          style: TextStyle(color: color, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class TransactionDetailRow extends StatelessWidget {
  const TransactionDetailRow({super.key, required this.detail});
  final TransactionDetail detail;
  @override
  Widget build(BuildContext context) => BondeDetailRow(
    label: detail.label,
    value: detail.value,
    copy: detail.copy,
    fontSize: 13,
    copyTooltip: 'Copy ${detail.label.toLowerCase()}',
  );
}

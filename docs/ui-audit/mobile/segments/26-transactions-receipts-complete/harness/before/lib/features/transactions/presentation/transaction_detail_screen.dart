import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/utils/date_helpers.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_back_button.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/core/widgets/bonde_detail_row.dart';
import 'package:bonde/core/widgets/bonde_refreshable.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:bonde/core/widgets/bonde_screen_background.dart';
import 'package:bonde/core/widgets/error_view.dart';
import 'package:bonde/features/cards/presentation/card_assets.dart';
import 'package:bonde/features/cards/presentation/widgets/card_png_icon.dart';
import '../data/transaction_record.dart';
import '../data/transactions_repository.dart';
import 'transaction_skeletons.dart';
import 'transaction_style.dart';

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

  Future<void> _openReceipt() async {
    await context.push(AppRoutes.transactionReceipt.withArg(_transaction!.id));
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) => BondeScaffold(
    title: 'Transaction Details',
    toolbarHeight: context.dsH(76),
    titleStyle: TextStyle(
      fontSize: context.dsSp(16),
      fontWeight: FontWeight.w500,
    ),
    leading: Padding(
      padding: EdgeInsets.only(left: context.dsW(12)),
      child: Center(
        child: BondeBackButton(
          size: 36,
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutes.transactions),
        ),
      ),
    ),
    background: const BondeSolidBackground(color: TransactionColors.background),
    body: BondeRefreshable(
      onRefresh: _load,
      padding: EdgeInsets.fromLTRB(
        context.dsW(20),
        0,
        context.dsW(20),
        context.dsH(16),
      ),
      child: _loading
          ? const TransactionDetailSkeleton()
          : _error != null
          ? ErrorView(message: _error!, onRetry: _load)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TransactionHeading(transaction: _transaction!),
                SizedBox(height: context.dsH(20)),
                const TransactionDivider(),
                SizedBox(height: context.dsH(20)),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Transaction activity',
                        style: TextStyle(
                          fontSize: context.dsSp(13),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (_transaction!.isDemo)
                      Text(
                        'Sample data',
                        style: TextStyle(
                          fontSize: context.dsSp(11),
                          color: TransactionColors.muted,
                        ),
                      ),
                  ],
                ),
                SizedBox(height: context.dsH(10)),
                for (final row in _transaction!.details)
                  TransactionDetailRow(detail: row),
                TransactionDetailRow(
                  detail: TransactionDetail(
                    'Transaction ID',
                    _transaction!.reference,
                    copy: true,
                  ),
                ),
                if (_transaction!.card case final card?) ...[
                  SizedBox(height: context.dsH(10)),
                  TransactionCardPanel(card: card),
                ],
                SizedBox(height: context.dsH(24)),
                const TransactionDisclaimer(),
                Align(
                  alignment: Alignment.center,
                  child: BondeButton.text(
                    onPressed: _openReceipt,
                    label: 'View Receipt',
                    labelFontSize: 12,
                  ),
                ),
              ],
            ),
    ),
  );
}

String transactionDate(TransactionRecord transaction) =>
    DateHelpers.full(transaction.createdAt);

Color transactionColor(TransactionRecord transaction) =>
    switch (transaction.statusLabel) {
      'Successful' => TransactionColors.success,
      'Pending' => TransactionColors.pending,
      _ => TransactionColors.failed,
    };

class TransactionHeading extends StatelessWidget {
  const TransactionHeading({super.key, required this.transaction});
  final TransactionRecord transaction;
  @override
  Widget build(BuildContext context) {
    final color = transactionColor(transaction);
    return Column(
      children: [
        SizedBox(height: context.dsH(2)),
        if (transaction.statusLabel == 'Successful')
          Image.asset(
            'assets/icons/wallet/withdrawal_successful.png',
            width: context.dsR(118),
            height: context.dsR(118),
            fit: BoxFit.contain,
          )
        else
          Container(
            width: context.dsR(118),
            height: context.dsR(118),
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
        SizedBox(height: context.dsH(12)),
        Text(
          transaction.title,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: context.dsSp(24),
            height: 1.2,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: context.dsH(4)),
        Text(
          transaction.subtitle,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: TransactionColors.muted,
            fontSize: context.dsSp(14),
            height: 1.3,
          ),
        ),
        SizedBox(height: context.dsH(8)),
        Text(
          transaction.signedAmount,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: context.dsSp(28),
            height: 1.2,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: context.dsH(6)),
        Text(
          transaction.statusLabel,
          style: TextStyle(
            color: color,
            fontSize: context.dsSp(12),
            height: 1.2,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class TransactionDetailRow extends StatelessWidget {
  const TransactionDetailRow({
    super.key,
    required this.detail,
    this.fontSize = 13,
  });
  final TransactionDetail detail;
  final double fontSize;
  @override
  Widget build(BuildContext context) => BondeDetailRow(
    label: detail.label,
    value: detail.value,
    copy: detail.copy,
    fontSize: fontSize,
    lineHeight: 1.25,
    labelFlex: 3,
    valueFlex: 5,
    verticalPadding: 7,
    copyButtonSize: 24,
    emphasized: detail.emphasized,
    valueColor: detail.highlight ? TransactionColors.success : null,
    labelColor: TransactionColors.muted,
    copyTooltip: 'Copy ${detail.label.toLowerCase()}',
  );
}

class TransactionDisclaimer extends StatelessWidget {
  const TransactionDisclaimer({super.key});
  @override
  Widget build(BuildContext context) => Text(
    'Transaction details are provided for reference. Information may vary depending on the transaction type and status.',
    style: TextStyle(
      color: TransactionColors.muted,
      fontSize: context.dsSp(11),
      height: 1.5,
    ),
  );
}

class TransactionCardPanel extends StatelessWidget {
  const TransactionCardPanel({super.key, required this.card});
  final TransactionCardSummary card;
  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(context.dsW(16)),
    decoration: BoxDecoration(
      color: TransactionColors.surface,
      borderRadius: BorderRadius.circular(context.dsR(20)),
      border: Border.all(color: TransactionColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: context.dsW(40),
              height: context.dsW(40),
              decoration: BoxDecoration(
                color: const Color(0xFF232326),
                borderRadius: BorderRadius.circular(context.dsR(12)),
              ),
              child: const Center(
                child: CardPngIcon(
                  CardAssets.selfDestruct,
                  color: Colors.white,
                  size: 24,
                ),
              ),
            ),
            SizedBox(width: context.dsW(12)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    card.name,
                    style: TextStyle(
                      fontSize: context.dsSp(14),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: context.dsH(4)),
                  Text(
                    '•••• ${card.last4}',
                    style: TextStyle(
                      fontSize: context.dsSp(12),
                      color: TransactionColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: context.dsH(12)),
        const Divider(color: TransactionColors.border, height: 1),
        SizedBox(height: context.dsH(8)),
        TransactionDetailRow(
          detail: TransactionDetail(
            'Card used',
            '${card.name} · •••• ${card.last4}',
          ),
        ),
        if (card.type case final type?)
          TransactionDetailRow(detail: TransactionDetail('Card type', type)),
        if (card.origin case final origin?)
          TransactionDetailRow(
            detail: TransactionDetail('Card origin', origin),
          ),
        if (card.status case final status?)
          TransactionDetailRow(
            detail: TransactionDetail('Card status', status),
          ),
      ],
    ),
  );
}

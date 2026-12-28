import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/di/di.dart';
import '../../../core/errors/api_failure.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/services/ui_feedback_service.dart';
import '../../../core/utils/date_helpers.dart';
import '../../../core/widgets/bonde_amount.dart';
import '../../../core/widgets/bonde_back_button.dart';
import '../../../core/widgets/bonde_button.dart';
import '../../../core/widgets/bonde_refreshable.dart';
import '../../../core/widgets/bonde_screen_background.dart';
import '../../approvals/presentation/approval_action_owner.dart';
import '../data/transaction_record.dart';
import '../data/transactions_repository.dart';
import 'transaction_ownership.dart';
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

class _TransactionDetailScreenState extends State<TransactionDetailScreen>
    with TransactionOwnedState<TransactionDetailScreen> {
  late final _repository = widget.repository ?? transactionsRepository();
  TransactionRecord? _transaction;
  String? _error;
  bool _loading = true;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant TransactionDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.transactionId != widget.transactionId) {
      _transaction = null;
      _load();
    }
  }

  Future<void> _load() async {
    if (!transactionOwned) return;
    final request = beginTransactionRead();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final transaction = await _repository.get(widget.transactionId);
      if (!transactionReadCurrent(request)) return;
      if (transaction.id != widget.transactionId) {
        throw const FormatException('Transaction identity mismatch');
      }
      if (transactionReadCurrent(request)) {
        setState(() => _transaction = transaction);
      }
    } catch (error) {
      if (transactionReadCurrent(request)) {
        setState(
          () => _error = error is ApiFailure
              ? error.message
              : 'Could not load this transaction.',
        );
      }
    } finally {
      if (transactionReadCurrent(request)) setState(() => _loading = false);
    }
  }

  Future<void> _openReceipt() => ownedTransactionNavigate<void>(
    context,
    () => context.push<void>(
      AppRoutes.transactionReceipt.withArg(widget.transactionId),
    ),
    onReturn: _load,
  );

  @override
  Widget build(BuildContext context) => TransactionScaffold(
    title: 'Transaction Details',
    toolbarHeight: 56,
    titleStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
    leading: Padding(
      padding: const EdgeInsets.only(left: 12),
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
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: _loading
          ? const TransactionDetailSkeleton()
          : _error != null
          ? TransactionErrorView(message: _error!, onRetry: _load)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TransactionHeading(transaction: _transaction!),
                const SizedBox(height: 16),
                const TransactionDivider(),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Transaction activity',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (_transaction!.isDemo)
                      const Text(
                        'Sample data',
                        style: TextStyle(
                          fontSize: 11,
                          color: TransactionColors.muted,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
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
                  const SizedBox(height: 10),
                  TransactionCardPanel(card: card),
                ],
                const SizedBox(height: 24),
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

String transactionDate(TransactionRecord transaction) => DateFormat(
  'd MMM yyyy, h:mm a',
).format(DateHelpers.display(transaction.createdAt));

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
        const SizedBox(height: 2),
        if (transaction.statusLabel == 'Successful')
          Image.asset(
            'assets/icons/wallet/withdrawal_successful.png',
            width: 112,
            height: 112,
            fit: BoxFit.contain,
          )
        else
          Container(
            width: 112,
            height: 112,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: .15),
              border: Border.all(color: color.withValues(alpha: .4), width: 2),
            ),
            child: Icon(
              switch (transaction.statusLabel) {
                'Pending' => Icons.schedule_rounded,
                _ => Icons.close_rounded,
              },
              color: color,
              size: 36,
            ),
          ),
        const SizedBox(height: 12),
        Text(
          transaction.title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 24,
            height: 1.2,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          transaction.subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: TransactionColors.muted,
            fontSize: 14,
            height: 1.3,
          ),
        ),
        const SizedBox(height: 8),
        BondeAmount(
          transaction.signedAmount,
          center: true,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 28,
            height: 1.2,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          transaction.statusLabel,
          style: TextStyle(
            color: color,
            fontSize: 12,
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
    this.fontSize = 12,
  });
  final TransactionDetail detail;
  final double fontSize;
  Future<void> _copy(BuildContext context) async {
    final owner = ApprovalActionOwner(context);
    try {
      if (!owner.active) return;
      await Clipboard.setData(ClipboardData(text: detail.value));
      if (owner.active) {
        getIt<UiFeedbackService>().showSnackBar('${detail.label} copied');
      }
    } catch (_) {
      if (owner.active) {
        getIt<UiFeedbackService>().showSnackBar(
          'Could not copy. Please try again.',
        );
      }
    } finally {
      owner.dispose();
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: LayoutBuilder(
      builder: (context, bounds) {
        final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.3;
        final label = Text(
          detail.label,
          style: TextStyle(
            fontFamily: 'Geist',
            fontSize: fontSize,
            color: detail.emphasized ? Colors.white : TransactionColors.muted,
            fontWeight: detail.emphasized ? FontWeight.w600 : FontWeight.w400,
            height: 1.35,
          ),
        );
        final value = Text(
          detail.value,
          textAlign: stacked ? TextAlign.start : TextAlign.end,
          style: TextStyle(
            fontFamily: detail.value.contains(RegExp(r'[₦$€£]'))
                ? 'Inter'
                : 'Geist',
            fontSize: fontSize,
            fontWeight: detail.emphasized ? FontWeight.w600 : FontWeight.w400,
            color: detail.highlight ? TransactionColors.success : Colors.white,
            height: 1.35,
          ),
        );
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: stacked
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [label, const SizedBox(height: 6), value],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 3, child: label),
                        const SizedBox(width: 12),
                        Expanded(flex: 5, child: value),
                      ],
                    ),
            ),
            if (detail.copy)
              SizedBox(
                width: 44,
                height: 44,
                child: IconButton(
                  tooltip: 'Copy ${detail.label.toLowerCase()}',
                  onPressed: () => _copy(context),
                  icon: const Icon(Icons.copy_outlined, size: 16),
                ),
              ),
          ],
        );
      },
    ),
  );
}

class TransactionDisclaimer extends StatelessWidget {
  const TransactionDisclaimer({super.key});
  @override
  Widget build(BuildContext context) => const Text(
    'Transaction details are provided for reference. Information may vary depending on the transaction type and status.',
    style: TextStyle(color: TransactionColors.muted, fontSize: 11, height: 1.5),
  );
}

class TransactionCardPanel extends StatelessWidget {
  const TransactionCardPanel({super.key, required this.card});
  final TransactionCardSummary card;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: TransactionColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: TransactionColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFF232326),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Center(child: Icon(Icons.bolt_outlined, size: 24)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    card.name,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '•••• ${card.last4}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: TransactionColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Divider(color: TransactionColors.border, height: 1),
        const SizedBox(height: 8),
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

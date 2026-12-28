import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/api_failure.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/bonde_button.dart';
import '../../../core/widgets/bonde_refreshable.dart';
import '../../../core/widgets/bonde_screen_background.dart';
import '../../../core/widgets/dashed_border_painter.dart';
import '../../../core/widgets/empty_state.dart';
import '../../approvals/presentation/approval_action_owner.dart';
import '../../wallet/data/wallet_repository.dart';
import '../data/transaction_filter.dart';
import '../data/transaction_record.dart';
import '../data/transactions_repository.dart';
import 'transaction_feed_tile.dart';
import 'transaction_filter_bottom_sheet.dart';
import 'transaction_ownership.dart';
import 'transaction_skeletons.dart';
import 'transaction_style.dart';


class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key, this.repository});
  final TransactionsRepository? repository;
  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen>
    with TransactionOwnedState<TransactionsScreen> {
  late final _repository = widget.repository ?? transactionsRepository();
  final _search = TextEditingController();
  final _items = <TransactionRecord>[];
  TransactionFilter _filter = const TransactionFilter();
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    walletRevision.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    walletRevision.removeListener(_load);
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!transactionOwned) return;
    final request = beginTransactionRead();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // Match card activity: load all pages before filtering, so a search or
      // effective status (including approval state) covers the full history.
      var response = await _repository.list();
      final items = [...response.items];
      while (response.hasNextPage) {
        if (!transactionReadCurrent(request)) return;
        final expectedPage = response.page + 1;
        response = await _repository.list(page: expectedPage);
        if (response.page != expectedPage) {
          throw const FormatException('Invalid transaction page');
        }
        items.addAll(response.items);
      }
      if (!transactionReadCurrent(request)) return;
      setState(() {
        _items
          ..clear()
          ..addAll({for (final item in items) item.id: item}.values);
        _items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      });
    } catch (error) {
      if (!transactionReadCurrent(request)) return;
      setState(
        () => _error = error is ApiFailure
            ? error.message
            : 'Could not load transactions.',
      );
    } finally {
      if (transactionReadCurrent(request)) setState(() => _loading = false);
    }
  }

  List<TransactionRecord> get _visible {
    final query = _search.text.trim().toLowerCase();
    return _items
        .where(
          (item) =>
              _filter.matches(item) &&
              '${item.title} ${item.typeLabel} ${item.id} ${item.reference} ${item.field('merchant') ?? ''}'
                  .toLowerCase()
                  .contains(query),
        )
        .toList();
  }

  Future<void> _openTransaction(String id) => ownedTransactionNavigate<void>(
    context,
    () => context.push<void>(AppRoutes.transactionDetail.withArg(id)),
    onReturn: _load,
  );
  Future<void> _makeTransfer() => ownedTransactionNavigate<void>(
    context,
    () => context.push<void>(AppRoutes.withdrawWallet),
    onReturn: _load,
  );
  Future<void> _openFilter() async {
    final owner = ApprovalActionOwner(context);
    try {
      if (!owner.active) return;
      final result = await owner.navigate(
        () => showTransactionFilterSheet(context, _filter),
      );
      if (owner.active && result != null) setState(() => _filter = result);
    } finally {
      owner.dispose();
    }
  }

  @override
  Widget build(BuildContext context) => TransactionScaffold(
    title: 'Transactions',
    titleStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
    background: const BondeSolidBackground(color: TransactionColors.background),
    centerTitle: false,
    showBack: false,
    body: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: TextField(
            controller: _search,
            style: const TextStyle(fontFamily: 'Geist', fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Search transactions',
              filled: true,
              fillColor: TransactionColors.surface,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 14,
              ),
              prefixIcon: const Icon(Icons.search, size: 18),
              suffixIcon: IconButton(
                onPressed: _openFilter,
                tooltip: 'Filter transactions',
                icon: Icon(
                  Icons.tune,
                  size: 20,
                  color: _filter.isDefault
                      ? TransactionColors.muted
                      : Brand.primary,
                ),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: TransactionColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: TransactionColors.border),
              ),
            ),
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() {}),
          ),
        ),
        Expanded(
          child: BondeRefreshable(
            onRefresh: _load,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: _loading
                ? const TransactionsListSkeleton()
                : _error != null
                ? TransactionErrorView(message: _error!, onRetry: _load)
                : _visible.isEmpty
                ? _EmptyTransactionsState(
                    filtered:
                        _search.text.trim().isNotEmpty || !_filter.isDefault,
                    onTransfer: _makeTransfer,
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final item
                          in _error == null && !_loading
                              ? _visible
                              : <TransactionRecord>[])
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: TransactionFeedTile(
                            item: item,
                            onTap: () => _openTransaction(item.id),
                          ),
                        ),
                    ],
                  ),
          ),
        ),
      ],
    ),
  );
}

class _EmptyTransactionsState extends StatelessWidget {
  const _EmptyTransactionsState({
    required this.filtered,
    required this.onTransfer,
  });
  final bool filtered;
  final VoidCallback onTransfer;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: context.dsH(filtered ? 16 : 32)),
    child: DashedBorder(
      color: TransactionColors.border,
      strokeWidth: 1,
      dashWidth: 4,
      dashSpace: 4,
      borderRadius: 28,
      child: Container(
        constraints: BoxConstraints(minHeight: filtered ? 320 : 440),
        decoration: BoxDecoration(
          color: TransactionColors.surface,
          borderRadius: BorderRadius.circular(28),
        ),
        child: EmptyState(
          illustration: Image.asset(
            'assets/icons/wallet/empty_transaction.png',
            width: 96,
            height: 96,
            fit: BoxFit.contain,
          ),
          title: filtered ? 'No matching transactions' : 'No transactions yet',
          titleStyle: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
          subtitle: filtered
              ? 'Try a different search or status filter.'
              : 'Once you send or receive money, every transaction will appear here.',
          subtitleStyle: const TextStyle(
            fontSize: 13,
            color: TransactionColors.muted,
            height: 1.4,
          ),
          padding: EdgeInsets.symmetric(
            horizontal: MediaQuery.textScalerOf(context).scale(1) > 1.3
                ? 12
                : 24,
            vertical: 32,
          ),
          action: filtered
              ? null
              : Center(
                  child: SizedBox(
                    width: MediaQuery.textScalerOf(context).scale(1) > 1.3
                        ? double.infinity
                        : 200,
                    child: BondeButton.primary(
                      onPressed: onTransfer,
                      label: 'Make a transfer',
                      borderRadius: 28,
                    ),
                  ),
                ),
        ),
      ),
    ),
  );
}

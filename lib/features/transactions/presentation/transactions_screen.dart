import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/errors/api_failure.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/bonde_button.dart';
import '../../../core/widgets/bonde_refreshable.dart';
import '../../../core/widgets/bonde_scaffold.dart';
import '../../../core/widgets/bonde_text_field.dart';
import '../../../core/widgets/bonde_transaction_tile.dart';
import '../../../core/widgets/error_view.dart';
import '../../cards/presentation/card_assets.dart';
import '../../cards/presentation/widgets/card_png_icon.dart';
import '../data/transaction_filter.dart';
import '../data/transaction_record.dart';
import '../data/transactions_repository.dart';
import 'transaction_filter_bottom_sheet.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key, this.repository});
  final TransactionsRepository? repository;
  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  late final _repository = widget.repository ?? transactionsRepository();
  final _search = TextEditingController();
  final _items = <TransactionRecord>[];
  TransactionFilter _filter = const TransactionFilter();
  String? _error;
  bool _loading = true;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final request = ++_request;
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
        if (!mounted || request != _request) return;
        response = await _repository.list(page: response.page + 1);
        items.addAll(response.items);
      }
      if (!mounted || request != _request) return;
      setState(() {
        _items
          ..clear()
          ..addAll(items);
      });
    } catch (error) {
      if (!mounted || request != _request) return;
      setState(
        () => _error = error is ApiFailure
            ? error.message
            : 'Could not load transactions.',
      );
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  List<TransactionRecord> get _visible {
    final query = _search.text.trim().toLowerCase();
    return _items
        .where(
          (item) =>
              _filter.matches(item) &&
              '${item.title} ${item.typeLabel} ${item.id} ${item.field('merchant') ?? ''}'
                  .toLowerCase()
                  .contains(query),
        )
        .toList();
  }

  Future<void> _makeTransfer() async {
    await context.push(AppRoutes.fundWallet);
    if (mounted) await _load();
  }

  Future<void> _openFilter() async {
    final result = await showTransactionFilterSheet(context, _filter);
    if (result != null && mounted) setState(() => _filter = result);
  }

  @override
  Widget build(BuildContext context) => BondeScaffold(
    title: 'Transactions',
    centerTitle: false,
    showBack: false,
    body: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            context.dsW(20),
            context.dsH(12),
            context.dsW(20),
            context.dsH(4),
          ),
          child: BondeTextField(
            controller: _search,
            hint: 'Search transactions',
            prefixIconAsset: CardAssets.search,
            suffixIcon: IconButton(
              onPressed: _openFilter,
              tooltip: 'Filter transactions',
              icon: CardPngIcon(
                CardAssets.filter,
                color: _filter.isDefault
                    ? Brand.onSurfaceVariant
                    : Brand.primary,
                size: 22,
              ),
            ),
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() {}),
          ),
        ),
        Expanded(
          child: BondeRefreshable(
            onRefresh: _load,
            padding: EdgeInsets.symmetric(
              horizontal: context.dsW(20),
              vertical: context.dsH(12),
            ),
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? ErrorView(message: _error!, onRetry: _load)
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
                          padding: const EdgeInsets.only(bottom: 10),
                          child: BondeTransactionTile(
                            title: item.title,
                            subtitle: item.typeLabel,
                            amount: item.signedAmount,
                            isPositive: item.isCredit,
                            leadingIcon: Icons.receipt_long_outlined,
                            status: switch (item.statusLabel) {
                              'Successful' => BondeTransactionStatus.successful,
                              'Failed' => BondeTransactionStatus.failed,
                              'Declined' => BondeTransactionStatus.declined,
                              _ => BondeTransactionStatus.pending,
                            },
                            onTap: () => context.push(
                              AppRoutes.transactionDetail.withArg(item.id),
                            ),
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
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: EdgeInsets.all(context.dsW(28)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/icons/wallet/empty_transaction.png',
            width: context.dsW(96),
            height: context.dsW(96),
            fit: BoxFit.contain,
          ),
          SizedBox(height: context.dsH(20)),
          Text(
            filtered ? 'No matching transactions' : 'No transactions yet',
            style: Theme.of(context).textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          SizedBox(height: context.dsH(8)),
          Text(
            filtered
                ? 'Try a different search or status filter.'
                : 'Once you send or receive money, every transaction will appear here.',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: Brand.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
          if (!filtered) ...[
            SizedBox(height: context.dsH(20)),
            BondeButton.primary(
              onPressed: onTransfer,
              label: 'Make a transfer',
            ),
          ],
        ],
      ),
    ),
  );
}

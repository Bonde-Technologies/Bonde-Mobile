import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/errors/api_failure.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/widgets/bonde_refreshable.dart';
import '../../../core/widgets/bonde_scaffold.dart';
import '../../../core/widgets/bonde_text_field.dart';
import '../../../core/widgets/bonde_transaction_tile.dart';
import '../../../core/widgets/error_view.dart';
import '../data/transaction_record.dart';
import '../data/transactions_repository.dart';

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
  String _status = 'All';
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
              (_status == 'All' || item.statusLabel == _status) &&
              '${item.title} ${item.typeLabel} ${item.id} ${item.field('merchant') ?? ''}'
                  .toLowerCase()
                  .contains(query),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) => BondeScaffold(
    title: 'Transactions',
    showBack: false,
    body: BondeRefreshable(
      onRefresh: _load,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BondeTextField(
            controller: _search,
            hint: 'Search transactions',
            prefixIcon: Icons.search,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final status in [
                  'All',
                  'Successful',
                  'Pending',
                  'Failed',
                  'Declined',
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(status),
                      selected: _status == status,
                      onSelected: (_) => setState(() => _status = status),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else if (_error != null)
            ErrorView(message: _error!, onRetry: _load)
          else if (_visible.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 48),
              child: Column(
                children: [
                  const Icon(Icons.receipt_long_outlined, size: 64),
                  const SizedBox(height: 16),
                  Text(
                    _search.text.isEmpty && _status == 'All'
                        ? 'No transactions yet'
                        : 'No matching transactions',
                  ),
                ],
              ),
            ),
          for (final item
              in _error == null && !_loading ? _visible : <TransactionRecord>[])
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
                onTap: () =>
                    context.push(AppRoutes.transactionDetail.withArg(item.id)),
              ),
            ),
        ],
      ),
    ),
  );
}

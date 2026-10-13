import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/di.dart';
import '../../../core/errors/api_failure.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/services/ui_feedback_service.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/bonde_refreshable.dart';
import '../../../core/widgets/bonde_scaffold.dart';
import '../../../core/widgets/bonde_snackbar.dart';
import '../../../core/widgets/bonde_text_field.dart';
import '../../../core/widgets/error_view.dart';
import '../data/card_models.dart';
import '../data/cards_repository.dart';
import 'card_assets.dart';
import 'widgets/card_history_timeline.dart';
import 'widgets/card_png_icon.dart';
import 'widgets/transaction_item_tile.dart';

/// The two card-scoped activity destinations share navigation and loading.
class CardActivityScreen extends StatefulWidget {
  const CardActivityScreen.transactions({
    super.key,
    required this.cardId,
    this.repository,
  }) : history = false;
  const CardActivityScreen.history({
    super.key,
    required this.cardId,
    this.repository,
  }) : history = true;

  final String cardId;
  final bool history;
  final CardsRepository? repository;

  @override
  State<CardActivityScreen> createState() => _CardActivityScreenState();
}

class _CardActivityScreenState extends State<CardActivityScreen> {
  late final CardsRepository _repository;
  final TextEditingController _searchController = TextEditingController();
  List<CardTransaction> _transactions = [];
  List<CardHistoryDto> _history = [];
  bool _loading = true;
  bool _loaded = false;
  String? _error;
  String _query = '';
  String _status = 'All';

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? getIt<CardsRepository>();
    _load();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      if (widget.history) {
        final entries = [...await _repository.history(widget.cardId)];
        if (!mounted) return;
        entries.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        setState(() => _history = entries);
      } else {
        // Include every page so search and status filters cover the whole card.
        var response = await _repository.transactions(widget.cardId);
        final items = [...response.items];
        while (response.hasNextPage) {
          if (!mounted) return;
          response = await _repository.transactions(
            widget.cardId,
            page: response.page + 1,
          );
          items.addAll(response.items);
        }
        if (!mounted) return;
        setState(() => _transactions = items);
      }
      _loaded = true;
    } catch (error) {
      if (!mounted) return;
      final message = error is ApiFailure
          ? error.message
          : 'Could not load card ${widget.history ? 'history' : 'transactions'}.';
      setState(() => _error = message);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        getIt<UiFeedbackService>().showSnackBar(
          message,
          type: FeedbackType.error,
        );
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _filter() async {
    final status = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Brand.surfaceContainer,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(title: Text('Transaction status')),
            for (final option in [
              'All',
              'Pending',
              'Successful',
              'Failed',
              'Declined',
            ])
              ListTile(
                title: Text(option),
                trailing: option == _status
                    ? const Icon(Icons.check, color: Brand.primary)
                    : null,
                onTap: () => Navigator.pop(context, option),
              ),
          ],
        ),
      ),
    );
    if (status != null && mounted) setState(() => _status = status);
  }

  String _transactionStatus(CardTransaction transaction) {
    if (transaction.status == CardTransactionStatus.fail) return 'Failed';
    if (transaction.approvalStatus == CardApprovalStatus.declined) {
      return 'Declined';
    }
    return transaction.isSettled ? 'Successful' : 'Pending';
  }

  @override
  Widget build(BuildContext context) => BondeScaffold(
    title: widget.history ? 'Card History Log' : 'Card Transactions',
    leading: Center(
      child: SizedBox.square(
        dimension: context.dsW(40),
        child: IconButton(
          tooltip: 'Back',
          style: IconButton.styleFrom(
            backgroundColor: Brand.surfaceContainer,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(context.dsR(12)),
            ),
          ),
          icon: Icon(Icons.arrow_back_ios_new, size: context.dsW(16)),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
    ),
    actions: [
      Padding(
        padding: EdgeInsets.only(right: context.dsW(16)),
        child: Center(
          child: Container(
            width: context.dsW(40),
            height: context.dsW(40),
            decoration: BoxDecoration(
              color: Brand.surfaceContainer,
              borderRadius: BorderRadius.circular(context.dsR(12)),
            ),
            child: PopupMenuButton<String>(
              tooltip: 'Card activity options',
              icon: const CardPngIcon(
                CardAssets.menu,
                color: Brand.onSurface,
                size: 18,
              ),
              onSelected: (value) => context.pushReplacement(
                (value == 'history'
                        ? AppRoutes.cardHistory
                        : AppRoutes.cardTransactions)
                    .withArg(widget.cardId),
              ),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: widget.history ? 'transactions' : 'history',
                  child: Row(
                    children: [
                      CardPngIcon(
                        widget.history
                            ? CardAssets.transaction
                            : CardAssets.historyLog,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          widget.history
                              ? 'View Transactions'
                              : 'View History Log',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ],
    body: Column(
      children: [
        if (!widget.history)
          Padding(
            padding: EdgeInsets.all(context.dsW(16)),
            child: BondeTextField(
              controller: _searchController,
              hint: 'Search transactions',
              prefixIconAsset: CardAssets.search,
              onChanged: (value) =>
                  setState(() => _query = value.trim().toLowerCase()),
              suffixIcon: IconButton(
                tooltip: 'Filter transactions',
                onPressed: _filter,
                icon: CardPngIcon(
                  CardAssets.filter,
                  color: _status == 'All'
                      ? Brand.onSurfaceVariant
                      : Brand.primary,
                ),
              ),
            ),
          ),
        Expanded(child: _body(context)),
      ],
    ),
  );

  Widget _body(BuildContext context) {
    if (_loading && !_loaded) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && !_loaded) {
      return ErrorView(message: _error!, onRetry: _load);
    }
    final transactions = _transactions
        .where(
          (item) =>
              (_status == 'All' || _transactionStatus(item) == _status) &&
              '${item.title} ${item.amountDisplay} ${_transactionStatus(item)}'
                  .toLowerCase()
                  .contains(_query),
        )
        .toList();
    return BondeRefreshable(
      onRefresh: _load,
      padding: EdgeInsets.all(context.dsW(16)),
      child: widget.history
          ? _history.isEmpty
                ? const Text('No changes to this card yet.')
                : Align(
                    alignment: Alignment.topCenter,
                    child: CardHistoryTimeline(entries: _history),
                  )
          : transactions.isEmpty
          ? Text(
              _transactions.isEmpty
                  ? 'No transactions on this card yet.'
                  : 'No matching transactions.',
            )
          : Column(
              children: [
                for (final transaction in transactions) ...[
                  TransactionItemTile(
                    transaction: transaction,
                    onTap: () => context.push(
                      AppRoutes.transactionDetail.withArg(transaction.id),
                    ),
                  ),
                  SizedBox(height: context.dsH(10)),
                ],
              ],
            ),
    );
  }
}

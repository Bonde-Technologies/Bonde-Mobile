import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/date_helpers.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_refreshable.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:bonde/core/widgets/bonde_snackbar.dart';
import 'package:bonde/core/widgets/error_view.dart';
import 'package:bonde/features/home/presentation/widgets/home_section_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../cards_detail_cubit.dart';
import '../data/card_models.dart';
import '../data/cards_repository.dart';
import 'card_assets.dart';
import 'widgets/agent_card_widget.dart';
import 'widgets/card_action_buttons_bar.dart';
import 'widgets/card_png_icon.dart';
import 'widgets/card_variant_details.dart';
import 'widgets/cards_skeletons.dart';
import 'widgets/create_card_controls.dart';
import 'widgets/transaction_item_tile.dart';

/// Card details: the card face, its lifecycle actions (pause/resume/destroy),
/// the variant rules panel and the card's recent transactions, wrapped in a
/// pull-to-refreshable, scrollable body.
///
/// The cubit is created per screen (the id is screen-bound); tests supply
/// their own via [cubit].
class CardDetailsScreen extends StatefulWidget {
  const CardDetailsScreen({super.key, required this.cardId, this.cubit});

  final String cardId;
  final CardDetailCubit? cubit;

  @override
  State<CardDetailsScreen> createState() => _CardDetailsScreenState();
}

class _CardDetailsScreenState extends State<CardDetailsScreen> {
  late final CardDetailCubit _cubit;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _cubit =
        widget.cubit ??
        CardDetailCubit(getIt<CardsRepository>(), getIt<LoggingService>());
    _cubit.load(widget.cardId);
  }

  Future<void> _togglePause(bool paused) async {
    setState(() => _busy = true);
    final ok = await _cubit.setPaused(paused: paused);
    if (!mounted) return;
    if (ok) {
      getIt<UiFeedbackService>().showSnackBar(
        paused ? 'Card paused.' : 'Card resumed.',
        type: FeedbackType.success,
      );
    }
    setState(() => _busy = false);
  }

  Future<void> _confirmDestroy() async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Destroy card?'),
        content: const Text(
          'This permanently destroys this card. It can no longer be used and '
          'the action cannot be undone.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Brand.error),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Destroy'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    final ok = await _cubit.destroy();
    if (!mounted) return;
    if (ok) {
      getIt<UiFeedbackService>().showSnackBar(
        'Card destroyed.',
        type: FeedbackType.success,
      );
    }
    setState(() => _busy = false);
  }

  void _showTransactions(CardDetailLoaded state) => _showDetailsSheet(
    'Card transactions',
    state.transactions.isEmpty
        ? const <Widget>[_NoTransactions()]
        : <Widget>[
            for (final transaction in state.transactions)
              TransactionItemTile(
                transaction: transaction,
                onTap: () {
                  Navigator.of(context).pop();
                  context.push(
                    AppRoutes.transactionDetail.withArg(transaction.id),
                  );
                },
              ),
          ],
  );

  void _showHistory(CardDetailLoaded state) => _showDetailsSheet(
    'History log',
    state.history.isEmpty
        ? const <Widget>[Text('No changes to this card yet.')]
        : <Widget>[
            for (final entry in state.history)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CardPngIcon(CardAssets.historyLog, size: 20),
                title: Text(entry.event.replaceAll(RegExp(r'[._]'), ' ')),
                subtitle: Text(DateHelpers.full(entry.createdAt.toLocal())),
              ),
          ],
  );

  void _showDetailsSheet(String title, List<Widget> children) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Brand.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(context.dsR(24)),
        ),
      ),
      builder: (context) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.7,
          child: Padding(
            padding: EdgeInsets.all(context.dsW(20)),
            child: Column(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    const CreateCardSheetCloseButton(),
                  ],
                ),
                SizedBox(height: context.dsH(16)),
                Expanded(child: ListView(children: children)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => BlocProvider<CardDetailCubit>.value(
    value: _cubit,
    child: BlocConsumer<CardDetailCubit, CardDetailState>(
      listener: (context, state) {
        if (state is CardDetailLoaded && state.error != null) {
          getIt<UiFeedbackService>().showSnackBar(
            state.error!,
            type: FeedbackType.error,
          );
        }
      },
      builder: (context, state) => BondeScaffold(
        title: 'Card Details',
        leading: Center(
          child: SizedBox.square(
            dimension: context.dsW(40),
            child: IconButton(
              style: IconButton.styleFrom(
                backgroundColor: Brand.surfaceContainer,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(context.dsR(12)),
                ),
              ),
              tooltip: 'Back',
              onPressed: () => Navigator.of(context).maybePop(),
              icon: Icon(Icons.arrow_back_ios_new, size: context.dsW(16)),
            ),
          ),
        ),
        actions: <Widget>[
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
                  tooltip: 'Card options',
                  enabled: state is CardDetailLoaded,
                  icon: const CardPngIcon(
                    CardAssets.menu,
                    color: Brand.onSurface,
                    size: 18,
                  ),
                  onSelected: (value) {
                    if (state is! CardDetailLoaded) return;
                    if (value == 'transactions') {
                      _showTransactions(state);
                    } else {
                      _showHistory(state);
                    }
                  },
                  itemBuilder: (_) => const <PopupMenuEntry<String>>[
                    PopupMenuItem(
                      value: 'transactions',
                      child: Row(
                        children: <Widget>[
                          CardPngIcon(CardAssets.transaction, size: 20),
                          SizedBox(width: 10),
                          Expanded(child: Text('View Transactions')),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'history',
                      child: Row(
                        children: <Widget>[
                          CardPngIcon(CardAssets.historyLog, size: 20),
                          SizedBox(width: 10),
                          Expanded(child: Text('View History Log')),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
        body: switch (state) {
          CardDetailInitial() ||
          CardDetailLoading() => const CardDetailSkeleton(),
          CardDetailFailure(:final failure) => ErrorView(
            message: failure.message,
            onRetry: () => _cubit.load(widget.cardId),
          ),
          CardDetailLoaded() => _buildContent(state),
        },
      ),
    ),
  );

  Widget _buildContent(CardDetailLoaded state) => BondeRefreshable(
    onRefresh: () => _cubit.refresh(widget.cardId),
    padding: EdgeInsets.symmetric(
      horizontal: context.dsW(16),
      vertical: context.dsH(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        AgentCardWidget(
          card: state.card,
          variant: state.variant,
          credentialsLoader: _cubit.credentials,
        ),
        SizedBox(height: context.dsH(16)),
        CardActionButtonsBar(
          card: state.card,
          busy: _busy,
          onPause: _togglePause,
          onEditRules: () => context.push(AppRoutes.createCard),
          onDestroy: _confirmDestroy,
        ),
        SizedBox(height: context.dsH(16)),
        CardVariantDetails(
          card: state.card,
          variant: state.variant,
          locks: state.locks,
          merchants: state.merchants,
          categories: state.categories,
        ),
        if (state.card.stateStatus == CardStateStatus.destroyed) ...<Widget>[
          SizedBox(height: context.dsH(16)),
          Container(
            padding: EdgeInsets.all(context.dsW(16)),
            decoration: BoxDecoration(
              color: Brand.rejectFill,
              border: Border.all(color: Brand.rejectBorder),
              borderRadius: BorderRadius.circular(context.dsR(16)),
            ),
            child: Text(
              'This card has been destroyed. Future payments will fail.',
              style: TextStyle(
                color: Brand.error,
                fontSize: context.dsSp(12),
                height: 1.3,
              ),
            ),
          ),
        ],
        SizedBox(height: context.dsH(16)),
        HomeSectionHeader(
          title: 'Recent transaction',
          actionLabel: 'View all',
          onAction: () => _showTransactions(state),
        ),
        SizedBox(height: context.dsH(12)),
        if (state.transactions.isEmpty)
          const _NoTransactions()
        else
          for (final transaction in state.transactions.take(5)) ...<Widget>[
            TransactionItemTile(
              key: ValueKey<String>(transaction.id),
              transaction: transaction,
              onTap: () => context.push(
                AppRoutes.transactionDetail.withArg(transaction.id),
              ),
            ),
            SizedBox(height: context.dsH(8)),
          ],
        SizedBox(height: context.dsH(12)),
      ],
    ),
  );
}

class _NoTransactions extends StatelessWidget {
  const _NoTransactions();

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(context.dsW(16)),
    decoration: BoxDecoration(
      color: Brand.surfaceContainer,
      borderRadius: BorderRadius.circular(context.dsR(16)),
    ),
    child: Text(
      'No transactions on this card yet.',
      style: TextStyle(
        color: Brand.onSurfaceVariant,
        fontSize: context.dsSp(14),
      ),
    ),
  );
}

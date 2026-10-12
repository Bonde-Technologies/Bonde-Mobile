import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_refreshable.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:bonde/core/widgets/bonde_screen_background.dart';
import 'package:bonde/core/widgets/bonde_snackbar.dart';
import 'package:bonde/core/widgets/error_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../cards_detail_cubit.dart';
import '../data/cards_repository.dart';
import 'widgets/agent_card_widget.dart';
import 'widgets/card_action_buttons_bar.dart';
import 'widgets/card_variant_details.dart';
import 'widgets/cards_skeletons.dart';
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
        title: 'Card details',
        centerTitle: true,
        background: const BondeBlurBackground(),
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
      horizontal: context.dsW(20),
      vertical: context.dsH(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        AgentCardWidget(card: state.card, variant: state.variant),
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
        SizedBox(height: context.dsH(20)),
        const _SectionHeader('Recent transactions'),
        SizedBox(height: context.dsH(8)),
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

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Text(
    label.toUpperCase(),
    style: TextStyle(
      color: Brand.onSurfaceVariant,
      fontSize: context.dsSp(12),
      fontWeight: FontWeight.w700,
      letterSpacing: 0.4,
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

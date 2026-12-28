import 'package:bonde/core/config/app_config.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/money_formatter.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_back_button.dart';
import 'package:bonde/core/widgets/bonde_refreshable.dart';
import 'package:bonde/core/widgets/bonde_snackbar.dart';
import 'package:bonde/features/home/presentation/widgets/home_section_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../finance/secure_card_screen.dart';
import '../cards_detail_cubit.dart';
import '../data/card_access.dart';
import '../data/card_models.dart';
import '../data/cards_repository.dart';
import 'card_assets.dart';
import 'cards_action_owner.dart';
import 'merchant_setup_screen.dart';
import 'widgets/agent_card_widget.dart';
import 'widgets/card_action_buttons_bar.dart';
import 'widgets/card_action_confirmation_sheet.dart';
import 'widgets/card_availability_notice.dart';
import 'widgets/card_png_icon.dart';
import 'widgets/card_variant_details.dart';
import 'widgets/cards_design.dart';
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
    final lease = CardsSessionLease(context);
    _cubit.isSessionActive = () => lease.active;
    _cubit.load(widget.cardId);
  }

  @override
  void dispose() {
    if (widget.cubit == null) _cubit.close();
    super.dispose();
  }

  Future<void> _togglePause(bool paused) async {
    if (_busy) return;
    final owner = CardsActionOwner(context);
    if (!owner.active) {
      owner.dispose();
      return;
    }
    setState(() => _busy = true);
    try {
      if (paused) {
        final confirmed = await owner.navigate(
          () =>
              showCardActionConfirmation(context, CardConfirmationAction.pause),
        );
        if (!mounted || !owner.active || confirmed != true) return;
      }
      final code = await confirmOwnedCardAction(context, owner);
      if (!mounted || !owner.active || code == null) return;
      final ok = await withCardAction(
        owner,
        () => _cubit.setPaused(paused: paused, passcode: code),
      );
      if (owner.active && ok) {
        getIt<UiFeedbackService>().showSnackBar(
          'Card action submitted. Refresh to check its status.',
          type: FeedbackType.success,
        );
      }
    } finally {
      owner.dispose();
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmDestroy() async {
    if (_busy) return;
    final owner = CardsActionOwner(context);
    if (!owner.active) {
      owner.dispose();
      return;
    }
    setState(() => _busy = true);
    try {
      final confirmed = await owner.navigate(
        () =>
            showCardActionConfirmation(context, CardConfirmationAction.destroy),
      );
      if (!mounted || !owner.active || confirmed != true) return;
      final code = await confirmOwnedCardAction(context, owner);
      if (!mounted || !owner.active || code == null) return;
      final ok = await withCardAction(
        owner,
        () => _cubit.destroy(passcode: code),
      );
      if (owner.active && ok) {
        getIt<UiFeedbackService>().showSnackBar(
          'Card destruction submitted. Refresh to check its status.',
          type: FeedbackType.success,
        );
      }
    } finally {
      owner.dispose();
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showTransactions(CardDetailLoaded state) =>
      context.push(AppRoutes.cardTransactions.withArg(state.card.id));

  Future<void> _displayCard() async {
    if (_busy) return;
    final owner = CardsActionOwner(context);
    if (!owner.active) {
      owner.dispose();
      return;
    }
    setState(() => _busy = true);
    try {
      final details = _cubit.state;
      if (details is! CardDetailLoaded ||
          details.card.externalReferenceId == null) {
        throw StateError('Card is not ready');
      }
      final code = await confirmOwnedCardAction(
        context,
        owner,
        reason: 'View card details in a secure, temporary session',
      );
      if (!mounted || !owner.active || code == null) return;
      await withCardAction(owner, () async {
        final finance = getIt<CardsRepository>().finance;
        final overview = await finance.overview();
        if (!mounted || !owner.active) return;
        final requestedAt = DateTime.now();
        final session = await finance.post(
          'cards/${widget.cardId}/display-session',
          {'passcode': code},
        );
        if (!mounted || !owner.active) return;
        final environment =
            (overview['capabilities'] as Map<String, dynamic>)['environment'];
        if (!const ['production', 'sandbox'].contains(environment) ||
            !validSecureCardSession(
              session,
              expectedCardId: details.card.externalReferenceId,
            )) {
          throw StateError('Invalid secure session');
        }
        final openingLease = CardsSessionLease(context);
        final result = await owner.navigate<SecureCardExit>(
          () => Navigator.of(context).push<SecureCardExit>(
            MaterialPageRoute(
              builder: (_) => SecureCardScreen(
                session: session,
                openingLease: openingLease,
                expiresAt: requestedAt.add(const Duration(seconds: 90)),
                cardLabel:
                    '${details.card.nickname ?? 'Card'} · •••• ${details.card.cardNumberLast4}',
                baseUrl: Uri.parse(getIt<AppConfig>().apiBaseUrl).origin,
                production: environment == 'production',
              ),
            ),
          ),
        );
        if (!owner.active) return;
        getIt<UiFeedbackService>().showSnackBar(
          result == SecureCardExit.expired
              ? 'Secure display expired. View card details again for a new session.'
              : 'Secure card details hidden. View again to open a new session.',
        );
        await _cubit.refresh(widget.cardId);
      });
    } catch (_) {
      if (owner.active) {
        getIt<UiFeedbackService>().showSnackBar(
          'Could not open card details. Please try again.',
          type: FeedbackType.error,
        );
      }
    } finally {
      owner.dispose();
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _moveFunds(
    CardDetailLoaded state, {
    required bool allocate,
  }) async {
    if (_busy) return;
    final owner = CardsActionOwner(context);
    if (!owner.active) {
      owner.dispose();
      return;
    }
    setState(() => _busy = true);
    final controller = TextEditingController();
    try {
      final amount = await owner.navigate(
        () => showDialog<String>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(
              allocate ? 'Add funds to card' : 'Return funds to wallet',
            ),
            content: TextField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'Amount in ${state.card.currency}',
                helperText: 'Card available: ${state.card.balance}',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  final value = controller.text.trim();
                  if (RegExp(r'^\d{1,12}(\.\d{1,2})?$').hasMatch(value) &&
                      (double.tryParse(value) ?? 0) > 0) {
                    Navigator.pop(dialogContext, value);
                  }
                },
                child: const Text('Review'),
              ),
            ],
          ),
        ),
      );
      WidgetsBinding.instance.addPostFrameCallback((_) => controller.dispose());
      if (!mounted || !owner.active || amount == null) return;
      final passcode = await confirmOwnedCardAction(
        context,
        owner,
        reason:
            '${allocate ? 'Allocate' : 'Return'} $amount ${state.card.currency}. Fee: 0.00.',
      );
      if (!mounted || !owner.active || passcode == null) return;
      setState(() => _busy = true);
      try {
        await withCardAction(
          owner,
          () => getIt<CardsRepository>().command(
            allocate ? 'ALLOCATE' : 'RETURN',
            passcode,
            cardId: state.card.id,
            currency: state.card.currency,
            amount: amount,
          ),
        );
        if (!mounted || !owner.active) return;
        await _cubit.refresh(state.card.id);
      } catch (error) {
        if (owner.active) {
          getIt<UiFeedbackService>().showSnackBar(
            error is ApiFailure
                ? error.message
                : 'Could not move funds. Check Banking & activity before retrying a pending action.',
            type: FeedbackType.error,
          );
        }
      } finally {
        if (mounted) setState(() => _busy = false);
      }
    } finally {
      owner.dispose();
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showHistory(CardDetailLoaded state) =>
      context.push(AppRoutes.cardHistory.withArg(state.card.id));

  Future<void> _editRules() async {
    if (_busy) return;
    final owner = CardsActionOwner(context);
    if (!owner.active) {
      owner.dispose();
      return;
    }
    setState(() => _busy = true);
    try {
      final saved = await owner.navigate(
        () =>
            context.push<bool>(AppRoutes.editCardRules.withArg(widget.cardId)),
      );
      if (owner.active && saved == true) await _cubit.refresh(widget.cardId);
    } finally {
      owner.dispose();
      if (mounted) setState(() => _busy = false);
    }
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
      builder: (context, state) => CardsScaffold(
        title: 'Card Details',
        leading: const Center(child: BondeBackButton()),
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
                    if (value == 'addFunds') {
                      _moveFunds(state, allocate: true);
                    } else if (value == 'returnFunds') {
                      _moveFunds(state, allocate: false);
                    } else if (value == 'transactions') {
                      _showTransactions(state);
                    } else {
                      _showHistory(state);
                    }
                  },
                  itemBuilder: (_) => <PopupMenuEntry<String>>[
                    if (state is CardDetailLoaded &&
                        state.card.status != CardStatus.cancelled &&
                        !state.card.isRetired) ...[
                      PopupMenuItem(
                        value: 'addFunds',
                        enabled:
                            !_busy && state.card.effectiveStatus != 'REVIEW',
                        child: const Text('Add funds'),
                      ),
                      PopupMenuItem(
                        value: 'returnFunds',
                        enabled: !_busy,
                        child: const Text('Return funds to wallet'),
                      ),
                      const PopupMenuDivider(),
                    ],
                    const PopupMenuItem(
                      value: 'transactions',
                      child: Row(
                        children: <Widget>[
                          CardPngIcon(CardAssets.transaction, size: 20),
                          SizedBox(width: 10),
                          Expanded(child: Text('View Transactions')),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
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
          CardDetailFailure(:final failure) => CardsFailureView(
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
        if (state.card.status != CardStatus.cancelled &&
            (state.availability?.needsAttention == true ||
                state.card.isExpired)) ...[
          CardAvailabilityNotice(
            status: state.card.isExpired
                ? const CardAvailability('EXPIRED')
                : state.availability!,
            cardId: state.card.id,
            onReturn: () => _cubit.refresh(widget.cardId),
          ),
          SizedBox(height: context.dsH(16)),
        ],
        AgentCardWidget(
          card: state.card,
          variant: state.variant,
          onReveal: _displayCard,
        ),
        SizedBox(height: context.dsH(16)),

        if (state.variant == CardVariant.merchantLocked &&
            !state.card.isRetired &&
            state.card.status != CardStatus.cancelled)
          TextButton(
            onPressed: () async {
              final owner = CardsActionOwner(context);
              final openingLease = CardsSessionLease(context);
              try {
                await owner.navigate(
                  () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => MerchantSetupScreen(
                        card: state.card,
                        openingLease: openingLease,
                      ),
                    ),
                  ),
                );
                if (owner.active) await _cubit.refresh(widget.cardId);
              } finally {
                owner.dispose();
              }
            },
            child: const Text('Set up or confirm a merchant'),
          ),
        if (state.card.isRetired)
          Text(
            const ['RETIRED', 'CLOSED'].contains(state.card.retirementStatus)
                ? 'Permanently destroyed. Your transaction history remains available.'
                : 'Destruction in progress. Funds return after provider deactivation and pending purchases resolve.',
          ),
        CardActionButtonsBar(
          card: state.card,
          busy: _busy,
          onPause: _togglePause,
          onEditRules: _editRules,
          onDestroy: _confirmDestroy,
        ),
        const SizedBox(height: 12),
        _CardBalancePanel(card: state.card),
        if (state.variant != CardVariant.standard) ...<Widget>[
          SizedBox(height: context.dsH(16)),
          CardVariantDetails(
            card: state.card,
            variant: state.variant,
            locks: state.locks,
            merchants: state.merchants,
            categories: state.categories,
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

class _CardBalancePanel extends StatelessWidget {
  const _CardBalancePanel({required this.card});

  final CardDto card;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    spacing: 12,
    runSpacing: 4,
    children: [
      const Text(
        'Available on card',
        style: TextStyle(fontSize: 12, color: Brand.onSurfaceVariant),
      ),
      Text(
        '${MoneyFormatter.format(card.balance, prefix: MoneyFormatter.prefixFor(card.currency))} ${card.currency}',
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          fontFamilyFallback: ['Inter'],
        ),
      ),
    ],
  );
}

import 'dart:async';

import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_load_more_indicator.dart';
import 'package:bonde/core/widgets/bonde_refreshable.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:bonde/core/widgets/bonde_snackbar.dart';
import 'package:bonde/core/widgets/bonde_text_field.dart';
import 'package:bonde/core/widgets/error_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../cards_list_cubit.dart';
import '../data/card_models.dart';
import '../data/cards_repository.dart';
import 'card_assets.dart';
import 'widgets/agent_card_widget.dart';
import 'widgets/card_png_icon.dart';
import 'widgets/cards_skeletons.dart';
import 'widgets/empty_cards_state.dart';
import 'widgets/filter_cards_bottom_sheet.dart';

/// Cards list: searchable, status/rule filterable, pull-to-refreshable and
/// paged feed of the user's virtual cards, each opening the detail screen.
///
/// Follows the approvals/notifications pattern: pass [cubit] to supply one, or
/// leave it null to resolve the app-scoped singleton from `getIt`.
class CardsScreen extends StatefulWidget {
  const CardsScreen({super.key, this.cubit, this.historyMode = false});

  final CardsListCubit? cubit;
  final bool historyMode;

  @override
  State<CardsScreen> createState() => _CardsScreenState();
}

class _CardsScreenState extends State<CardsScreen> {
  static const double _pageLead = 300;

  late final CardsListCubit _cubit;
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  CardsFilter _filter = const CardsFilter();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _cubit =
        widget.cubit ??
        (widget.historyMode
            ? CardsListCubit(getIt<CardsRepository>(), getIt<LoggingService>())
            : getIt<CardsListCubit>());
    _cubit.load();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    if (widget.historyMode && widget.cubit == null) _cubit.close();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.extentAfter < context.dsH(_pageLead)) {
      _cubit.loadMore();
    }
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      _cubit.search(query);
    });
  }

  Future<void> _openFilter() async {
    final result = await showFilterCardsSheet(context, _filter);
    if (result == null || result == _filter) return;
    setState(() => _filter = result);
    await _cubit.load(filter: result);
  }

  /// Opens the create-card wizard and refreshes on return so a freshly created
  /// card (or a mid-flow back) is reflected immediately.
  Future<void> _openCreateCard() async {
    await context.push<bool>(AppRoutes.createCard);
    if (!mounted) return;
    await _cubit.refresh();
  }

  Future<void> _openCard(String id) async {
    await context.push(
      (widget.historyMode ? AppRoutes.cardHistory : AppRoutes.cardDetail)
          .withArg(id),
    );
    if (mounted) await _cubit.refresh();
  }

  @override
  Widget build(BuildContext context) => BondeScaffold(
    title: widget.historyMode ? 'Card history' : 'Cards',
    centerTitle: false,
    showBack: widget.historyMode,
    actions: <Widget>[
      if (!widget.historyMode)
        Padding(
          padding: EdgeInsets.only(right: context.dsW(16)),
          child: Center(
            child: SizedBox.square(
              dimension: context.dsW(40),
              child: IconButton(
                onPressed: _openCreateCard,
                tooltip: 'Create a card',
                style: IconButton.styleFrom(
                  backgroundColor: Brand.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(context.dsR(12)),
                  ),
                ),
                icon: const Icon(Icons.add_rounded),
              ),
            ),
          ),
        ),
    ],
    body: BlocProvider<CardsListCubit>.value(
      value: _cubit,
      child: BlocListener<CardsListCubit, CardsListState>(
        listener: (context, state) {
          if (state is CardsListLoaded && state.error != null) {
            getIt<UiFeedbackService>().showSnackBar(
              state.error!,
              type: FeedbackType.error,
            );
          }
        },
        child: BlocBuilder<CardsListCubit, CardsListState>(
          builder: (context, state) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _buildToolbar(),
              Expanded(child: _buildBody(state)),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _buildToolbar() => Padding(
    padding: EdgeInsets.fromLTRB(
      context.dsW(20),
      context.dsH(12),
      context.dsW(20),
      context.dsH(4),
    ),
    child: BondeTextField(
      controller: _searchController,
      hint: 'Search cards',
      prefixIconAsset: CardAssets.search,
      suffixIcon: _FilterButton(active: !_filter.isDefault, onTap: _openFilter),
      textInputAction: TextInputAction.search,
      onChanged: _onSearchChanged,
    ),
  );

  Widget _buildBody(CardsListState state) => switch (state) {
    CardsListInitial() || CardsListLoading() => const CardsListSkeleton(),
    CardsListFailure(:final failure) => ErrorView(
      message: failure.message,
      onRetry: () => _cubit.load(filter: _filter),
    ),
    CardsListLoaded() => _buildFeed(state),
  };

  Widget _buildFeed(CardsListLoaded state) {
    final visible = _filtered(state);
    return BondeRefreshable(
      onRefresh: _cubit.refresh,
      controller: _scrollController,
      padding: EdgeInsets.symmetric(
        horizontal: context.dsW(20),
        vertical: context.dsH(12),
      ),
      child: visible.isEmpty
          ? state.items.isEmpty &&
                    _searchController.text.trim().isEmpty &&
                    _filter.isDefault
                ? EmptyCardsState(onCreate: _openCreateCard)
                : const EmptyCardsState(
                    title: 'No cards match',
                    subtitle: 'Try a different search or clear your filters.',
                  )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (final card in visible) ...<Widget>[
                  AgentCardWidget(
                    key: ValueKey<String>(card.id),
                    card: card,
                    variant: state.variantOf(card),
                    showStatus: true,
                    onTap: () => _openCard(card.id),
                  ),
                  SizedBox(height: context.dsH(12)),
                ],
                if (state.hasMore)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: BondeLoadMoreIndicator(),
                  ),
              ],
            ),
    );
  }

  /// Applies card type and expiry state over the server-filtered records.
  List<CardDto> _filtered(CardsListLoaded state) {
    final variant = _filter.variantType;
    return state.items
        .where(
          (card) =>
              (variant == null || state.variantOf(card) == variant) &&
              switch (_filter.status) {
                CardsStatusFilter.active =>
                  card.stateStatus == CardStateStatus.active,
                CardsStatusFilter.expired =>
                  card.isExpired || card.retirementReason == 'TIME_EXPIRED',
                _ => true,
              },
        )
        .toList();
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({required this.active, required this.onTap});

  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IconButton(
    onPressed: onTap,
    tooltip: 'Filter cards',
    icon: CardPngIcon(
      CardAssets.filter,
      color: active ? Brand.primary : Brand.onSurfaceVariant,
      size: 22,
    ),
  );
}

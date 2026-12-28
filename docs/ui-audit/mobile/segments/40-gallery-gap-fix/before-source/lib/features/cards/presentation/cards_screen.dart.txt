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
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../cards_list_cubit.dart';
import '../data/card_models.dart';
import '../data/cards_repository.dart';
import 'card_assets.dart';
import 'cards_action_owner.dart';
import 'widgets/agent_card_widget.dart';
import 'widgets/card_png_icon.dart';
import 'widgets/cards_design.dart';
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
  final _ownerToken = Object();
  StreamSubscription<dynamic>? _sessionChanges;
  String? _sessionKey;

  @override
  void initState() {
    super.initState();
    _cubit =
        widget.cubit ??
        (widget.historyMode
            ? CardsListCubit(getIt<CardsRepository>(), getIt<LoggingService>())
            : getIt<CardsListCubit>());
    _bindSession();
    _sessionChanges = CardsSessionLease(context).changes?.listen((_) {
      _bindSession();
    });
    _scrollController.addListener(_onScroll);
  }

  void _bindSession() {
    final lease = CardsSessionLease(context);
    if (!lease.active) {
      _cubit.detachOwner(_ownerToken);
      _sessionKey = null;
      return;
    }
    final key = '${lease.account}:${lease.revision}';
    if (key == _sessionKey) return;
    _sessionKey = key;
    _cubit.attachOwner(
      _ownerToken,
      lease.account!,
      lease.revision!,
      () => lease.active,
    );
    _filter = _cubit.filter;
    unawaited(_cubit.load());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _sessionChanges?.cancel();
    _cubit.detachOwner(_ownerToken);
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

  bool _navigating = false;
  Future<void> _openFilter() async {
    if (_navigating) return;
    final owner = CardsActionOwner(context);
    if (!owner.active) {
      owner.dispose();
      return;
    }
    _navigating = true;
    try {
      final result = await owner.navigate(
        () => showFilterCardsSheet(context, _filter),
      );
      if (!owner.active || result == null || result == _filter) return;
      setState(() => _filter = result);
      await _cubit.load(filter: result);
    } finally {
      owner.dispose();
      _navigating = false;
    }
  }

  Future<void> _openCreateCard() async {
    if (_navigating) return;
    final owner = CardsActionOwner(context);
    if (!owner.active) {
      owner.dispose();
      return;
    }
    _navigating = true;
    try {
      await owner.navigate(() => context.push<bool>(AppRoutes.createCard));
      if (owner.active) await _cubit.refresh();
    } finally {
      owner.dispose();
      _navigating = false;
    }
  }

  Future<void> _openCard(String id) async {
    if (_navigating) return;
    final current = _cubit.state;
    if (current is! CardsListLoaded || !current.items.any((c) => c.id == id)) {
      return;
    }
    final owner = CardsActionOwner(context);
    if (!owner.active) {
      owner.dispose();
      return;
    }
    _navigating = true;
    try {
      await owner.navigate(
        () => context.push<void>(
          (widget.historyMode ? AppRoutes.cardHistory : AppRoutes.cardDetail)
              .withArg(id),
        ),
      );
      if (owner.active) await _cubit.refresh();
    } finally {
      owner.dispose();
      _navigating = false;
    }
  }

  @override
  Widget build(BuildContext context) => CardsDesign(
    child: BondeScaffold(
      title: widget.historyMode ? 'Card history' : 'Cards',
      centerTitle: false,
      showBack: widget.historyMode,
      actions: <Widget>[
        if (!widget.historyMode)
          Padding(
            padding: EdgeInsets.only(right: context.dsW(16)),
            child: Center(
              child: SizedBox.square(
                dimension: 44.0,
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
    ),
  );

  Widget _buildToolbar() => Padding(
    padding: EdgeInsets.fromLTRB(16.0, context.dsH(12), 16.0, context.dsH(4)),
    child: TextField(
      controller: _searchController,
      decoration: cardSearchDecoration(
        'Search Card',
        suffix: _FilterButton(active: !_filter.isDefault, onTap: _openFilter),
      ),
      textInputAction: TextInputAction.search,
      onChanged: _onSearchChanged,
    ),
  );

  Widget _buildBody(CardsListState state) => switch (state) {
    CardsListInitial() || CardsListLoading() => const CardsListSkeleton(),
    CardsListFailure(:final failure) => CardsFailureView(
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
        horizontal: 16.0,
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
          : LayoutBuilder(
              builder: (context, box) {
                Widget face(CardDto card) => AgentCardWidget(
                  key: ValueKey<String>(card.id),
                  card: card,
                  variant: state.variantOf(card),
                  showStatus: true,
                  onTap: () => _openCard(card.id),
                );
                final stack =
                    MediaQuery.orientationOf(context) == Orientation.portrait &&
                    box.maxWidth >= 340 &&
                    MediaQuery.textScalerOf(context).scale(14) <= 16.8;
                final height = box.maxWidth * 204 / 356;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (stack)
                      SizedBox(
                        height: height + (visible.length - 1) * (height - 32),
                        child: Stack(
                          children: [
                            for (var i = 0; i < visible.length; i++)
                              Positioned(
                                top: i * (height - 32),
                                left: 0,
                                right: 0,
                                child: face(visible[i]),
                              ),
                          ],
                        ),
                      )
                    else
                      for (final card in visible) ...[
                        face(card),
                        const SizedBox(height: 12),
                      ],
                    if (state.hasMore)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: BondeLoadMoreIndicator(),
                      ),
                  ],
                );
              },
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

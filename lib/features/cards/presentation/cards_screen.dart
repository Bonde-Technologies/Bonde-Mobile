import 'dart:async';

import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_load_more_indicator.dart';
import 'package:bonde/core/widgets/bonde_refreshable.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:bonde/core/widgets/bonde_screen_background.dart';
import 'package:bonde/core/widgets/bonde_snackbar.dart';
import 'package:bonde/core/widgets/bonde_text_field.dart';
import 'package:bonde/core/widgets/error_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../cards_list_cubit.dart';
import '../data/card_models.dart';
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
  const CardsScreen({super.key, this.cubit});

  final CardsListCubit? cubit;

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
    _cubit = widget.cubit ?? getIt<CardsListCubit>();
    _cubit.load();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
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
    await context.push(AppRoutes.createCard);
    if (!mounted) return;
    await _cubit.refresh();
  }

  @override
  Widget build(BuildContext context) => BondeScaffold(
    title: 'Cards',
    centerTitle: true,
    showBack: false,
    background: const BondeBlurBackground(),
    actions: <Widget>[
      IconButton(
        onPressed: _openCreateCard,
        tooltip: 'Create a card',
        icon: const Icon(Icons.add_rounded, color: Brand.primary),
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
    child: Row(
      children: <Widget>[
        Expanded(
          child: BondeTextField(
            controller: _searchController,
            hint: 'Search cards',
            prefixIconAsset: CardAssets.search,
            textInputAction: TextInputAction.search,
            onChanged: _onSearchChanged,
          ),
        ),
        SizedBox(width: context.dsW(10)),
        _FilterButton(active: !_filter.isDefault, onTap: _openFilter),
      ],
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
          ? state.items.isEmpty
                ? EmptyCardsState(onCreate: _openCreateCard)
                : const EmptyCardsState(
                    title: 'No cards match',
                    subtitle: 'Try a different status or rules filter.',
                  )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (final card in visible) ...<Widget>[
                  AgentCardWidget(
                    key: ValueKey<String>(card.id),
                    card: card,
                    variant: state.variantOf(card),
                    onTap: () =>
                        context.push(AppRoutes.cardDetail.withArg(card.id)),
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

  /// Applies the client-side rules filter over the loaded page (the API can
  /// only filter by status).
  List<CardDto> _filtered(CardsListLoaded state) {
    final variant = _filter.variantType;
    if (variant == null) return state.items;
    return state.items
        .where((card) => state.variantOf(card) == variant)
        .toList();
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({required this.active, required this.onTap});

  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(context.dsR(14)),
      child: Container(
        width: context.dsW(48),
        height: context.dsW(48),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Brand.surfaceContainer,
          borderRadius: BorderRadius.circular(context.dsR(14)),
          border: active
              ? Border.all(color: Brand.primary.withValues(alpha: 0.6))
              : null,
        ),
        child: CardPngIcon(
          CardAssets.filter,
          color: active ? Brand.primary : Brand.onSurfaceVariant,
          size: 22,
        ),
      ),
    ),
  );
}

import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import 'data/card_models.dart';
import 'data/cards_repository.dart';

/// Cards list state.
sealed class CardsListState {
  const CardsListState();
}

class CardsListInitial extends CardsListState {
  const CardsListInitial();
}

class CardsListLoading extends CardsListState {
  const CardsListLoading();
}

class CardsListLoaded extends CardsListState {
  const CardsListLoaded({
    required this.items,
    required this.variants,
    required this.hasMore,
    this.isRefreshing = false,
    this.error,
  });

  final List<CardDto> items;

  /// Per-card presentation variant, keyed by card id. Missing keys fall back
  /// to [CardVariant.standard] (a failed lock fetch degrades to no badge).
  final Map<String, CardVariant> variants;
  final bool hasMore;

  /// True while a pull-to-refresh runs over data already on screen.
  final bool isRefreshing;

  /// Transient load/action error preserved for inline retry messaging.
  final String? error;

  CardVariant variantOf(CardDto card) =>
      variants[card.id] ?? CardVariant.standard;

  CardsListLoaded copyWith({
    List<CardDto>? items,
    Map<String, CardVariant>? variants,
    bool? hasMore,
    bool? isRefreshing,
    String? error,
    bool clearError = false,
  }) => CardsListLoaded(
    items: items ?? this.items,
    variants: variants ?? this.variants,
    hasMore: hasMore ?? this.hasMore,
    isRefreshing: isRefreshing ?? this.isRefreshing,
    error: clearError ? null : error ?? this.error,
  );
}

class CardsListFailure extends CardsListState {
  const CardsListFailure(this.failure);

  final ApiFailure failure;
}

/// Status selection for the card list. Expired fetches ACTIVE records and the
/// view then checks their expiry dates; it is not a backend CardStatus value.
enum CardsStatusFilter {
  all,
  active,
  expired,
  paused,
  cancelled;

  String? get backendFilter => switch (this) {
    CardsStatusFilter.all => null,
    CardsStatusFilter.active => 'effectiveStatus:ACTIVE',
    CardsStatusFilter.expired => 'effectiveStatus:EXPIRED',
    CardsStatusFilter.paused => 'effectiveStatus:PAUSED',
    CardsStatusFilter.cancelled => 'effectiveStatus:RETIRED',
  };

  String get label => switch (this) {
    CardsStatusFilter.all => 'All status',
    CardsStatusFilter.active => 'Active',
    CardsStatusFilter.expired => 'Expired',
    CardsStatusFilter.paused => 'Paused',
    CardsStatusFilter.cancelled => 'Destroyed',
  };
}

/// The sheet-produced filter. Status is applied server-side; the variant type
/// is applied client-side against the loaded variants map (the API cannot
/// filter by lock).
class CardsFilter {
  const CardsFilter({this.status = CardsStatusFilter.all, this.variantType});

  final CardsStatusFilter status;
  final CardVariant? variantType;

  bool get isDefault => status == CardsStatusFilter.all && variantType == null;

  @override
  bool operator ==(Object other) =>
      other is CardsFilter &&
      other.status == status &&
      other.variantType == variantType;

  @override
  int get hashCode => Object.hash(status, variantType);
}

/// Paged, pull-to-refreshable card list with server-side status filter,
/// debounced search and per-card variant fan-out.
///
/// The variant for a card requires one extra `GET /cards/:id/locks` call per
/// card on the page. Those calls are fault-isolated: a failed lock fetch just
/// leaves the card without a variant badge instead of taking the page down.
@LazySingleton()
class CardsListCubit extends Cubit<CardsListState> {
  CardsListCubit(this._repository, this._log) : super(const CardsListInitial());

  final CardsRepository _repository;
  final LoggingService _log;

  Object? _owner;
  String? _sessionKey;
  bool _wasBound = false;
  bool Function()? _ownerActive;
  bool get _readable =>
      !isClosed &&
      (!_wasBound || (_owner != null && (_ownerActive?.call() ?? false)));
  void attachOwner(
    Object owner,
    String account,
    int revision,
    bool Function() active,
  ) {
    final key = '$account:$revision';
    if (_sessionKey != key) {
      reset();
    } else {
      _request++;
    }
    _wasBound = true;
    _owner = owner;
    _sessionKey = key;
    _ownerActive = active;
  }

  void detachOwner(Object owner) {
    if (!identical(_owner, owner)) return;
    _owner = null;
    _ownerActive = null;
    reset();
  }

  static const int _pageSize = 20;

  String _query = '';
  CardsStatusFilter _status = CardsStatusFilter.all;
  CardVariant? _variantType;

  int _page = 1;
  bool _hasMore = true;
  bool _loadingMore = false;
  int _request = 0;

  CardsListLoaded? get _current {
    final state = this.state;
    return state is CardsListLoaded ? state : null;
  }

  CardsFilter get filter =>
      CardsFilter(status: _status, variantType: _variantType);

  void reset() {
    _request++;
    _query = '';
    _status = CardsStatusFilter.all;
    _variantType = null;
    _page = 1;
    _hasMore = true;
    _loadingMore = false;
    if (!isClosed) emit(const CardsListInitial());
  }

  Future<void> showAll() {
    _query = '';
    return load(filter: const CardsFilter());
  }

  /// Replaces the sticky filters and refetches the first page. Keeps the
  /// currently rendered feed visible while the new page loads.
  Future<void> load({CardsFilter? filter}) async {
    if (!_readable) return;
    if (filter != null) {
      _status = filter.status;
      _variantType = filter.variantType;
    }
    _page = 1;
    _hasMore = true;
    if (_current == null) emit(const CardsListLoading());
    await _fetch();
  }

  /// Debounced by the screen; refetches the first page with the new [query].
  Future<void> search(String query) async {
    if (!_readable) return;
    _query = query.trim();
    _page = 1;
    _hasMore = true;
    if (_current == null) emit(const CardsListLoading());
    await _fetch();
  }

  /// Pull-to-refresh. Keeps the current data on screen while it runs.
  Future<void> refresh() async {
    if (!_readable) return;
    final current = _current;
    if (current == null) return load();
    emit(current.copyWith(isRefreshing: true, clearError: true));
    await _fetch();
  }

  Future<void> loadMore() async {
    if (!_readable) return;
    final current = _current;
    if (current == null || !current.hasMore || _loadingMore) return;

    final request = _request;
    final nextPage = _page + 1;
    _loadingMore = true;
    try {
      final next = await _repository.list(
        page: nextPage,
        pageSize: _pageSize,
        q: _query,
        filter: _status.backendFilter,
      );
      if (!_readable || request != _request) return;
      final variants = await _loadVariants(next.items);
      if (!_readable || request != _request) return;
      final latest = _current;
      if (latest == null) return;
      _page = nextPage;
      _hasMore = next.hasNextPage;
      emit(
        latest.copyWith(
          items: <CardDto>[...latest.items, ...next.items],
          variants: <String, CardVariant>{...latest.variants, ...variants},
          hasMore: _hasMore,
        ),
      );
    } on ApiFailure catch (failure, stackTrace) {
      _log.error('[cards] loadMore failed', failure, stackTrace);
      if (!_readable || request != _request) return;
      final latest = _current;
      if (latest != null) emit(latest.copyWith(error: failure.message));
    } finally {
      if (request == _request) _loadingMore = false;
    }
  }

  Future<void> _fetch() async {
    if (!_readable) return;
    final request = ++_request;
    _loadingMore = false;
    try {
      final page = await _repository.list(
        page: 1,
        pageSize: _pageSize,
        q: _query,
        filter: _status.backendFilter,
      );
      if (!_readable || request != _request) return;
      final variants = await _loadVariants(page.items);
      if (!_readable || request != _request) return;
      _page = 1;
      _hasMore = page.hasNextPage;
      emit(
        CardsListLoaded(
          items: page.items,
          variants: variants,
          hasMore: _hasMore,
          isRefreshing: false,
        ),
      );
    } on ApiFailure catch (failure, stackTrace) {
      _log.error('[cards] load failed', failure, stackTrace);
      if (!_readable || request != _request) return;
      if (_current == null) {
        emit(CardsListFailure(failure));
      } else {
        emit(_current!.copyWith(isRefreshing: false, error: failure.message));
      }
    }
  }

  /// Fans out one `GET /cards/:id/locks` per card and resolves its variant,
  /// isolating failures so a dead endpoint degrades only that card's badge.
  Future<Map<String, CardVariant>> _loadVariants(List<CardDto> cards) async {
    final results = await Future.wait<CardVariant?>(cards.map(_cardVariant));
    final map = <String, CardVariant>{};
    for (int i = 0; i < cards.length; i++) {
      final variant = results[i];
      if (variant != null) map[cards[i].id] = variant;
    }
    return map;
  }

  Future<CardVariant?> _cardVariant(CardDto card) async {
    try {
      final locks = await _repository.locks(card.id);
      return card.variantFor(locks);
    } on ApiFailure catch (failure, stackTrace) {
      _log.error('[cards] variant for ${card.id} failed', failure, stackTrace);
      return null;
    } catch (error, stackTrace) {
      _log.error(
        '[cards] variant for ${card.id} failed unexpectedly',
        error,
        stackTrace,
      );
      return null;
    }
  }
}

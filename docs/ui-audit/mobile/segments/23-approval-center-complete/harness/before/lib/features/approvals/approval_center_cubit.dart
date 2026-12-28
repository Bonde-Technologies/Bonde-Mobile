import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import 'data/approval_item.dart';
import 'data/approvals_repository.dart';

/// Approval Center feed state — mirrors the notifications feed pattern.
sealed class ApprovalCenterState {
  const ApprovalCenterState();
}

class ApprovalCenterInitial extends ApprovalCenterState {
  const ApprovalCenterInitial();
}

class ApprovalCenterLoading extends ApprovalCenterState {
  const ApprovalCenterLoading();
}

class ApprovalCenterLoaded extends ApprovalCenterState {
  const ApprovalCenterLoaded({
    required this.items,
    required this.hasMore,
    this.error,
  });

  final List<ApprovalItem> items;
  final bool hasMore;

  /// Transient load/action error preserved for inline retry messaging.
  final String? error;
}

class ApprovalCenterFailure extends ApprovalCenterState {
  const ApprovalCenterFailure(this.failure);

  final ApiFailure failure;
}

/// The center's server-filter tabs: `All` maps to no filter, the rest to a
/// backend `filter=status:…`.
enum ApprovalCenterFilter {
  all,
  pending,
  approved,
  declined;

  String? get backendFilter => switch (this) {
    ApprovalCenterFilter.all => null,
    ApprovalCenterFilter.pending => 'status:PENDING',
    ApprovalCenterFilter.approved => 'status:APPROVED',
    ApprovalCenterFilter.declined => 'status:DECLINED',
  };
}

/// Paged approval feed with optimistic inline decisions.
@LazySingleton()
class ApprovalCenterCubit extends Cubit<ApprovalCenterState> {
  ApprovalCenterCubit(this._repository, this._log)
    : super(const ApprovalCenterInitial());

  final ApprovalsRepository _repository;
  final LoggingService _log;

  static const int _pageSize = 20;

  int _page = 1;
  bool _hasMore = true;
  bool _loadingMore = false;
  int _request = 0;

  /// Sticky backend query filter, set by [load] and reused by [loadMore] so a
  /// tab refetch keeps paging the same feed.
  String? _filter;

  ApprovalCenterLoaded? get _current {
    final state = this.state;
    return state is ApprovalCenterLoaded ? state : null;
  }

  void reset() {
    _request++;
    _filter = null;
    _page = 1;
    _hasMore = true;
    _loadingMore = false;
    if (!isClosed) emit(const ApprovalCenterInitial());
  }

  Future<void> load({bool refresh = true, String? filter}) async {
    final request = ++_request;
    _loadingMore = false;
    _filter = filter;
    _page = 1;
    _hasMore = true;
    if (_current == null) emit(const ApprovalCenterLoading());

    try {
      final page = await _repository.list(
        page: 1,
        pageSize: _pageSize,
        filter: _filter,
      );
      if (isClosed || request != _request) return;
      _hasMore = page.hasNextPage;
      emit(ApprovalCenterLoaded(items: page.items, hasMore: _hasMore));
    } on ApiFailure catch (failure, stackTrace) {
      if (isClosed || request != _request) return;
      _log.error('[approvals] load failed', failure, stackTrace);
      if (_current == null) {
        emit(ApprovalCenterFailure(failure));
      } else {
        emit(
          ApprovalCenterLoaded(
            items: _current!.items,
            hasMore: _hasMore,
            error: failure.message,
          ),
        );
      }
    }
  }

  Future<void> loadMore() async {
    final current = _current;
    if (current == null || !current.hasMore) return;
    if (_loadingMore) return;

    final request = _request;
    final nextPage = _page + 1;
    _loadingMore = true;
    try {
      final next = await _repository.list(
        page: nextPage,
        pageSize: _pageSize,
        filter: _filter,
      );
      if (isClosed || request != _request) return;
      _page = nextPage;
      _hasMore = next.hasNextPage;
      emit(
        ApprovalCenterLoaded(
          items: [...current.items, ...next.items],
          hasMore: _hasMore,
        ),
      );
    } on ApiFailure catch (failure, stackTrace) {
      if (isClosed || request != _request) return;
      _log.error('[approvals] loadMore failed', failure, stackTrace);
      emit(
        ApprovalCenterLoaded(
          items: current.items,
          hasMore: current.hasMore,
          error: failure.message,
        ),
      );
    } finally {
      if (request == _request) _loadingMore = false;
    }
  }

  /// Optimistically re-tints the card, then records the decision. Returns
  /// whether the server accepted it (false ⇒ revert + state.error).
  Future<bool> decide(
    ApprovalItem item, {
    required bool approve,
    required String passcode,
  }) async {
    final request = _request;
    final current = _current;
    if (current == null) return false;

    final optimised = item.copyWith(
      status: approve ? ApprovalStatus.approved : ApprovalStatus.declined,
    );
    emit(
      ApprovalCenterLoaded(
        items: _replace(current.items, optimised),
        hasMore: current.hasMore,
      ),
    );

    try {
      final updated = await _repository.decide(
        id: item.id,
        approve: approve,
        passcode: passcode,
      );
      if (isClosed || request != _request) return false;
      final latest = _current;
      if (latest == null) return true;
      emit(
        ApprovalCenterLoaded(
          items: _replace(latest.items, updated),
          hasMore: latest.hasMore,
        ),
      );
      return true;
    } on ApiFailure catch (failure, stackTrace) {
      _log.error('[approvals] decide failed', failure, stackTrace);
      if (isClosed || request != _request) return false;
      final latest = _current;
      if (latest != null) {
        emit(
          ApprovalCenterLoaded(
            // Revert the optimistic tint back to the pre-decision card.
            items: _replace(latest.items, item),
            hasMore: latest.hasMore,
            error: failure.message,
          ),
        );
      }
      return false;
    }
  }

  static List<ApprovalItem> _replace(
    List<ApprovalItem> items,
    ApprovalItem updated,
  ) => items.map((item) => item.id == updated.id ? updated : item).toList();
}

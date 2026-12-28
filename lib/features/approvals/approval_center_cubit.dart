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
    this.isRefreshing = false,
  });

  final List<ApprovalItem> items;
  final bool hasMore;
  final bool isRefreshing;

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

/// Server-confirmed decisions with screen/session-owned paged reads.
@LazySingleton()
class ApprovalCenterCubit extends Cubit<ApprovalCenterState> {
  ApprovalCenterCubit(this._repository, this._log)
    : super(const ApprovalCenterInitial());
  final ApprovalsRepository _repository;
  final LoggingService _log;
  static const _pageSize = 20;
  int _page = 1, _request = 0, _ownerEpoch = 0, _decisionTicket = 0;
  bool _hasMore = true, _loadingMore = false, _deciding = false;
  String? _filter, _sessionKey;
  Object? _owner;
  bool _bound = false;
  bool Function()? _active;
  bool get _readable =>
      !isClosed && (!_bound || (_owner != null && (_active?.call() ?? false)));
  String? get filter => _filter;
  ApprovalCenterLoaded? get _current =>
      state is ApprovalCenterLoaded ? state as ApprovalCenterLoaded : null;
  void attachOwner(
    Object token,
    String account,
    int revision,
    bool Function() active,
  ) {
    final key = '$account:$revision';
    _ownerEpoch++;
    if (_sessionKey != key) {
      reset();
    } else {
      _request++;
    }
    _bound = true;
    _owner = token;
    _sessionKey = key;
    _active = active;
  }

  void detachOwner(Object token) {
    if (!identical(token, _owner)) return;
    _owner = null;
    _active = null;
    _ownerEpoch++;
    reset();
  }

  void reset() {
    _request++;
    _ownerEpoch++;
    _decisionTicket++;
    _deciding = false;
    _filter = null;
    _page = 1;
    _hasMore = true;
    _loadingMore = false;
    if (!isClosed) emit(const ApprovalCenterInitial());
  }

  bool _accepts(ApprovalItem item) =>
      _filter == null || _filter!.endsWith(item.status.name.toUpperCase());
  Future<void> load({bool refresh = true, String? filter}) async {
    if (!_readable) return;
    final request = ++_request;
    _loadingMore = false;
    _filter = filter;
    _page = 1;
    _hasMore = true;
    final previous = _current;
    if (previous == null) {
      emit(const ApprovalCenterLoading());
    } else {
      emit(
        ApprovalCenterLoaded(
          items: previous.items.where(_accepts).toList(),
          hasMore: false,
          isRefreshing: true,
        ),
      );
    }
    try {
      final page = await _repository.list(
        page: 1,
        pageSize: _pageSize,
        filter: _filter,
      );
      if (!_readable || request != _request) return;
      _hasMore = page.hasNextPage;
      emit(
        ApprovalCenterLoaded(
          items: page.items.where(_accepts).toList(),
          hasMore: _hasMore,
        ),
      );
    } catch (error, stack) {
      if (!_readable || request != _request) return;
      _log.error('[approvals] load failed', error, stack);
      final failure = _failure(error, 'Could not load approvals.');
      final current = _current;
      if (current == null) {
        emit(ApprovalCenterFailure(failure));
      } else {
        emit(
          ApprovalCenterLoaded(
            items: current.items.where(_accepts).toList(),
            hasMore: current.hasMore,
            error: failure.message,
          ),
        );
      }
    }
  }

  Future<void> loadMore() async {
    final current = _current;
    if (!_readable || current == null || !current.hasMore || _loadingMore) {
      return;
    }
    final request = _request, nextPage = _page + 1;
    _loadingMore = true;
    try {
      final page = await _repository.list(
        page: nextPage,
        pageSize: _pageSize,
        filter: _filter,
      );
      if (!_readable || request != _request) return;
      final latest = _current;
      if (latest == null) return;
      _page = nextPage;
      _hasMore = page.hasNextPage;
      final merged = {
        for (final item in latest.items) item.id: item,
        for (final item in page.items.where(_accepts)) item.id: item,
      };
      emit(
        ApprovalCenterLoaded(items: merged.values.toList(), hasMore: _hasMore),
      );
    } catch (error, stack) {
      if (!_readable || request != _request) return;
      _log.error('[approvals] load more failed', error, stack);
      final latest = _current;
      if (latest != null) {
        emit(
          ApprovalCenterLoaded(
            items: latest.items,
            hasMore: latest.hasMore,
            error: _failure(error, 'Could not load more approvals.').message,
          ),
        );
      }
    } finally {
      if (request == _request) _loadingMore = false;
    }
  }

  Future<bool> decide(
    ApprovalItem item, {
    required bool approve,
    required String passcode,
  }) async {
    final current = _current;
    if (!_readable || current == null || _deciding) return false;
    final matches = current.items.where((value) => value.id == item.id);
    if (matches.isEmpty || matches.first.status != ApprovalStatus.pending) {
      return false;
    }
    final ownerEpoch = _ownerEpoch;
    final ticket = ++_decisionTicket;
    _deciding = true;
    _request++;
    _loadingMore = false;
    try {
      final updated = await _repository.decide(
        id: item.id,
        approve: approve,
        passcode: passcode,
      );
      if (!_readable || ownerEpoch != _ownerEpoch) return false;
      final latest = _current;
      if (latest != null) {
        final items = [
          for (final row in latest.items)
            if (row.id != updated.id) row else if (_accepts(updated)) updated,
        ];
        if (!_accepts(updated) && latest.hasMore) _page = 0;
        emit(
          ApprovalCenterLoaded(
            items: items,
            hasMore: latest.hasMore,
            error: updated.status == ApprovalStatus.pending
                ? 'The decision is not confirmed. Refresh its status before retrying.'
                : null,
          ),
        );
      }
      return updated.status ==
          (approve ? ApprovalStatus.approved : ApprovalStatus.declined);
    } catch (error, stack) {
      _log.error('[approvals] decision failed', error, stack);
      if (!_readable || ownerEpoch != _ownerEpoch) return false;
      final latest = _current;
      if (latest != null) {
        final changed = error is ApprovalAlreadyDecided ? error.item : null;
        final items = changed == null
            ? latest.items
            : [
                for (final row in latest.items)
                  if (row.id != changed.id)
                    row
                  else if (_accepts(changed))
                    changed,
              ];
        if (changed != null && !_accepts(changed) && latest.hasMore) _page = 0;
        emit(
          ApprovalCenterLoaded(
            items: items,
            hasMore: latest.hasMore,
            error: changed != null
                ? 'This request was already decided. Refresh to view current requests.'
                : _failure(
                    error,
                    'Could not confirm the decision. Refresh its status before retrying.',
                  ).message,
          ),
        );
      }
      return false;
    } finally {
      if (ticket == _decisionTicket) _deciding = false;
    }
  }

  static ApiFailure _failure(Object error, String fallback) =>
      error is ApiFailure
      ? error
      : ApiFailure(kind: FailureKind.server, message: fallback);
}

import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import 'data/notification_item.dart';
import 'data/notifications_repository.dart';

/// Notification feed state.
sealed class NotificationsState {
  const NotificationsState();
}

class NotificationsInitial extends NotificationsState {
  const NotificationsInitial();
}

class NotificationsLoading extends NotificationsState {
  const NotificationsLoading();
}

class NotificationsLoaded extends NotificationsState {
  const NotificationsLoaded({
    required this.items,
    required this.hasMore,
    this.error,
  });

  final List<NotificationItem> items;
  final bool hasMore;

  /// Transient load/action error preserved for inline retry messaging.
  final String? error;
}

class NotificationsFailure extends NotificationsState {
  const NotificationsFailure(this.failure);

  final ApiFailure failure;
}

/// Drives the in-app notification feed: paged list, mark single/read-all.
@LazySingleton()
class NotificationCubit extends Cubit<NotificationsState> {
  NotificationCubit(this._repository, this._log)
    : super(const NotificationsInitial());

  final NotificationsRepository _repository;
  final LoggingService _log;

  static const int _pageSize = 20;

  int _page = 1;
  bool _hasMore = true;
  bool _loadingMore = false;
  int _request = 0;
  int _unreadRequest = 0;
  final ValueNotifier<bool> _hasUnread = ValueNotifier(false);

  /// Independent of the feed's active filter and currently loaded pages.
  ValueListenable<bool> get hasUnread => _hasUnread;

  Future<void> refreshUnread() async {
    final request = ++_unreadRequest;
    try {
      final page = await _repository.list(
        page: 1,
        pageSize: 1,
        filter: 'status:UNREAD',
      );
      if (isClosed || request != _unreadRequest) return;
      _hasUnread.value = page.total > 0;
    } on ApiFailure catch (failure, stackTrace) {
      if (isClosed || request != _unreadRequest) return;
      _log.error('[notifications] unread check failed', failure, stackTrace);
    }
  }

  @override
  Future<void> close() {
    _unreadRequest++;
    _hasUnread.dispose();
    return super.close();
  }

  /// Sticky backend query filter (e.g. `status:UNREAD`), set by [load] and
  /// reused by [loadMore] so a filter-tab refetch keeps paging the same feed.
  String? _filter;

  NotificationsLoaded? get _current {
    final state = this.state;
    return state is NotificationsLoaded ? state : null;
  }

  void reset() {
    _request++;
    _unreadRequest++;
    _hasUnread.value = false;
    _filter = null;
    _page = 1;
    _hasMore = true;
    _loadingMore = false;
    if (!isClosed) emit(const NotificationsInitial());
  }

  Future<void> load({bool refresh = true, String? filter}) async {
    final request = ++_request;
    _loadingMore = false;
    _filter = filter;
    _page = 1;
    _hasMore = true;
    if (_current == null) emit(const NotificationsLoading());

    try {
      final page = await _repository.list(
        page: 1,
        pageSize: _pageSize,
        filter: _filter,
      );
      if (isClosed || request != _request) return;
      _hasMore = page.hasNextPage;
      emit(NotificationsLoaded(items: page.items, hasMore: _hasMore));
      await refreshUnread();
    } on ApiFailure catch (failure, stackTrace) {
      if (isClosed || request != _request) return;
      _log.error('[notifications] load failed', failure, stackTrace);
      if (_current == null) {
        emit(NotificationsFailure(failure));
      } else {
        emit(
          NotificationsLoaded(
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
        NotificationsLoaded(
          items: [...current.items, ...next.items],
          hasMore: _hasMore,
        ),
      );
    } on ApiFailure catch (failure, stackTrace) {
      if (isClosed || request != _request) return;
      _log.error('[notifications] loadMore failed', failure, stackTrace);
      emit(
        NotificationsLoaded(
          items: current.items,
          hasMore: current.hasMore,
          error: failure.message,
        ),
      );
    } finally {
      if (request == _request) _loadingMore = false;
    }
  }

  Future<void> markRead(NotificationItem item) async {
    if (!item.isUnread) return;
    final request = _request;
    final current = _current;
    if (current == null) return;

    emit(
      NotificationsLoaded(
        items: _replace(
          current.items,
          item.copyWith(status: NotificationStatus.read),
        ),
        hasMore: current.hasMore,
      ),
    );

    try {
      final updated = await _repository.markRead(item.id);
      if (isClosed || request != _request) return;
      final latest = _current;
      if (latest == null) return;
      emit(
        NotificationsLoaded(
          items: _replace(latest.items, updated),
          hasMore: latest.hasMore,
        ),
      );
      await refreshUnread();
    } on ApiFailure catch (failure, stackTrace) {
      _log.error('[notifications] markRead failed', failure, stackTrace);
      if (isClosed || request != _request) return;
      final latest = _current;
      if (latest == null) return;
      emit(
        NotificationsLoaded(
          items: _replace(latest.items, item),
          hasMore: latest.hasMore,
          error: failure.message,
        ),
      );
    }
  }

  Future<void> markAllRead() async {
    final request = _request;
    final current = _current;
    if (current == null) return;

    emit(
      NotificationsLoaded(
        items: current.items
            .map((item) => item.copyWith(status: NotificationStatus.read))
            .toList(),
        hasMore: current.hasMore,
      ),
    );

    try {
      await _repository.markAllRead();
      if (isClosed || request != _request) return;
      _unreadRequest++;
      _hasUnread.value = false;
    } on ApiFailure catch (failure, stackTrace) {
      _log.error('[notifications] markAllRead failed', failure, stackTrace);
      if (isClosed || request != _request) return;
      final latest = _current;
      if (latest == null) return;
      emit(
        NotificationsLoaded(
          items: latest.items.map((item) {
            final original = current.items
                .where((old) => old.id == item.id)
                .firstOrNull;
            return original == null
                ? item
                : item.copyWith(status: original.status);
          }).toList(),
          hasMore: latest.hasMore,
          error: failure.message,
        ),
      );
    }
  }

  static List<NotificationItem> _replace(
    List<NotificationItem> items,
    NotificationItem updated,
  ) => items.map((item) => item.id == updated.id ? updated : item).toList();
}

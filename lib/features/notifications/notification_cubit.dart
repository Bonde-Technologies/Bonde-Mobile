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
    this.loadingMore = false,
  });

  final List<NotificationItem> items;
  final bool hasMore;
  final bool loadingMore;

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

  final ValueNotifier<int?> _unreadCount = ValueNotifier(null);
  ValueListenable<int?> get unreadCount => _unreadCount;
  final Set<String> _reading = {};
  bool _readingAll = false;
  int _accountEpoch = 0;
  bool get writing => _readingAll || _reading.isNotEmpty;

  Future<void> refreshUnread() async {
    final request = ++_unreadRequest;
    try {
      final page = await _repository.list(
        page: 1,
        pageSize: 1,
        filter: 'status:UNREAD',
      );
      if (isClosed || request != _unreadRequest) return;
      _unreadCount.value = page.total;
      _hasUnread.value = page.total > 0;
    } catch (error, stack) {
      if (isClosed || request != _unreadRequest) return;
      _unreadCount.value = null;
      _log.error('[notifications] unread check failed', error, stack);
    }
  }

  @override
  Future<void> close() {
    _unreadRequest++;
    _hasUnread.dispose();
    _unreadCount.dispose();
    return super.close();
  }

  String? _filter;
  NotificationsLoaded? get _current =>
      state is NotificationsLoaded ? state as NotificationsLoaded : null;
  void detachFeed() {
    _request++;
    _loadingMore = false;
  }

  void reset() {
    _accountEpoch++;
    detachFeed();
    _unreadRequest++;
    _hasUnread.value = false;
    _unreadCount.value = null;
    _filter = null;
    _page = 1;
    _hasMore = true;
    _reading.clear();
    _readingAll = false;
    if (!isClosed) emit(const NotificationsInitial());
  }

  ApiFailure _failure(Object error) => error is ApiFailure
      ? error
      : const ApiFailure(
          kind: FailureKind.unknown,
          message: 'Unable to update notifications. Please try again.',
        );

  Future<void> load({bool refresh = true, String? filter}) async {
    final request = ++_request;
    final previous = filter == _filter ? _current : null;
    _filter = filter;
    _loadingMore = false;
    _page = 1;
    _hasMore = true;
    // Switching filters never presents the previous filter as a new result.
    emit(const NotificationsLoading());
    try {
      final page = await _repository.list(
        page: 1,
        pageSize: _pageSize,
        filter: filter,
      );
      if (isClosed || request != _request) return;
      _hasMore = page.hasNextPage;
      emit(NotificationsLoaded(items: page.items, hasMore: _hasMore));
      await refreshUnread();
    } catch (error, stack) {
      if (isClosed || request != _request) return;
      _log.error('[notifications] load failed', error, stack);
      final failure = _failure(error);
      emit(
        previous == null
            ? NotificationsFailure(failure)
            : NotificationsLoaded(
                items: previous.items,
                hasMore: previous.hasMore,
                error: failure.message,
              ),
      );
    }
  }

  Future<void> loadMore() async {
    final current = _current;
    if (current == null || !current.hasMore || _loadingMore || writing) return;
    final request = _request;
    final nextPage = _page + 1;
    _loadingMore = true;
    emit(
      NotificationsLoaded(
        items: current.items,
        hasMore: current.hasMore,
        loadingMore: true,
      ),
    );
    try {
      final next = await _repository.list(
        page: nextPage,
        pageSize: _pageSize,
        filter: _filter,
      );
      if (isClosed || request != _request) return;
      final latest = _current;
      if (latest == null) return;
      _page = nextPage;
      _hasMore = next.hasNextPage;
      final byId = {for (final i in latest.items) i.id: i};
      for (final i in next.items) {
        byId.putIfAbsent(i.id, () => i);
      }
      emit(NotificationsLoaded(items: byId.values.toList(), hasMore: _hasMore));
    } catch (error, stack) {
      if (isClosed || request != _request) return;
      _log.error('[notifications] page failed', error, stack);
      final latest = _current;
      if (latest != null) {
        emit(
          NotificationsLoaded(
            items: latest.items,
            hasMore: latest.hasMore,
            error: _failure(error).message,
          ),
        );
      }
    } finally {
      if (request == _request) _loadingMore = false;
    }
  }

  Future<void> markRead(NotificationItem item) async {
    if (!item.isUnread || _readingAll || !_reading.add(item.id)) return;
    final account = _accountEpoch;
    // Invalidate a page captured before this mutation.
    final request = ++_request;
    _loadingMore = false;
    try {
      final updated = await _repository.markRead(item.id);
      if (isClosed || account != _accountEpoch) return;
      if (request == _request) {
        final current = _current;
        if (current != null) {
          emit(
            NotificationsLoaded(
              items: current.items
                  .map((i) => i.id == updated.id ? updated : i)
                  .where((i) => _filter == null || i.isUnread)
                  .toList(),
              hasMore: current.hasMore,
            ),
          );
        }
      }
      // Removing an unread entry shifts offset pagination; restart from page one.
      if (_filter == 'status:UNREAD' && request == _request) {
        await load(filter: _filter);
      }
      await refreshUnread();
    } catch (error, stack) {
      if (isClosed || account != _accountEpoch || request != _request) return;
      _log.error('[notifications] read failed', error, stack);
      final current = _current;
      if (current != null) {
        emit(
          NotificationsLoaded(
            items: current.items,
            hasMore: current.hasMore,
            error: _failure(error).message,
          ),
        );
      }
    } finally {
      if (account == _accountEpoch) _reading.remove(item.id);
    }
  }

  Future<void> markAllRead() async {
    if (writing || _current == null) return;
    _readingAll = true;
    final account = _accountEpoch;
    final request = ++_request;
    _loadingMore = false;
    try {
      await _repository.markAllRead();
      if (isClosed || account != _accountEpoch) return;
      if (request == _request) await load(filter: _filter);
      // A concurrent incoming notification may still be unread.
      await refreshUnread();
    } catch (error, stack) {
      if (isClosed || account != _accountEpoch || request != _request) return;
      _log.error('[notifications] read-all failed', error, stack);
      final current = _current;
      if (current != null) {
        emit(
          NotificationsLoaded(
            items: current.items,
            hasMore: current.hasMore,
            error: _failure(error).message,
          ),
        );
      }
    } finally {
      if (account == _accountEpoch) _readingAll = false;
    }
  }
}

import 'dart:async';

import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/paginated_response.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/features/notifications/data/notification_item.dart';
import 'package:bonde/features/notifications/data/notifications_repository.dart';
import 'package:bonde/features/notifications/notification_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepository extends Mock implements NotificationsRepository {}

class _MockLog extends Mock implements LoggingService {}

NotificationItem _item(
  String id, {
  NotificationStatus status = NotificationStatus.unread,
}) => NotificationItem(
  id: id,
  title: 'Notification $id',
  content: '',
  status: status,
  type: NotificationType.system,
  createdAt: DateTime.utc(2026, 1, 5, 10),
);

PaginatedResponse<NotificationItem> _page(
  List<NotificationItem> items, {
  int page = 1,
  bool hasNext = false,
}) => PaginatedResponse<NotificationItem>(
  items: items,
  total: items.length,
  page: page,
  pageSize: 20,
  totalPages: hasNext ? page + 1 : page,
);

void main() {
  late _MockRepository repo;
  late _MockLog log;
  late NotificationCubit cubit;

  setUp(() {
    repo = _MockRepository();
    log = _MockLog();
    when(() => log.error(any(), any(), any())).thenReturn(null);
    when(
      () => repo.list(
        page: any(named: 'page'),
        pageSize: any(named: 'pageSize'),
        filter: any(named: 'filter'),
        q: any(named: 'q'),
      ),
    ).thenAnswer((_) async => _page(<NotificationItem>[]));
    cubit = NotificationCubit(repo, log);
    addTearDown(cubit.close);
  });

  void unreadTotal(int total) {
    when(
      () => repo.list(page: 1, pageSize: 1, filter: 'status:UNREAD'),
    ).thenAnswer(
      (_) async => PaginatedResponse<NotificationItem>(
        items: const [],
        total: total,
        page: 1,
        pageSize: 1,
        totalPages: total,
      ),
    );
  }

  test(
    'unread indicator uses the server total independently of loaded items',
    () async {
      unreadTotal(25);
      await cubit.load();
      expect((cubit.state as NotificationsLoaded).items, isEmpty);
      expect(cubit.hasUnread.value, isTrue);
      unreadTotal(0);
      await cubit.refreshUnread();
      expect(cubit.hasUnread.value, isFalse);
    },
  );

  test('failed unread checks preserve the last known indicator', () async {
    unreadTotal(1);
    await cubit.refreshUnread();
    when(
      () => repo.list(page: 1, pageSize: 1, filter: 'status:UNREAD'),
    ).thenThrow(
      const ApiFailure(kind: FailureKind.network, message: 'Offline'),
    );
    await cubit.refreshUnread();
    expect(cubit.hasUnread.value, isTrue);
  });

  test(
    'reset clears unread status and ignores a previous account response',
    () async {
      unreadTotal(1);
      await cubit.refreshUnread();
      final pending = Completer<PaginatedResponse<NotificationItem>>();
      when(
        () => repo.list(page: 1, pageSize: 1, filter: 'status:UNREAD'),
      ).thenAnswer((_) => pending.future);
      final refresh = cubit.refreshUnread();
      cubit.reset();
      pending.complete(_page([_item('old-account')]));
      await refresh;
      expect(cubit.hasUnread.value, isFalse);
    },
  );

  test('reading the last unread notification clears the indicator', () async {
    unreadTotal(1);
    when(
      () => repo.list(page: 1, pageSize: 20, filter: null),
    ).thenAnswer((_) async => _page([_item('last')]));
    when(() => repo.markRead('last')).thenAnswer((_) async {
      unreadTotal(0);
      return _item('last', status: NotificationStatus.read);
    });
    await cubit.load();
    expect(cubit.hasUnread.value, isTrue);
    await cubit.markRead(_item('last'));
    expect(cubit.hasUnread.value, isFalse);
  });

  test('mark all read clears unread status only after success', () async {
    unreadTotal(30);
    await cubit.load();
    when(repo.markAllRead).thenThrow(
      const ApiFailure(kind: FailureKind.network, message: 'Offline'),
    );
    await cubit.markAllRead();
    expect(cubit.hasUnread.value, isTrue);
    when(
      repo.markAllRead,
    ).thenAnswer((_) async => const MarkAllReadResult(updated: 30));
    await cubit.markAllRead();
    expect(cubit.hasUnread.value, isFalse);
  });

  NotificationItem item(String id) => _item(id);

  test('load passes the given filter through to the repository', () async {
    when(
      () => repo.list(page: 1, pageSize: 20, filter: 'status:UNREAD', q: null),
    ).thenAnswer((_) async => _page(<NotificationItem>[item('n1')]));

    await cubit.load(filter: 'status:UNREAD');

    verify(
      () => repo.list(page: 1, pageSize: 20, filter: 'status:UNREAD', q: null),
    ).called(1);
    final state = cubit.state as NotificationsLoaded;
    expect(state.items, hasLength(1));
  });

  test('a null filter requests the full feed', () async {
    await cubit.load();

    verify(
      () => repo.list(page: 1, pageSize: 20, filter: null, q: null),
    ).called(1);
  });

  test('loadMore keeps paging with the filter set by load', () async {
    when(
      () => repo.list(page: 1, pageSize: 20, filter: 'status:UNREAD', q: null),
    ).thenAnswer(
      (_) async => _page(<NotificationItem>[item('n1')], hasNext: true),
    );
    when(
      () => repo.list(page: 2, pageSize: 20, filter: 'status:UNREAD', q: null),
    ).thenAnswer((_) async => _page(<NotificationItem>[item('n2')]));

    await cubit.load(filter: 'status:UNREAD');
    await cubit.loadMore();

    verify(
      () => repo.list(page: 2, pageSize: 20, filter: 'status:UNREAD', q: null),
    ).called(1);
    final state = cubit.state as NotificationsLoaded;
    expect(state.items.map((i) => i.id), <String>['n1', 'n2']);
    expect(state.hasMore, isFalse);
  });

  test('markRead transitions an unread item to read', () async {
    when(
      () => repo.list(page: 1, pageSize: 20, filter: null, q: null),
    ).thenAnswer((_) async => _page(<NotificationItem>[item('n1')]));
    when(
      () => repo.markRead('n1'),
    ).thenAnswer((_) async => _item('n1', status: NotificationStatus.read));

    await cubit.load();
    final loaded = cubit.state as NotificationsLoaded;
    await cubit.markRead(loaded.items.first);

    final state = cubit.state as NotificationsLoaded;
    expect(state.items.single.isUnread, isFalse);
    expect(state.items.single.status, NotificationStatus.read);
    verify(() => repo.markRead('n1')).called(1);
  });

  test('a first-page failure with no data emits a failure state', () async {
    when(
      () => repo.list(page: 1, pageSize: 20, filter: null, q: null),
    ).thenThrow(
      const ApiFailure(kind: FailureKind.network, message: 'Offline'),
    );

    await cubit.load();

    expect(cubit.state, isA<NotificationsFailure>());
    expect((cubit.state as NotificationsFailure).failure.message, 'Offline');
  });

  test(
    'a load failure with data preserves the list and surfaces the error',
    () async {
      when(
        () => repo.list(page: 1, pageSize: 20, filter: null, q: null),
      ).thenAnswer((_) async => _page(<NotificationItem>[item('n1')]));
      await cubit.load();

      when(
        () =>
            repo.list(page: 1, pageSize: 20, filter: 'status:UNREAD', q: null),
      ).thenThrow(
        const ApiFailure(kind: FailureKind.network, message: 'Offline'),
      );
      await cubit.load(filter: 'status:UNREAD');

      final state = cubit.state as NotificationsLoaded;
      expect(state.error, 'Offline');
      expect(state.items, hasLength(1));
    },
  );
  test('a late filter response cannot replace the newest selection', () async {
    final first = Completer<PaginatedResponse<NotificationItem>>();
    when(
      () => repo.list(page: 1, pageSize: 20, filter: null, q: null),
    ).thenAnswer((_) => first.future);
    when(
      () => repo.list(page: 1, pageSize: 20, filter: 'status:UNREAD', q: null),
    ).thenAnswer((_) async => _page([item('new')]));
    final stale = cubit.load();
    await cubit.load(filter: 'status:UNREAD');
    first.complete(_page([item('old')]));
    await stale;
    expect((cubit.state as NotificationsLoaded).items.single.id, 'new');
  });
  test('a rejected mark-read restores the unread state', () async {
    when(
      () => repo.list(page: 1, pageSize: 20, filter: null, q: null),
    ).thenAnswer((_) async => _page([item('n1')]));
    when(() => repo.markRead('n1')).thenThrow(
      const ApiFailure(kind: FailureKind.network, message: 'Offline'),
    );
    await cubit.load();
    await cubit.markRead(item('n1'));
    expect((cubit.state as NotificationsLoaded).items.single.isUnread, isTrue);
    expect((cubit.state as NotificationsLoaded).error, 'Offline');
  });
  test(
    'reset prevents an old account response from restoring the feed',
    () async {
      final response = Completer<PaginatedResponse<NotificationItem>>();
      when(
        () => repo.list(page: 1, pageSize: 20, filter: null, q: null),
      ).thenAnswer((_) => response.future);
      final pending = cubit.load();
      cubit.reset();
      response.complete(_page([item('previous-account')]));
      await pending;
      expect(cubit.state, isA<NotificationsInitial>());
    },
  );
}

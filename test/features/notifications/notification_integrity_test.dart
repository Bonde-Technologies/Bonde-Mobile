import 'dart:async';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/paginated_response.dart';
import 'package:bonde/core/notifications/notification_models.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/features/notifications/data/notification_item.dart';
import 'package:bonde/features/notifications/data/notifications_repository.dart';
import 'package:bonde/features/notifications/notification_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class Repo extends Mock implements NotificationsRepository {}

class Log extends Mock implements LoggingService {}

NotificationItem item(String id) => NotificationItem(
  id: id,
  title: id,
  content: 'An account update',
  status: NotificationStatus.unread,
  type: NotificationType.system,
  createdAt: DateTime(2026),
);
PaginatedResponse<NotificationItem> page(
  List<NotificationItem> items, {
  int total = 42,
  bool more = false,
}) => PaginatedResponse(
  items: items,
  total: total,
  page: 1,
  pageSize: 20,
  totalPages: more ? 2 : 1,
);
void main() {
  late Repo repo;
  late NotificationCubit cubit;
  setUp(() {
    repo = Repo();
    cubit = NotificationCubit(repo, Log());
    when(
      () => repo.list(
        page: any(named: 'page'),
        pageSize: any(named: 'pageSize'),
        filter: any(named: 'filter'),
      ),
    ).thenAnswer((_) async => page([item('a')], more: true));
  });
  tearDown(() => cubit.close());
  test('server total survives a partial loaded page', () async {
    await cubit.load();
    expect(cubit.unreadCount.value, 42);
    expect((cubit.state as NotificationsLoaded).items.length, 1);
  });
  test(
    'read is confirmed and deduplicated; failed writes retain unread',
    () async {
      await cubit.load();
      final gate = Completer<NotificationItem>();
      when(() => repo.markRead('a')).thenAnswer((_) => gate.future);
      final reading = cubit.markRead(item('a'));
      await cubit.markRead(item('a'));
      expect(
        (cubit.state as NotificationsLoaded).items.single.isUnread,
        isTrue,
      );
      verify(() => repo.markRead('a')).called(1);
      gate.completeError(
        const ApiFailure(kind: FailureKind.network, message: 'Offline'),
      );
      await reading;
      expect(
        (cubit.state as NotificationsLoaded).items.single.isUnread,
        isTrue,
      );
      expect((cubit.state as NotificationsLoaded).error, 'Offline');
    },
  );
  test(
    'previous account write completion cannot alter new feed or count',
    () async {
      await cubit.load();
      final gate = Completer<NotificationItem>();
      when(() => repo.markRead('a')).thenAnswer((_) => gate.future);
      final reading = cubit.markRead(item('a'));
      cubit.reset();
      when(
        () => repo.list(
          page: any(named: 'page'),
          pageSize: any(named: 'pageSize'),
          filter: any(named: 'filter'),
        ),
      ).thenAnswer((_) async => page([item('b')], total: 1));
      await cubit.load();
      gate.complete(item('a').copyWith(status: NotificationStatus.read));
      await reading;
      expect((cubit.state as NotificationsLoaded).items.single.id, 'b');
      expect(cubit.unreadCount.value, 1);
    },
  );
  test(
    'failed count becomes unknown and retries instead of displaying zero',
    () async {
      await cubit.load();
      when(
        () => repo.list(page: 1, pageSize: 1, filter: 'status:UNREAD'),
      ).thenThrow(StateError('offline'));
      await cubit.refreshUnread();
      expect(cubit.unreadCount.value, isNull);
      expect(cubit.hasUnread.value, isTrue);
      when(
        () => repo.list(page: 1, pageSize: 1, filter: 'status:UNREAD'),
      ).thenAnswer((_) async => page([], total: 0));
      await cubit.refreshUnread();
      expect(cubit.unreadCount.value, 0);
    },
  );
  test(
    'filter switch clears old data and a failed filter is not a false empty feed',
    () async {
      await cubit.load();
      final gate = Completer<PaginatedResponse<NotificationItem>>();
      when(
        () => repo.list(page: 1, pageSize: 20, filter: 'status:UNREAD'),
      ).thenAnswer((_) => gate.future);
      final loading = cubit.load(filter: 'status:UNREAD');
      expect(cubit.state, isA<NotificationsLoading>());
      gate.completeError(
        const ApiFailure(kind: FailureKind.network, message: 'Offline'),
      );
      await loading;
      expect(cubit.state, isA<NotificationsFailure>());
    },
  );
  test(
    'page response captured before read cannot resurrect unread item',
    () async {
      await cubit.load();
      final gate = Completer<PaginatedResponse<NotificationItem>>();
      when(
        () => repo.list(page: 2, pageSize: 20, filter: null),
      ).thenAnswer((_) => gate.future);
      final loading = cubit.loadMore();
      when(() => repo.markRead('a')).thenAnswer(
        (_) async => item('a').copyWith(status: NotificationStatus.read),
      );
      await cubit.markRead(item('a'));
      gate.complete(page([item('a'), item('b')]));
      await loading;
      expect(
        (cubit.state as NotificationsLoaded).items.single.isUnread,
        isFalse,
      );
    },
  );
  test(
    'read-all deduplicates and rechecks concurrent incoming unread total',
    () async {
      await cubit.load();
      final gate = Completer<MarkAllReadResult>();
      when(repo.markAllRead).thenAnswer((_) => gate.future);
      final write = cubit.markAllRead();
      await cubit.markAllRead();
      verify(repo.markAllRead).called(1);
      gate.complete(const MarkAllReadResult(updated: 42));
      await write;
      expect(cubit.unreadCount.value, 42);
      expect(cubit.hasUnread.value, isTrue);
    },
  );
  test('reading approval does not decide it; malformed metadata is safe', () {
    final pending = item('a').copyWith(
      metadata: {
        'live': true,
        'action': 'finance.authorization.request',
        'entityType': 'finance_authorization',
        'entityId': 'request',
      },
    );
    expect(
      pending.copyWith(status: NotificationStatus.read).isApprovalDecision,
      isTrue,
    );
    expect(
      pending
          .copyWith(metadata: {...pending.metadata!, 'entityId': 42})
          .isApprovalDecision,
      isFalse,
    );
  });
  test('push targets reject path injection and support non-entity routes', () {
    for (final id in [
      '',
      '..',
      'a/b',
      'a?x=1',
      'a#fragment',
      'a%2Fb',
      r'a\b',
      'a b',
      'a\n',
    ]) {
      expect(
        NotificationDeepLink(entityType: 'card', entityId: id).resolveRoute(),
        '/app/notifications',
        reason: id,
      );
    }
    expect(
      const NotificationDeepLink(
        entityType: 'finance_authorization',
        entityId: 'request_1',
      ).resolveRoute(),
      contains('request_1'),
    );
    expect(
      const NotificationDeepLink(
        entityType: 'profile',
        entityId: '',
      ).resolveRoute(),
      '/app/profile',
    );
  });
}

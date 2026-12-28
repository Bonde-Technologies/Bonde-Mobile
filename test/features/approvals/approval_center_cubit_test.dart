import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/paginated_response.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/features/approvals/approval_center_cubit.dart';
import 'package:bonde/features/approvals/data/approval_item.dart';
import 'package:bonde/features/approvals/data/approvals_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'approval_samples.dart';

class _MockRepo extends Mock implements ApprovalsRepository {}

class _MockLog extends Mock implements LoggingService {}

PaginatedResponse<ApprovalItem> _page(
  List<ApprovalItem> items, {
  int page = 1,
  bool hasNext = false,
}) => PaginatedResponse<ApprovalItem>(
  items: items,
  total: items.length,
  page: page,
  pageSize: 20,
  totalPages: hasNext ? page + 1 : page,
);

void main() {
  late _MockRepo repo;
  late _MockLog log;
  late ApprovalCenterCubit cubit;

  setUp(() {
    repo = _MockRepo();
    log = _MockLog();
    when(() => log.error(any(), any(), any())).thenReturn(null);
    when(
      () => repo.list(
        page: any(named: 'page'),
        pageSize: any(named: 'pageSize'),
        filter: any(named: 'filter'),
      ),
    ).thenAnswer((_) async => _page(<ApprovalItem>[]));
    cubit = ApprovalCenterCubit(repo, log);
    addTearDown(cubit.close);
  });

  test('load passes the backend filter through to the repository', () async {
    when(
      () => repo.list(page: 1, pageSize: 20, filter: 'status:PENDING'),
    ).thenAnswer((_) async => _page(<ApprovalItem>[sampleApproval()]));

    await cubit.load(filter: 'status:PENDING');

    verify(
      () => repo.list(page: 1, pageSize: 20, filter: 'status:PENDING'),
    ).called(1);
    final state = cubit.state as ApprovalCenterLoaded;
    expect(state.items, hasLength(1));
  });

  test('a null filter requests the full feed', () async {
    await cubit.load();

    verify(() => repo.list(page: 1, pageSize: 20, filter: null)).called(1);
  });

  test('loadMore keeps paging with the filter set by load', () async {
    when(
      () => repo.list(page: 1, pageSize: 20, filter: 'status:PENDING'),
    ).thenAnswer(
      (_) async =>
          _page(<ApprovalItem>[sampleApproval(id: 'a1')], hasNext: true),
    );
    when(
      () => repo.list(page: 2, pageSize: 20, filter: 'status:PENDING'),
    ).thenAnswer((_) async => _page(<ApprovalItem>[sampleApproval(id: 'a2')]));

    await cubit.load(filter: 'status:PENDING');
    await cubit.loadMore();

    verify(
      () => repo.list(page: 2, pageSize: 20, filter: 'status:PENDING'),
    ).called(1);
    final state = cubit.state as ApprovalCenterLoaded;
    expect(state.items.map((i) => i.id), <String>['a1', 'a2']);
    expect(state.hasMore, isFalse);
  });

  test('decide optimistically approves and confirms from the server', () async {
    final pending = sampleApproval(id: 'a1');
    when(
      () => repo.list(page: 1, pageSize: 20, filter: null),
    ).thenAnswer((_) async => _page(<ApprovalItem>[pending]));
    when(
      () => repo.decide(id: 'a1', approve: true, passcode: '1234'),
    ).thenAnswer(
      (_) async => sampleApproval(id: 'a1', status: ApprovalStatus.approved),
    );

    await cubit.load();
    await cubit.decide(pending, approve: true, passcode: '1234');

    verify(
      () => repo.decide(id: 'a1', approve: true, passcode: '1234'),
    ).called(1);
    final state = cubit.state as ApprovalCenterLoaded;
    expect(state.items.single.status, ApprovalStatus.approved);
  });

  test(
    'a failed decision reverts the optimistic tint and returns false',
    () async {
      final pending = sampleApproval(id: 'a1');
      when(
        () => repo.list(page: 1, pageSize: 20, filter: null),
      ).thenAnswer((_) async => _page(<ApprovalItem>[pending]));
      when(
        () => repo.decide(id: 'a1', approve: true, passcode: '1234'),
      ).thenThrow(
        const ApiFailure(kind: FailureKind.network, message: 'Offline'),
      );

      await cubit.load();
      final ok = await cubit.decide(pending, approve: true, passcode: '1234');

      expect(ok, isFalse);
      final state = cubit.state as ApprovalCenterLoaded;
      expect(state.items.single.status, ApprovalStatus.pending);
      expect(state.error, 'Offline');
    },
  );

  test('a first-page failure with no data emits a failure state', () async {
    when(() => repo.list(page: 1, pageSize: 20, filter: null)).thenThrow(
      const ApiFailure(kind: FailureKind.network, message: 'Offline'),
    );

    await cubit.load();

    expect(cubit.state, isA<ApprovalCenterFailure>());
    expect((cubit.state as ApprovalCenterFailure).failure.message, 'Offline');
  });

  test(
    'a failed tab load preserves only records that match the selected status',
    () async {
      when(() => repo.list(page: 1, pageSize: 20, filter: null)).thenAnswer(
        (_) async => _page(<ApprovalItem>[sampleApproval(id: 'a1')]),
      );
      await cubit.load();

      when(
        () => repo.list(page: 1, pageSize: 20, filter: 'status:APPROVED'),
      ).thenThrow(
        const ApiFailure(kind: FailureKind.network, message: 'Offline'),
      );
      await cubit.load(filter: 'status:APPROVED');

      final state = cubit.state as ApprovalCenterLoaded;
      expect(state.error, 'Offline');
      expect(state.items, isEmpty);
    },
  );
}

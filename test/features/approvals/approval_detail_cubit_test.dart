import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/features/approvals/approval_detail_cubit.dart';
import 'package:bonde/features/approvals/data/approval_item.dart';
import 'package:bonde/features/approvals/data/approvals_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'approval_samples.dart';

class _MockRepo extends Mock implements ApprovalsRepository {}

class _MockLog extends Mock implements LoggingService {}

void main() {
  late _MockRepo repo;
  late _MockLog log;
  late ApprovalDetailCubit cubit;

  setUp(() {
    repo = _MockRepo();
    log = _MockLog();
    when(() => log.error(any(), any(), any())).thenReturn(null);
    cubit = ApprovalDetailCubit(repo, log);
    addTearDown(cubit.close);
  });

  test('load fetches and exposes the approval', () async {
    when(
      () => repo.get('approval_1'),
    ).thenAnswer((_) async => sampleApproval(id: 'approval_1'));

    await cubit.load('approval_1');

    verify(() => repo.get('approval_1')).called(1);
    final state = cubit.state as ApprovalDetailLoaded;
    expect(state.item.id, 'approval_1');
  });

  test('a failed load emits a failure state', () async {
    when(() => repo.get('approval_1')).thenThrow(
      const ApiFailure(kind: FailureKind.network, message: 'Offline'),
    );

    await cubit.load('approval_1');

    expect(cubit.state, isA<ApprovalDetailFailure>());
    expect((cubit.state as ApprovalDetailFailure).failure.message, 'Offline');
  });

  test('decide approves the record and returns true', () async {
    when(
      () => repo.get('approval_1'),
    ).thenAnswer((_) async => sampleApproval(id: 'approval_1'));
    when(() => repo.decide(id: 'approval_1', approve: true)).thenAnswer(
      (_) async =>
          sampleApproval(id: 'approval_1', status: ApprovalStatus.approved),
    );

    await cubit.load('approval_1');
    final ok = await cubit.decide(approve: true);

    expect(ok, isTrue);
    final state = cubit.state as ApprovalDetailLoaded;
    expect(state.item.status, ApprovalStatus.approved);
  });

  test('a failed decide reverts and returns false', () async {
    final pending = sampleApproval(id: 'approval_1');
    when(() => repo.get('approval_1')).thenAnswer((_) async => pending);
    when(() => repo.decide(id: 'approval_1', approve: true)).thenThrow(
      const ApiFailure(kind: FailureKind.network, message: 'Offline'),
    );

    await cubit.load('approval_1');
    final ok = await cubit.decide(approve: true);

    expect(ok, isFalse);
    final state = cubit.state as ApprovalDetailLoaded;
    expect(state.item.status, ApprovalStatus.pending);
    expect(state.error, 'Offline');
  });

  test('saveNotes updates the note and returns true', () async {
    when(
      () => repo.get('approval_1'),
    ).thenAnswer((_) async => sampleApproval(id: 'approval_1'));
    when(
      () => repo.updateNotes(id: 'approval_1', notes: 'Brand kit v2'),
    ).thenAnswer(
      (_) async => sampleApproval(id: 'approval_1', notes: 'Brand kit v2'),
    );

    await cubit.load('approval_1');
    final ok = await cubit.saveNotes('Brand kit v2');

    expect(ok, isTrue);
    final state = cubit.state as ApprovalDetailLoaded;
    expect(state.item.notes, 'Brand kit v2');
  });

  test('a failed note update surfaces the error and returns false', () async {
    when(
      () => repo.get('approval_1'),
    ).thenAnswer((_) async => sampleApproval(id: 'approval_1'));
    when(() => repo.updateNotes(id: 'approval_1', notes: 'x')).thenThrow(
      const ApiFailure(kind: FailureKind.server, message: 'Server error'),
    );

    await cubit.load('approval_1');
    final ok = await cubit.saveNotes('x');

    expect(ok, isFalse);
    final state = cubit.state as ApprovalDetailLoaded;
    expect(state.item.notes, isNull);
    expect(state.error, 'Server error');
  });
}

import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/features/approvals/data/approval_item.dart';
import 'package:bonde/features/approvals/data/approvals_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'approval_samples.dart';

class _MockApi extends Mock implements ApiClient {}

Response<T> _json<T>(Object data) => Response<T>(
  requestOptions: RequestOptions(path: ''),
  data: data as T,
);

void main() {
  late _MockApi api;
  late ApprovalsRepository repo;

  setUp(() {
    api = _MockApi();
    repo = ApprovalsRepository(api);
  });

  test('list sends page/pageSize/filter and decodes the envelope', () async {
    when(
      () => api.get<Map<String, dynamic>>(
        '/approvals',
        queryParameters: any(named: 'queryParameters'),
      ),
    ).thenAnswer(
      (_) async => _json<Map<String, dynamic>>(<String, dynamic>{
        'items': [approvalJson()],
        'total': 1,
        'page': 1,
        'pageSize': 20,
        'totalPages': 1,
      }),
    );

    final page = await repo.list(
      page: 1,
      pageSize: 20,
      filter: 'status:PENDING',
    );

    verify(
      () => api.get<Map<String, dynamic>>(
        '/approvals',
        queryParameters: <String, dynamic>{
          'page': 1,
          'pageSize': 20,
          'filter': 'status:PENDING',
        },
      ),
    ).called(1);
    expect(page.items, hasLength(1));
    expect(page.items.single.title, 'Apple Music');
    expect(page.hasNextPage, isFalse);
    expect(page.totalPages, 1);
  });

  test('list omits the filter for the All tab', () async {
    when(
      () => api.get<Map<String, dynamic>>(
        '/approvals',
        queryParameters: any(named: 'queryParameters'),
      ),
    ).thenAnswer(
      (_) async => _json<Map<String, dynamic>>(<String, dynamic>{
        'items': <Object>[],
        'total': 0,
        'page': 1,
        'pageSize': 20,
        'totalPages': 0,
      }),
    );

    await repo.list();

    verify(
      () => api.get<Map<String, dynamic>>(
        '/approvals',
        queryParameters: <String, dynamic>{
          'page': 1,
          'pageSize': 20,
          'filter': null,
        },
      ),
    ).called(1);
  });

  test('get fetches a single approval', () async {
    when(
      () => api.get<Map<String, dynamic>>(
        '/approvals/approval_1',
        queryParameters: any(named: 'queryParameters'),
      ),
    ).thenAnswer(
      (_) async => _json<Map<String, dynamic>>(approvalJson(id: 'approval_1')),
    );

    final item = await repo.get('approval_1');

    verify(
      () => api.get<Map<String, dynamic>>(
        '/approvals/approval_1',
        queryParameters: null,
      ),
    ).called(1);
    expect(item.id, 'approval_1');
  });

  test('decide records APPROVED against the approval', () async {
    when(
      () => api.patch<Map<String, dynamic>>(
        '/approvals/approval_1',
        data: any(named: 'data'),
      ),
    ).thenAnswer(
      (_) async =>
          _json<Map<String, dynamic>>(approvalJson(status: 'APPROVED')),
    );

    final item = await repo.decide(id: 'approval_1', approve: true);

    verify(
      () => api.patch<Map<String, dynamic>>(
        '/approvals/approval_1',
        data: <String, dynamic>{'status': 'APPROVED'},
      ),
    ).called(1);
    expect(item.status, ApprovalStatus.approved);
  });

  test('decide records DECLINED against the approval', () async {
    when(
      () => api.patch<Map<String, dynamic>>(
        '/approvals/approval_1',
        data: any(named: 'data'),
      ),
    ).thenAnswer(
      (_) async =>
          _json<Map<String, dynamic>>(approvalJson(status: 'DECLINED')),
    );

    await repo.decide(id: 'approval_1', approve: false);

    verify(
      () => api.patch<Map<String, dynamic>>(
        '/approvals/approval_1',
        data: <String, dynamic>{'status': 'DECLINED'},
      ),
    ).called(1);
  });

  test('updateNotes sends the note text', () async {
    when(
      () => api.patch<Map<String, dynamic>>(
        '/approvals/approval_1',
        data: any(named: 'data'),
      ),
    ).thenAnswer(
      (_) async => _json<Map<String, dynamic>>(
        approvalJson()..['notes'] = 'Brand kit v2',
      ),
    );

    final item = await repo.updateNotes(
      id: 'approval_1',
      notes: 'Brand kit v2',
    );

    verify(
      () => api.patch<Map<String, dynamic>>(
        '/approvals/approval_1',
        data: <String, dynamic>{'notes': 'Brand kit v2'},
      ),
    ).called(1);
    expect(item.notes, 'Brand kit v2');
  });
}

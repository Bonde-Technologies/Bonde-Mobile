import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/features/approvals/data/approvals_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'approval_samples.dart';

class _MockApi extends Mock implements ApiClient {}

Response<T> _json<T>(Object data) => Response<T>(
  requestOptions: RequestOptions(path: ''),
  data: data as T,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _MockApi api;
  late ApprovalsRepository repo;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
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

  for (final approve in [true, false]) {
    test(
      'decision uses an exact authorization command with a server passcode proof: $approve',
      () async {
        when(
          () => api.get<Map<String, dynamic>>('/approvals/approval_1'),
        ).thenAnswer((_) async => _json<Map<String, dynamic>>(approvalJson()));
        when(
          () => api.get<Map<String, dynamic>>('/finance/overview'),
        ).thenAnswer(
          (_) async => _json<Map<String, dynamic>>({'userId': 'owner'}),
        );
        when(
          () => api.post<Map<String, dynamic>>(
            '/finance/proof',
            data: any(named: 'data'),
          ),
        ).thenAnswer(
          (_) async => _json<Map<String, dynamic>>({'proof': 'bound-proof'}),
        );
        when(
          () => api.postIdempotent<Map<String, dynamic>>(
            '/finance/operations',
            data: any(named: 'data'),
            key: any(named: 'key'),
          ),
        ).thenAnswer(
          (_) async => _json<Map<String, dynamic>>({'status': 'SUCCEEDED'}),
        );
        await repo.decide(id: 'approval_1', approve: approve, passcode: '1234');
        final payload =
            verify(
                  () => api.post<Map<String, dynamic>>(
                    '/finance/proof',
                    data: captureAny(named: 'data'),
                  ),
                ).captured.single
                as Map;
        expect(payload['passcode'], '1234');
        expect(
          (payload['command'] as Map)['kind'],
          approve ? 'APPROVE' : 'DECLINE',
        );
        expect((payload['command'] as Map)['authorizationId'], 'approval_1');
        verifyNever(
          () => api.patch<Map<String, dynamic>>(
            '/approvals/approval_1',
            data: any(named: 'data'),
          ),
        );
      },
    );
  }
}

import 'dart:async';

import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/features/finance/finance_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/kyc_entry_fakes.dart';

class ScopeStorage extends Mock implements FlutterSecureStorage {}

void main() {
  setUpAll(() => registerFallbackValue(CancelToken()));
  test(
    'late proof cannot submit or adopt a newly rebound owner scope',
    () async {
      final api = KycApiMock(), storage = ScopeStorage();
      final repo = FinanceRepository(api, storage: storage);
      var active = true;
      final cancel = CancelToken();
      final gate = Completer<Response<Map<String, dynamic>>>();
      when(
        () => api.get<Map<String, dynamic>>(
          '/finance/overview',
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(path: 'fixture'),
          data: {'userId': 'owner'},
        ),
      );
      when(
        () => storage.read(key: any(named: 'key')),
      ).thenAnswer((_) async => null);
      when(
        () => api.post<Map<String, dynamic>>(
          '/finance/proof',
          data: any(named: 'data'),
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenAnswer((_) => gate.future);
      repo.bindHandoff(
        FinanceRequestScope(
          cancel: cancel,
          isActive: () => active,
          owner: 'owner',
        ),
      );
      final request = repo.execute({'kind': 'ISSUE'}, '1234');
      final expectation = expectLater(request, throwsA(isA<ApiFailure>()));
      await Future<void>.delayed(Duration.zero);
      active = false;
      cancel.cancel();
      repo.bindHandoff(
        FinanceRequestScope(
          cancel: CancelToken(),
          isActive: () => true,
          owner: 'different',
        ),
      );
      gate.complete(
        Response(
          requestOptions: RequestOptions(path: 'fixture'),
          data: {'proof': 'synthetic-proof'},
        ),
      );
      await expectation;
      verifyNever(
        () => storage.write(
          key: any(named: 'key'),
          value: any(named: 'value'),
        ),
      );
      verifyNever(
        () => api.postIdempotent<Map<String, dynamic>>(
          any(),
          data: any(named: 'data'),
          key: any(named: 'key'),
        ),
      );
    },
  );
  test(
    'accepted operation after retirement keeps the persisted recovery key',
    () async {
      final api = KycApiMock(), storage = ScopeStorage();
      final repo = FinanceRepository(api, storage: storage);
      var active = true;
      String? saved;
      final gate = Completer<Response<Map<String, dynamic>>>();
      when(
        () => api.get<Map<String, dynamic>>(
          '/finance/overview',
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(path: 'fixture'),
          data: {'userId': 'owner'},
        ),
      );
      when(
        () => storage.read(key: any(named: 'key')),
      ).thenAnswer((_) async => null);
      when(
        () => storage.write(
          key: any(named: 'key'),
          value: any(named: 'value'),
        ),
      ).thenAnswer((i) async {
        saved = i.namedArguments[#value] as String;
      });
      when(
        () => api.post<Map<String, dynamic>>(
          '/finance/proof',
          data: any(named: 'data'),
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(path: 'fixture'),
          data: {'proof': 'synthetic-proof'},
        ),
      );
      when(
        () => api.postIdempotent<Map<String, dynamic>>(
          '/finance/operations',
          data: any(named: 'data'),
          key: any(named: 'key'),
        ),
      ).thenAnswer((_) => gate.future);
      repo.bindHandoff(
        FinanceRequestScope(
          cancel: CancelToken(),
          isActive: () => active,
          owner: 'owner',
        ),
      );
      final request = repo.execute({'kind': 'ISSUE'}, '1234');
      final expectation = expectLater(request, throwsA(isA<ApiFailure>()));
      await Future<void>.delayed(Duration.zero);
      expect(saved, isNotNull);
      active = false;
      gate.complete(
        Response(
          requestOptions: RequestOptions(path: 'fixture'),
          data: {'status': 'SUCCEEDED', 'id': 'synthetic-operation'},
        ),
      );
      await expectation;
      expect(saved, contains('key'));
      verifyNever(() => storage.delete(key: any(named: 'key')));
    },
  );
  test(
    'late rejection lookup cannot delete a retired owners recovery key',
    () async {
      final api = KycApiMock(), storage = ScopeStorage();
      final repo = FinanceRepository(api, storage: storage);
      var active = true;
      String? saved;
      final gate = Completer<Response<Map<String, dynamic>>>();
      when(
        () => api.get<Map<String, dynamic>>(
          '/finance/overview',
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(path: 'fixture'),
          data: {'userId': 'owner'},
        ),
      );
      when(
        () => storage.read(key: any(named: 'key')),
      ).thenAnswer((_) async => null);
      when(
        () => storage.write(
          key: any(named: 'key'),
          value: any(named: 'value'),
        ),
      ).thenAnswer((i) async {
        saved = i.namedArguments[#value] as String;
      });
      when(
        () => api.post<Map<String, dynamic>>(
          '/finance/proof',
          data: any(named: 'data'),
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(path: 'fixture'),
          data: {'proof': 'synthetic-proof'},
        ),
      );
      when(
        () => api.postIdempotent<Map<String, dynamic>>(
          '/finance/operations',
          data: any(named: 'data'),
          key: any(named: 'key'),
        ),
      ).thenAnswer((_) => gate.future);
      repo.bindHandoff(
        FinanceRequestScope(
          cancel: CancelToken(),
          isActive: () => active,
          owner: 'owner',
        ),
      );
      final request = repo.execute({'kind': 'ISSUE'}, '1234');
      final expectation = expectLater(request, throwsA(isA<ApiFailure>()));
      await Future<void>.delayed(Duration.zero);
      expect(saved, isNotNull);
      final lookup = Completer<Response<Map<String, dynamic>>>();
      when(
        () => api.get<Map<String, dynamic>>(any()),
      ).thenAnswer((_) => lookup.future);
      gate.completeError(
        const ApiFailure(
          kind: FailureKind.business,
          message: 'Rejected',
          statusCode: 400,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      active = false;
      lookup.completeError(
        const ApiFailure(
          kind: FailureKind.business,
          message: 'Missing',
          statusCode: 404,
        ),
      );
      await expectation;
      expect(saved, contains('key'));
      verifyNever(() => storage.delete(key: any(named: 'key')));
    },
  );
}

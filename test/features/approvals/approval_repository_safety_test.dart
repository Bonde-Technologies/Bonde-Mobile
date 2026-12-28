import 'dart:async';

import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/features/approvals/data/approvals_repository.dart';
import 'package:bonde/features/finance/finance_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'approval_samples.dart';

class Api extends Mock implements ApiClient {}

Response<Map<String, dynamic>> response(Map<String, dynamic> data) => Response(
  requestOptions: RequestOptions(path: 'fixture'),
  data: data,
  statusCode: 200,
);
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Api api;
  late ApprovalsRepository repo;
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    api = Api();
    repo = ApprovalsRepository(api);
    registerFallbackValue(CancelToken());
    when(
      () => api.get<Map<String, dynamic>>('/approvals/approval_1'),
    ).thenAnswer((_) async => response(approvalJson()));
    when(
      () => api.get<Map<String, dynamic>>(
        '/finance/overview',
        cancelToken: any(named: 'cancelToken'),
      ),
    ).thenAnswer((_) async => response({'userId': 'owner'}));
    when(
      () => api.post<Map<String, dynamic>>(
        '/finance/proof',
        data: any(named: 'data'),
        cancelToken: any(named: 'cancelToken'),
      ),
    ).thenAnswer((_) async => response({'proof': 'fixture-proof'}));
  });
  for (final status in ['PENDING', 'FAILED', 'REVERSED', 'SUPERSEDED']) {
    test(
      'operation $status is never reported as a confirmed decision',
      () async {
        when(
          () => api.postIdempotent<Map<String, dynamic>>(
            '/finance/operations',
            data: any(named: 'data'),
            key: any(named: 'key'),
          ),
        ).thenAnswer(
          (_) async => response({'id': 'operation-fixture', 'status': status}),
        );
        await expectLater(
          repo.decide(id: 'approval_1', approve: true, passcode: '1234'),
          throwsA(isA<ApiFailure>()),
        );
        verify(
          () => api.get<Map<String, dynamic>>('/approvals/approval_1'),
        ).called(1);
      },
    );
  }
  test(
    'scope retirement during approval read prevents proof and execution',
    () async {
      final gate = Completer<Response<Map<String, dynamic>>>();
      when(
        () => api.get<Map<String, dynamic>>('/approvals/approval_1'),
      ).thenAnswer((_) => gate.future);
      var active = true;
      final scope = FinanceRequestScope(
        cancel: CancelToken(),
        isActive: () => active,
        owner: 'owner',
      );
      final pending = withFinanceHandoff(
        scope,
        () => repo.decide(id: 'approval_1', approve: true, passcode: '1234'),
      );
      active = false;
      gate.complete(response(approvalJson()));
      await expectLater(pending, throwsA(isA<ApiFailure>()));
      verifyNever(
        () => api.post<Map<String, dynamic>>(
          '/finance/proof',
          data: any(named: 'data'),
          cancelToken: any(named: 'cancelToken'),
        ),
      );
    },
  );
  test(
    'retirement while server proof is delayed prevents the operation',
    () async {
      final gate = Completer<Response<Map<String, dynamic>>>(),
          entered = Completer<void>();
      when(
        () => api.post<Map<String, dynamic>>(
          '/finance/proof',
          data: any(named: 'data'),
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenAnswer((_) {
        entered.complete();
        return gate.future;
      });
      var active = true;
      final scope = FinanceRequestScope(
        cancel: CancelToken(),
        isActive: () => active,
        owner: 'owner',
      );
      final pending = withFinanceHandoff(
        scope,
        () => repo.decide(id: 'approval_1', approve: true, passcode: '1234'),
      );
      await entered.future;
      active = false;
      scope.cancel.cancel('Owner retired');
      gate.complete(response({'proof': 'fixture-proof'}));
      await expectLater(pending, throwsA(isA<ApiFailure>()));
      verifyNever(
        () => api.postIdempotent<Map<String, dynamic>>(
          '/finance/operations',
          data: any(named: 'data'),
          key: any(named: 'key'),
        ),
      );
    },
  );
  test(
    'a fresh read of an already-decided request does not submit again',
    () async {
      when(
        () => api.get<Map<String, dynamic>>('/approvals/approval_1'),
      ).thenAnswer((_) async => response(approvalJson(status: 'APPROVED')));
      await expectLater(
        repo.decide(id: 'approval_1', approve: true, passcode: '1234'),
        throwsA(isA<ApprovalAlreadyDecided>()),
      );
      verifyNever(
        () => api.post<Map<String, dynamic>>(
          '/finance/proof',
          data: any(named: 'data'),
          cancelToken: any(named: 'cancelToken'),
        ),
      );
    },
  );
}

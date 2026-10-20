import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/features/transactions/data/transactions_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'transaction_samples.dart';

class _Api extends Mock implements ApiClient {}

void main() {
  test(
    'uses authenticated list pagination and selected transaction ID',
    () async {
      final api = _Api();
      final repo = TransactionsRepository(api);
      when(
        () => api.get<Map<String, dynamic>>(
          '/transactions',
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(path: ''),
          data: {
            'items': [transactionJson()],
            'total': 21,
            'page': 2,
            'pageSize': 20,
            'totalPages': 2,
          },
        ),
      );
      final result = await repo.list(page: 2);
      expect(result.items.single.id, 'transaction-1');
      expect(result.hasNextPage, false);
      verify(
        () => api.get<Map<String, dynamic>>(
          '/transactions',
          queryParameters: {'page': 2, 'pageSize': 20},
        ),
      ).called(1);
      when(
        () => api.get<Map<String, dynamic>>('/transactions/owned-id'),
      ).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(path: ''),
          data: transactionJson(id: 'owned-id'),
        ),
      );
      expect((await repo.get('owned-id')).id, 'owned-id');
    },
  );
}

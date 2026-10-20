import 'package:bonde/core/errors/api_failure.dart';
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
  test(
    'card-linked details use owned card and lock APIs without reading credentials',
    () async {
      final api = _Api();
      final repo = TransactionsRepository(api);
      Response<Map<String, dynamic>> response(Map<String, dynamic> data) =>
          Response(
            requestOptions: RequestOptions(path: ''),
            data: data,
          );
      when(
        () => api.get<Map<String, dynamic>>('/transactions/owned-id'),
      ).thenAnswer(
        (_) async => response({
          ...transactionJson(
            id: 'owned-id',
            metadata: {
              'bondeCheckout': {'method': 'EXISTING'},
            },
          ),
          'cardId': 'owned-card',
        }),
      );
      when(() => api.get<Map<String, dynamic>>('/cards/owned-card')).thenAnswer(
        (_) async => response({
          'id': 'owned-card',
          'cardNumberLast4': '9057',
          'cardType': 'VISA',
          'status': 'ACTIVE',
          'nickname': 'Purchase Card',
          'totalSpent': '349.00',
          'balance': '0.00',
          'createdAt': '2026-10-16T12:00:00Z',
          'updatedAt': '2026-10-16T12:00:00Z',
        }),
      );
      when(() => api.get<List<dynamic>>('/cards/owned-card/locks')).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(path: ''),
          data: [],
        ),
      );
      final record = await repo.get('owned-id');
      expect(record.card!.name, 'Purchase Card');
      expect(record.card!.last4, '9057');
      expect(record.card!.origin, 'Existing card');
      expect(record.card!.status, 'Active');
      verifyNever(
        () => api.get<Map<String, dynamic>>('/cards/owned-card/credentials'),
      );
    },
  );
  test('missing card cannot hide an owned transaction', () async {
    final api = _Api();
    final repo = TransactionsRepository(api);
    when(
      () => api.get<Map<String, dynamic>>('/transactions/owned-id'),
    ).thenAnswer(
      (_) async => Response(
        requestOptions: RequestOptions(path: ''),
        data: {
          ...transactionJson(id: 'owned-id'),
          'cardId': 'deleted-card',
        },
      ),
    );
    when(() => api.get<Map<String, dynamic>>('/cards/deleted-card')).thenThrow(
      const ApiFailure(
        kind: FailureKind.business,
        message: 'Card not found',
        statusCode: 404,
      ),
    );
    final record = await repo.get('owned-id');
    expect(record.id, 'owned-id');
    expect(record.card, isNull);
  });
}

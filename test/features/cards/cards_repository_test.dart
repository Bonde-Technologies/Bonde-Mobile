import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/features/cards/data/card_models.dart';
import 'package:bonde/features/cards/data/cards_repository.dart';
import 'package:bonde/features/cards/data/create_card_models.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'cards_samples.dart';

class _MockApi extends Mock implements ApiClient {}

Response<T> _json<T>(Object data) => Response<T>(
  requestOptions: RequestOptions(path: ''),
  data: data as T,
);

void main() {
  late _MockApi api;
  late CardsRepository repo;

  setUp(() {
    api = _MockApi();
    repo = CardsRepository(api);
  });

  test('list sends page/pageSize/q/filter and decodes the envelope', () async {
    when(
      () => api.get<Map<String, dynamic>>(
        '/cards',
        queryParameters: any(named: 'queryParameters'),
      ),
    ).thenAnswer(
      (_) async => _json<Map<String, dynamic>>(<String, dynamic>{
        'items': [cardJson()],
        'total': 1,
        'page': 1,
        'pageSize': 20,
        'totalPages': 1,
      }),
    );

    final page = await repo.list(
      page: 1,
      pageSize: 20,
      q: 'weekend',
      filter: 'status:ACTIVE',
    );

    verify(
      () => api.get<Map<String, dynamic>>(
        '/cards',
        queryParameters: <String, dynamic>{
          'page': 1,
          'pageSize': 20,
          'q': 'weekend',
          'filter': 'status:ACTIVE',
        },
      ),
    ).called(1);
    expect(page.items, hasLength(1));
    expect(page.items.single.id, 'card_1');
    expect(page.hasNextPage, isFalse);
  });

  test('updateRules patches the existing card-scoped rules endpoint', () async {
    final changes = {
      'nickname': 'Updated',
      'maxSpendLimit': '100.00',
      'lock': {
        'id': 'lock_1',
        'config': {'usageLimit': 5},
      },
    };
    when(
      () =>
          api.patch<Map<String, dynamic>>('/cards/card_1/rules', data: changes),
    ).thenAnswer((_) async => _json<Map<String, dynamic>>(cardJson()));
    final card = await repo.updateRules('card_1', changes);
    expect(card.id, 'card_1');
    verify(
      () =>
          api.patch<Map<String, dynamic>>('/cards/card_1/rules', data: changes),
    ).called(1);
  });

  test('list trims q and omits it when blank', () async {
    when(
      () => api.get<Map<String, dynamic>>(
        '/cards',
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

    await repo.list(q: '   ');

    verify(
      () => api.get<Map<String, dynamic>>(
        '/cards',
        queryParameters: <String, dynamic>{
          'page': 1,
          'pageSize': 20,
          'filter': null,
        },
      ),
    ).called(1);
  });

  test('credentials fetches the owner-only endpoint', () async {
    when(
      () => api.get<Map<String, dynamic>>(
        '/cards/card_1/credentials',
        queryParameters: any(named: 'queryParameters'),
      ),
    ).thenAnswer(
      (_) async => _json<Map<String, dynamic>>({
        'cardNumber': '4242424242424242',
        'cvv': '123',
      }),
    );
    final credentials = await repo.credentials('card_1');
    expect(credentials.cardNumber, '4242424242424242');
    expect(credentials.formattedNumber, '4242 4242 4242 4242');
    expect(credentials.cvv, '123');
    verify(
      () => api.get<Map<String, dynamic>>(
        '/cards/card_1/credentials',
        queryParameters: null,
      ),
    ).called(1);
  });

  test('get fetches a single card', () async {
    when(
      () => api.get<Map<String, dynamic>>(
        '/cards/card_1',
        queryParameters: any(named: 'queryParameters'),
      ),
    ).thenAnswer(
      (_) async => _json<Map<String, dynamic>>(cardJson(id: 'card_1')),
    );

    final card = await repo.get('card_1');

    verify(
      () =>
          api.get<Map<String, dynamic>>('/cards/card_1', queryParameters: null),
    ).called(1);
    expect(card.id, 'card_1');
  });

  test('pause, resume and cancel hit their endpoints', () async {
    when(
      () => api.patch<Map<String, dynamic>>(
        '/cards/card_1/pause',
        data: any(named: 'data'),
      ),
    ).thenAnswer(
      (_) async => _json<Map<String, dynamic>>(cardJson(status: 'PAUSED')),
    );
    when(
      () => api.patch<Map<String, dynamic>>(
        '/cards/card_1/resume',
        data: any(named: 'data'),
      ),
    ).thenAnswer((_) async => _json<Map<String, dynamic>>(cardJson()));
    when(
      () => api.post<Map<String, dynamic>>(
        '/cards/card_1/cancel',
        data: any(named: 'data'),
      ),
    ).thenAnswer(
      (_) async => _json<Map<String, dynamic>>(cardJson(status: 'CANCELLED')),
    );

    expect((await repo.pause('card_1')).status.name, 'paused');
    expect((await repo.resume('card_1')).status.name, 'active');
    expect((await repo.cancel('card_1')).status.name, 'cancelled');

    verify(
      () => api.patch<Map<String, dynamic>>('/cards/card_1/pause', data: null),
    ).called(1);
    verify(
      () => api.patch<Map<String, dynamic>>('/cards/card_1/resume', data: null),
    ).called(1);
    verify(
      () => api.post<Map<String, dynamic>>('/cards/card_1/cancel', data: null),
    ).called(1);
  });

  test('delete calls the owned-card endpoint', () async {
    when(() => api.delete<Map<String, dynamic>>('/cards/card_1')).thenAnswer(
      (_) async =>
          _json<Map<String, dynamic>>({'deleted': true, 'id': 'card_1'}),
    );
    await repo.delete('card_1');
    verify(() => api.delete<Map<String, dynamic>>('/cards/card_1')).called(1);
  });

  test(
    'locks, merchants, categories and history decode plain arrays',
    () async {
      when(
        () => api.get<List<dynamic>>(
          '/cards/card_1/locks',
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer((_) async => _json<List<dynamic>>([lockJson()]));
      when(
        () => api.get<List<dynamic>>(
          '/cards/card_1/merchants',
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer((_) async => _json<List<dynamic>>([merchantJson()]));
      when(
        () => api.get<List<dynamic>>(
          '/cards/card_1/categories',
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer((_) async => _json<List<dynamic>>([categoryJson()]));
      when(
        () => api.get<List<dynamic>>(
          '/cards/card_1/history',
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer((_) async => _json<List<dynamic>>([historyJson()]));

      expect(await repo.locks('card_1'), hasLength(1));
      expect(await repo.merchants('card_1'), hasLength(1));
      expect(await repo.categories('card_1'), hasLength(1));
      expect(await repo.history('card_1'), hasLength(1));

      verify(
        () => api.get<List<dynamic>>(
          '/cards/card_1/locks',
          queryParameters: null,
        ),
      ).called(1);
      verify(
        () => api.get<List<dynamic>>(
          '/cards/card_1/categories',
          queryParameters: null,
        ),
      ).called(1);
    },
  );

  test('transactions decode the pagination envelope', () async {
    when(
      () => api.get<Map<String, dynamic>>(
        '/cards/card_1/transactions',
        queryParameters: any(named: 'queryParameters'),
      ),
    ).thenAnswer(
      (_) async => _json<Map<String, dynamic>>(<String, dynamic>{
        'items': [transactionJson()],
        'total': 1,
        'page': 1,
        'pageSize': 20,
        'totalPages': 1,
      }),
    );

    final page = await repo.transactions('card_1', page: 1, pageSize: 20);

    verify(
      () => api.get<Map<String, dynamic>>(
        '/cards/card_1/transactions',
        queryParameters: <String, dynamic>{'page': 1, 'pageSize': 20},
      ),
    ).called(1);
    expect(page.items.single.title, 'Spotify');
  });

  test(
    'createCard POSTs the request body and decodes the returned card',
    () async {
      when(
        () =>
            api.post<Map<String, dynamic>>('/cards', data: any(named: 'data')),
      ).thenAnswer(
        (_) async => _json<Map<String, dynamic>>(
          cardJson(nickname: 'Grocery run', maxSpendLimit: '15000.00'),
        ),
      );

      final card = await repo.createCard(
        const CreateCardRequest(
          nickname: 'Grocery run',
          maxSpendLimit: '15000.00',
        ),
      );

      verify(
        () => api.post<Map<String, dynamic>>(
          '/cards',
          data: <String, dynamic>{
            'nickname': 'Grocery run',
            'ruleType': null,
            'maxSpendLimit': '15000.00',
            'monthlyLimit': null,
            'allowTopUp': null,
            'notifyHalfSpent': null,
            'notifyLowBalance': null,
            'notifyBudgetReached': null,
          },
        ),
      ).called(1);
      expect(card.nickname, 'Grocery run');
      expect(card.maxSpendLimit, '15000.00');
    },
  );

  test('addLock POSTs the rendered config and decodes the lock', () async {
    when(
      () => api.post<Map<String, dynamic>>(
        '/cards/card_1/locks',
        data: any(named: 'data'),
      ),
    ).thenAnswer(
      (_) async => _json<Map<String, dynamic>>(
        lockJson(
          lockType: 'BUDGET',
          config: <String, dynamic>{'monthlyLimit': '7000.00'},
        ),
      ),
    );

    final lock = await repo.addLock('card_1', AddLockRequest.budget('7000.00'));

    verify(
      () => api.post<Map<String, dynamic>>(
        '/cards/card_1/locks',
        data: <String, dynamic>{
          'lockType': 'BUDGET',
          'config': <String, dynamic>{'monthlyLimit': '7000.00'},
          'isActive': true,
        },
      ),
    ).called(1);
    expect(lock.lockType, CardLockType.budget);
  });

  test('addMerchant and addCategory POST their allowlist entries', () async {
    when(
      () => api.post<Map<String, dynamic>>(
        '/cards/card_1/merchants',
        data: any(named: 'data'),
      ),
    ).thenAnswer(
      (_) async =>
          _json<Map<String, dynamic>>(merchantJson(merchantName: 'Jumia')),
    );
    when(
      () => api.post<Map<String, dynamic>>(
        '/cards/card_1/categories',
        data: any(named: 'data'),
      ),
    ).thenAnswer(
      (_) async =>
          _json<Map<String, dynamic>>(categoryJson(category: 'GROCERIES')),
    );

    final merchant = await repo.addMerchant(
      'card_1',
      const AddMerchantRequest(merchantName: 'Jumia'),
    );
    final category = await repo.addCategory(
      'card_1',
      const AddCategoryRequest(category: CardRestrictedCategory.groceries),
    );

    verify(
      () => api.post<Map<String, dynamic>>(
        '/cards/card_1/merchants',
        data: <String, dynamic>{'merchantName': 'Jumia', 'merchantCode': null},
      ),
    ).called(1);
    verify(
      () => api.post<Map<String, dynamic>>(
        '/cards/card_1/categories',
        data: <String, dynamic>{'category': 'GROCERIES', 'isAllowed': true},
      ),
    ).called(1);
    expect(merchant.merchantName, 'Jumia');
    expect(category.category, CardRestrictedCategory.groceries);
  });
}

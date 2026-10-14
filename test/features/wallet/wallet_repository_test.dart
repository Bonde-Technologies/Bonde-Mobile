import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/features/wallet/data/wallet_insights.dart';
import 'package:bonde/features/wallet/data/wallet_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockApi extends Mock implements ApiClient {}

Response<T> json<T>(T data) => Response<T>(
  requestOptions: RequestOptions(path: ''),
  data: data,
);
void main() {
  late MockApi api;
  late WalletRepository repo;
  const account = WithdrawalAccount(
    bank: WalletBank(name: 'Access', code: '044'),
    number: '0690000034',
    name: 'Verified Owner',
  );
  setUp(() {
    api = MockApi();
    repo = WalletRepository(api);
  });
  test(
    'resolves with real bank code and preserves verified account details',
    () async {
      when(
        () => api.post<Map<String, dynamic>>(
          '/wallet/resolve-account',
          data: any(named: 'data'),
        ),
      ).thenAnswer(
        (_) async => json({
          'accountNumber': account.number,
          'accountName': account.name,
        }),
      );
      final result = await repo.resolve(account.bank, account.number);
      expect(result.name, 'Verified Owner');
      verify(
        () => api.post<Map<String, dynamic>>(
          '/wallet/resolve-account',
          data: {'bankCode': '044', 'accountNumber': '0690000034'},
        ),
      ).called(1);
    },
  );
  test(
    'withdraw sends decimal money and selected recipient without passcode',
    () async {
      when(
        () => api.post<Map<String, dynamic>>(
          '/wallet/withdrawals',
          data: any(named: 'data'),
        ),
      ).thenAnswer(
        (_) async => json({
          'id': 'tx',
          'status': 'PENDING',
          'amount': '50.25',
          'currency': 'NGN',
        }),
      );
      final result = await repo.withdraw(
        account: account,
        amount: '50.25',
        currency: 'NGN',
        narration: 'Rent',
      );
      expect(result['status'], 'PENDING');
      verify(
        () => api.post<Map<String, dynamic>>(
          '/wallet/withdrawals',
          data: {
            'bankCode': '044',
            'accountNumber': '0690000034',
            'amount': '50.25',
            'currency': 'NGN',
            'narration': 'Rent',
          },
        ),
      ).called(1);
    },
  );
  test(
    'saving and listing recipients use authenticated backend endpoints',
    () async {
      final saved = {
        'id': 'saved-1',
        'bankCode': '044',
        'bankName': 'Access',
        'accountNumber': account.number,
        'accountName': account.name,
      };
      when(
        () => api.post<Map<String, dynamic>>(
          '/wallet/bank-accounts',
          data: any(named: 'data'),
        ),
      ).thenAnswer((_) async => json(saved));
      when(
        () => api.get<List<dynamic>>('/wallet/bank-accounts'),
      ).thenAnswer((_) async => json([saved]));
      expect((await repo.saveAccount(account)).id, 'saved-1');
      expect((await repo.savedAccounts()).single.id, 'saved-1');
      verify(
        () => api.post<Map<String, dynamic>>(
          '/wallet/bank-accounts',
          data: {'bankCode': '044', 'accountNumber': account.number},
        ),
      ).called(1);
    },
  );
  test('withdrawal to a saved account uses its backend ID', () async {
    when(
      () => api.post<Map<String, dynamic>>(
        '/wallet/withdrawals',
        data: any(named: 'data'),
      ),
    ).thenAnswer((_) async => json({'status': 'PENDING'}));
    await repo.withdraw(
      account: const WithdrawalAccount(
        id: 'saved-1',
        bank: WalletBank(name: 'Access', code: '044'),
        number: '0690000034',
        name: 'Owner',
      ),
      amount: '50.00',
      currency: 'NGN',
    );
    verify(
      () => api.post<Map<String, dynamic>>(
        '/wallet/withdrawals',
        data: {
          'bankAccountId': 'saved-1',
          'amount': '50.00',
          'currency': 'NGN',
        },
      ),
    ).called(1);
  });
  test(
    'budget reads and updates use authenticated wallet API and decimal strings',
    () async {
      final data = {
        'currency': 'NGN',
        'monthlyBudget': '5000.25',
        'spent': '1000.00',
        'resetAt': '2026-11-01T00:00:00Z',
        'daysRemaining': 18,
        'allocations': <dynamic>[],
      };
      when(
        () => api.get<Map<String, dynamic>>('/wallet/budget'),
      ).thenAnswer((_) async => json(data));
      when(
        () => api.patch<Map<String, dynamic>>(
          '/wallet/budget',
          data: any(named: 'data'),
        ),
      ).thenAnswer((_) async => json(data));
      expect((await repo.budget()).spent, '1000.00');
      expect((await repo.updateBudget('5000.25')).limit, '5000.25');
      verify(
        () => api.patch<Map<String, dynamic>>(
          '/wallet/budget',
          data: {'monthlyBudget': '5000.25'},
        ),
      ).called(1);
    },
  );
  test(
    'category assignment writes only a category to the owned transaction endpoint',
    () async {
      when(
        () => api.patch<Map<String, dynamic>>(
          '/wallet/transactions/tx-1/category',
          data: any(named: 'data'),
        ),
      ).thenAnswer((_) async => json({'id': 'tx-1', 'category': 'TRAVEL'}));
      await repo.categorize('tx-1', SpendingCategory.travel);
      verify(
        () => api.patch<Map<String, dynamic>>(
          '/wallet/transactions/tx-1/category',
          data: {'category': 'TRAVEL'},
        ),
      ).called(1);
    },
  );
  test(
    'card rollup excludes other currencies and sums minor units exactly',
    () async {
      when(
        () => api.get<Map<String, dynamic>>(
          '/cards',
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer(
        (_) async => json({
          'items': [
            {'currency': 'NGN', 'totalSpent': '0.10', 'monthlyLimit': '10.00'},
            {'currency': 'NGN', 'totalSpent': '0.20', 'monthlyLimit': '20.00'},
            {
              'currency': 'USD',
              'totalSpent': '999.00',
              'monthlyLimit': '1000.00',
            },
          ],
        }),
      );
      final spend = await repo.cardSpend('NGN');
      expect(spend.spent, '0.30');
      expect(spend.limit, '30.00');
    },
  );
  test('transactions follow pagination beyond first 100 records', () async {
    final row = {
      'id': 'tx',
      'type': 'DEPOSIT',
      'status': 'SUCCESS',
      'approvalStatus': 'APPROVED',
      'amount': '1.00',
      'currency': 'NGN',
      'createdAt': '2026-10-14T00:00:00Z',
    };
    when(
      () => api.get<Map<String, dynamic>>(
        '/transactions',
        queryParameters: any(named: 'queryParameters'),
      ),
    ).thenAnswer(
      (call) async => json({
        'items': (call.namedArguments[#queryParameters] as Map)['page'] == 1
            ? List.generate(100, (i) => {...row, 'id': 'tx-$i'})
            : [
                {...row, 'id': 'tx-100'},
              ],
        'total': 101,
      }),
    );
    expect(await repo.transactions(), hasLength(101));
    verify(
      () => api.get<Map<String, dynamic>>(
        '/transactions',
        queryParameters: {'page': 2, 'pageSize': 100},
      ),
    ).called(1);
  });
}

import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/features/wallet/data/deposit_quote.dart';
import 'package:bonde/features/wallet/data/wallet_insights.dart';
import 'package:bonde/features/wallet/data/wallet_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockApi extends Mock implements ApiClient {}

Response<T> json<T>(T data) => Response<T>(
  requestOptions: RequestOptions(path: ''),
  data: data,
);
void main() {
  test(
    'deposit quote rejects an inconsistent total before showing transfer instructions',
    () {
      expect(
        () => DepositQuote.fromJson({
          'currency': 'NGN',
          'feeBearer': 'customer',
          'walletCredit': '100.00',
          'bondeFee': '2.00',
          'flutterwaveFee': '2.08',
          'vat': '0.16',
          'totalToSend': '100.00',
        }),
        throwsFormatException,
      );
    },
  );

  TestWidgetsFlutterBinding.ensureInitialized();
  late MockApi api;
  late WalletRepository repo;
  const account = WithdrawalAccount(
    bank: WalletBank(name: 'Access', code: '044'),
    number: '0690000034',
    name: 'Verified Owner',
  );
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    api = MockApi();
    when(() => api.get<Map<String, dynamic>>('/finance/overview')).thenAnswer(
      (_) async => json({
        'userId': 'owner',
        'capabilities': {'withdrawalFee': '1.00'},
      }),
    );
    when(
      () => api.post<Map<String, dynamic>>(
        '/finance/quote',
        data: any(named: 'data'),
      ),
    ).thenAnswer((_) async => json({'total': '51.25'}));
    when(
      () => api.post<Map<String, dynamic>>(
        '/finance/proof',
        data: any(named: 'data'),
      ),
    ).thenAnswer((_) async => json({'proof': 'proof'}));
    when(
      () => api.postIdempotent<Map<String, dynamic>>(
        '/finance/operations',
        data: any(named: 'data'),
        key: any(named: 'key'),
      ),
    ).thenAnswer((_) async => json({'id': 'op', 'status': 'QUEUED'}));
    repo = WalletRepository(api);
  });
  test(
    'gets the server deposit quote for the requested wallet credit',
    () async {
      when(
        () => api.get<Map<String, dynamic>>(
          '/wallet/deposit-quote',
          queryParameters: {'amount': '10000.00'},
        ),
      ).thenAnswer(
        (_) async => json({
          'currency': 'NGN',
          'feeBearer': 'customer',
          'walletCredit': '10000.00',
          'bondeFee': '200.00',
          'flutterwaveFee': '208.48',
          'vat': '15.64',
          'totalToSend': '10424.12',
        }),
      );
      final quote = await repo.depositQuote('10000.00');
      expect(quote.walletCredit, '10000.00');
      expect(quote.totalToSend, '10424.12');
    },
  );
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
    'withdrawal binds amount, fee and verified recipient to the passcode proof',
    () async {
      final result = await repo.withdraw(
        account: account,
        amount: '50.25',
        currency: 'NGN',
        passcode: '1234',
        fee: '1.00',
      );
      expect(result['status'], 'QUEUED');
      final proof =
          verify(
                () => api.post<Map<String, dynamic>>(
                  '/finance/proof',
                  data: captureAny(named: 'data'),
                ),
              ).captured.single
              as Map;
      expect(proof['passcode'], '1234');
      expect(proof['command'], {
        'kind': 'WITHDRAW',
        'currency': 'NGN',
        'amount': '50.25',
        'fee': '1.00',
        'bankCode': '044',
        'accountNumber': '0690000034',
        'accountName': 'Verified Owner',
      });
      verifyNever(
        () => api.post<Map<String, dynamic>>(
          '/wallet/withdrawals',
          data: any(named: 'data'),
        ),
      );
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
  test('card rollup uses provider-confirmed monthly spending', () async {
    when(() => api.get<Map<String, dynamic>>('/wallet/budget')).thenAnswer(
      (_) async =>
          json({'currency': 'NGN', 'cardSpent': '0.30', 'cardLimit': '30.00'}),
    );
    final spend = await repo.cardSpend('NGN');
    expect(spend.spent, '0.30');
    expect(spend.limit, '30.00');
  });
  test(
    'Home receives matching monthly wallet metrics without another request',
    () async {
      when(() => api.get<Map<String, dynamic>>('/wallet/budget')).thenAnswer(
        (_) async => json({
          'currency': 'NGN',
          'cardSpent': '1200.00',
          'cardLimit': '50000.00',
          'monthlyBudget': '80000.00',
          'spent': '20000.00',
          'periodStart': '2026-12-01T00:00:00Z',
          'resetAt': '2027-01-01T00:00:00Z',
        }),
      );
      final spend = await repo.cardSpend('NGN');
      expect(spend.spent, '1200.00');
      expect(spend.limit, '50000.00');
      expect(spend.monthlySpent, '20000.00');
      expect(spend.monthlyBudget, '80000.00');
      expect(spend.periodStart, DateTime.utc(2026, 12));
      expect(spend.resetAt, DateTime.utc(2027));
      verify(() => api.get<Map<String, dynamic>>('/wallet/budget')).called(1);
      verifyNever(
        () => api.patch<Map<String, dynamic>>(any(), data: any(named: 'data')),
      );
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

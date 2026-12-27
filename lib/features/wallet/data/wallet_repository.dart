import '../../../core/constants/endpoints.dart';
import '../../../core/errors/api_failure.dart';
import '../../../core/network/api_client.dart';
import '../../../core/state/finance_revision.dart';
import '../../finance/finance_repository.dart';
import '../../home/data/home_models.dart';
import 'deposit_quote.dart';
import 'wallet_insights.dart';

/// Refresh retained wallet tabs after money movement or returning from funding.
final walletRevision = financeRevision;

class WalletBank {
  const WalletBank({required this.name, required this.code});
  factory WalletBank.fromJson(Map<String, dynamic> json) =>
      WalletBank(name: json['name'] as String, code: json['code'] as String);
  final String name;
  final String code;
}

class WithdrawalAccount {
  const WithdrawalAccount({
    this.id,
    required this.bank,
    required this.number,
    required this.name,
  });
  final String? id;
  final WalletBank bank;
  final String number;
  final String name;
  factory WithdrawalAccount.fromJson(Map<String, dynamic> json) =>
      WithdrawalAccount(
        id: json['id'] as String,
        bank: WalletBank(
          name: json['bankName'] as String,
          code: json['bankCode'] as String,
        ),
        number: json['accountNumber'] as String,
        name: json['accountName'] as String,
      );
}

/// Saved accounts live on the backend and are scoped to the authenticated user.
class WalletRepository {
  WalletRepository(this.api);
  final ApiClient api;

  Future<Map<String, dynamic>> operation(String id) async {
    final scope = activeFinanceHandoff;
    scope?.check();
    final result = (await api.get<Map<String, dynamic>>(
      '/finance/operations/${Uri.encodeComponent(id)}',
      cancelToken: scope?.cancel,
    )).data!;
    scope?.check();
    return result;
  }

  Future<Map<String, dynamic>> bankingOverview() =>
      FinanceRepository(api).overview();

  Future<Map<String, dynamic>> wallet() async =>
      (await api.get<Map<String, dynamic>>(Endpoints.wallet)).data!;
  Future<Map<String, dynamic>> depositAccount() async =>
      (await api.get<Map<String, dynamic>>(
        Endpoints.walletDepositAccount,
      )).data!;
  Future<DepositQuote> depositQuote(String amount) async =>
      DepositQuote.fromJson(
        (await api.get<Map<String, dynamic>>(
          '/wallet/deposit-quote',
          queryParameters: {'amount': amount},
        )).data!,
      );

  Future<List<WalletBank>> banks() async => ((await api.get<List<dynamic>>(
    Endpoints.walletBanks,
  )).data!).map((e) => WalletBank.fromJson(e as Map<String, dynamic>)).toList();
  Future<WithdrawalAccount> resolve(WalletBank bank, String number) async {
    final data = (await api.post<Map<String, dynamic>>(
      Endpoints.walletResolveAccount,
      data: {'bankCode': bank.code, 'accountNumber': number},
    )).data!;
    return WithdrawalAccount(
      bank: bank,
      number: data['accountNumber'] as String,
      name: data['accountName'] as String,
    );
  }

  Future<String> withdrawalFee({String? amount}) async {
    final response = await api.get<Map<String, dynamic>>(
      '/finance/withdrawal-fee',
      queryParameters: {'amount': amount ?? '0'},
    );
    return response.data!['fee'] as String;
  }

  Future<Map<String, dynamic>> withdraw({
    required WithdrawalAccount account,
    required String amount,
    required String currency,
    required String passcode,
    required String fee,
    String? narration,
  }) async {
    final scope = activeFinanceHandoff;
    scope?.check();
    if (narration?.trim().isNotEmpty == true) {
      throw const ApiFailure(
        kind: FailureKind.business,
        message:
            'Custom withdrawal descriptions are not supported by the banking provider.',
      );
    }
    final finance = FinanceRepository(api);
    if (scope != null) finance.bindHandoff(scope);
    final command = <String, dynamic>{
      'kind': 'WITHDRAW',
      'currency': currency,
      'amount': amount,
      'fee': fee,
      'bankCode': account.bank.code,
      'accountNumber': account.number,
      'accountName': account.name,
    };
    await finance.quote(command);
    scope?.check();
    return finance.execute(command, passcode);
  }

  Future<List<HomeTransaction>> transactions() async {
    final items = <HomeTransaction>[];
    for (var page = 1; ; page++) {
      final data = (await api.get<Map<String, dynamic>>(
        Endpoints.transactions,
        queryParameters: {'page': page, 'pageSize': 100},
      )).data!;
      final rows = data['items'] as List<dynamic>;
      items.addAll(
        rows.map((e) => HomeTransaction.fromJson(e as Map<String, dynamic>)),
      );
      if (rows.length < 100 ||
          items.length >= (data['total'] as num? ?? double.infinity)) {
        break;
      }
    }
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  Future<CardSpend> cardSpend(String currency) async {
    final data = (await api.get<Map<String, dynamic>>(
      Endpoints.walletBudget,
    )).data!;
    if (data['currency'] != currency) {
      return const CardSpend(spent: '0.00', limit: '');
    }
    final limit = data['cardLimit'] as String? ?? '0.00';
    return CardSpend(
      spent: data['cardSpent'] as String? ?? '0.00',
      limit: limit == '0.00' ? '' : limit,
      monthlyBudget: data['monthlyBudget'] as String?,
      monthlySpent: data['spent'] as String?,
      periodStart: DateTime.tryParse(data['periodStart'] as String? ?? ''),
      resetAt: DateTime.tryParse(data['resetAt'] as String? ?? ''),
    );
  }

  Future<WalletBudget> budget() async => WalletBudget.fromJson(
    (await api.get<Map<String, dynamic>>(Endpoints.walletBudget)).data!,
  );
  Future<WalletBudget> updateBudget(String amount) async {
    final scope = activeFinanceHandoff;
    scope?.check();
    final data = (await api.patch<Map<String, dynamic>>(
      Endpoints.walletBudget,
      data: {'monthlyBudget': amount},
      cancelToken: scope?.cancel,
    )).data!;
    scope?.check();
    return WalletBudget.fromJson(data);
  }

  Future<void> categorize(String id, SpendingCategory category) async {
    final scope = activeFinanceHandoff;
    scope?.check();
    await api.patch<Map<String, dynamic>>(
      Endpoints.walletTransactionCategory(Uri.encodeComponent(id)),
      data: {'category': category.code},
      cancelToken: scope?.cancel,
    );
    scope?.check();
  }

  Future<List<WalletActivity>> activity() async {
    final rows = <WalletActivity>[];
    for (var page = 1; ; page++) {
      final data = (await api.get<Map<String, dynamic>>(
        Endpoints.transactions,
        queryParameters: {'page': page, 'pageSize': 100},
      )).data!;
      final items = data['items'] as List<dynamic>;
      rows.addAll(
        items.map(
          (row) => WalletActivity.fromJson(row as Map<String, dynamic>),
        ),
      );
      if (items.length < 100 ||
          rows.length >= (data['total'] as num? ?? double.infinity)) {
        break;
      }
    }
    rows.sort(
      (a, b) => b.transaction.createdAt.compareTo(a.transaction.createdAt),
    );
    return rows;
  }

  Future<List<WithdrawalAccount>> savedAccounts() async =>
      ((await api.get<List<dynamic>>(Endpoints.walletBankAccounts)).data!)
          .map(
            (item) => WithdrawalAccount.fromJson(item as Map<String, dynamic>),
          )
          .toList();

  Future<WithdrawalAccount> saveAccount(WithdrawalAccount account) async {
    final scope = activeFinanceHandoff;
    scope?.check();
    final data = (await api.post<Map<String, dynamic>>(
      Endpoints.walletBankAccounts,
      data: {'bankCode': account.bank.code, 'accountNumber': account.number},
      cancelToken: scope?.cancel,
    )).data!;
    scope?.check();
    return WithdrawalAccount.fromJson(data);
  }

  Future<void> removeSavedAccount(String id) async {
    final scope = activeFinanceHandoff;
    scope?.check();
    await api.delete<dynamic>(
      '${Endpoints.walletBankAccounts}/${Uri.encodeComponent(id)}',
      cancelToken: scope?.cancel,
    );
    scope?.check();
  }
}

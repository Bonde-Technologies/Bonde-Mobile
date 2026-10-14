import 'package:flutter/foundation.dart';
import '../../../core/constants/endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../home/data/home_models.dart';
import 'wallet_insights.dart';

/// Refresh retained wallet tabs after money movement or returning from funding.
final walletRevision = ValueNotifier<int>(0);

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

  Future<Map<String, dynamic>> wallet() async =>
      (await api.get<Map<String, dynamic>>(Endpoints.wallet)).data!;
  Future<Map<String, dynamic>> depositAccount() async =>
      (await api.get<Map<String, dynamic>>(
        Endpoints.walletDepositAccount,
      )).data!;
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

  Future<Map<String, dynamic>> withdraw({
    required WithdrawalAccount account,
    required String amount,
    required String currency,
    String? narration,
  }) async => (await api.post<Map<String, dynamic>>(
    Endpoints.walletWithdrawals,
    data: {
      if (account.id != null) 'bankAccountId': account.id,
      if (account.id == null) ...{
        'bankCode': account.bank.code,
        'accountNumber': account.number,
      },
      'amount': amount,
      'currency': currency,
      if (narration != null && narration.isNotEmpty) 'narration': narration,
    },
  )).data!;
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
    var spent = 0;
    var limit = 0;
    for (var page = 1; ; page++) {
      final data = (await api.get<Map<String, dynamic>>(
        Endpoints.cards,
        queryParameters: {
          'page': page,
          'pageSize': 100,
          'filter': 'status:ACTIVE',
        },
      )).data!;
      final rows = data['items'] as List<dynamic>;
      for (final row in rows.cast<Map<String, dynamic>>()) {
        if (row['currency'] != currency) continue;
        spent += _minor(row['totalSpent'] as String? ?? '0.00');
        limit += _minor(row['monthlyLimit'] as String? ?? '0.00');
      }
      if (rows.length < 100 ||
          page >= (data['totalPages'] as num? ?? double.infinity)) {
        break;
      }
    }
    return CardSpend(
      spent: _decimal(spent),
      limit: limit > 0 ? _decimal(limit) : '',
    );
  }

  static int _minor(String value) {
    final parts = value.split('.');
    return int.parse(parts.first) * 100 +
        int.parse((parts.length > 1 ? parts.last : '').padRight(2, '0'));
  }

  static String _decimal(int value) =>
      '${value ~/ 100}.${(value % 100).toString().padLeft(2, '0')}';

  Future<WalletBudget> budget() async => WalletBudget.fromJson(
    (await api.get<Map<String, dynamic>>(Endpoints.walletBudget)).data!,
  );
  Future<WalletBudget> updateBudget(String amount) async =>
      WalletBudget.fromJson(
        (await api.patch<Map<String, dynamic>>(
          Endpoints.walletBudget,
          data: {'monthlyBudget': amount},
        )).data!,
      );
  Future<void> categorize(String id, SpendingCategory category) async {
    await api.patch<Map<String, dynamic>>(
      Endpoints.walletTransactionCategory(id),
      data: {'category': category.code},
    );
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

  Future<WithdrawalAccount> saveAccount(WithdrawalAccount account) async =>
      WithdrawalAccount.fromJson(
        (await api.post<Map<String, dynamic>>(
          Endpoints.walletBankAccounts,
          data: {
            'bankCode': account.bank.code,
            'accountNumber': account.number,
          },
        )).data!,
      );
}

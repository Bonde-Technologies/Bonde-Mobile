import 'package:injectable/injectable.dart';

import '../../../core/storage/offline_cache.dart';
import 'home_models.dart';

/// Only the four dashboard sections, scoped to the authenticated account.
class HomeSnapshot {
  const HomeSnapshot({
    this.profile,
    this.balance,
    this.transactions = const [],
    this.cardSpend,
  });

  final UserProfile? profile;
  final WalletBalance? balance;
  final List<HomeTransaction> transactions;
  final CardSpend? cardSpend;

  factory HomeSnapshot.fromJson(Map<String, dynamic> json) => HomeSnapshot(
    profile: json['profile'] == null
        ? null
        : UserProfile.fromJson(
            Map<String, dynamic>.from(json['profile'] as Map),
          ),
    balance: json['balance'] == null
        ? null
        : WalletBalance.fromJson(
            Map<String, dynamic>.from(json['balance'] as Map),
          ),
    transactions: (json['transactions'] as List? ?? [])
        .map(
          (item) =>
              HomeTransaction.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList(),
    cardSpend: json['cardSpend'] == null
        ? null
        : CardSpend.fromJson(
            Map<String, dynamic>.from(json['cardSpend'] as Map),
          ),
  );

  Map<String, dynamic> toJson() => {
    'profile': profile?.toJson(),
    'balance': balance?.toJson(),
    'transactions': transactions.map((item) => item.toJson()).toList(),
    'cardSpend': cardSpend?.toJson(),
  };
}

@LazySingleton()
class HomeCache {
  HomeCache(this._storage);
  final OfflineCache _storage;
  String _key(String accountId) => 'home.finance.v1.$accountId';

  Future<HomeSnapshot?> read(String accountId) async {
    final json = await _storage.read<Map<dynamic, dynamic>>(_key(accountId));
    return json == null
        ? null
        : HomeSnapshot.fromJson(Map<String, dynamic>.from(json));
  }

  Future<void> write(String accountId, HomeSnapshot snapshot) =>
      _storage.write(_key(accountId), snapshot.toJson());
}

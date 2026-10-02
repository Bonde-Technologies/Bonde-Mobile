import 'package:bonde/core/constants/endpoints.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:injectable/injectable.dart';

import 'home_models.dart';

/// Aggregates the reads behind the home screen.
///
/// The backend exposes no dashboard/summary aggregate, so this fans out across
/// four endpoints. Every method is scoped to the authenticated user by the
/// server; the auth + refresh interceptors already attach the bearer token.
///
/// Money fields are fixed 2-decimal strings end to end — pass them straight to
/// `MoneyFormatter` and never parse them into numbers for arithmetic.
@LazySingleton()
class HomeRepository {
  HomeRepository(this._api);

  final ApiClient _api;

  /// Rows shown in the "Recent transaction" list. The backend returns a plain
  /// JSON array here rather than the pagination envelope.
  static const int recentTransactionLimit = 5;

  /// `GET /api/wallet`.
  ///
  /// A 404 means the account has no wallet provisioned yet, which is a normal
  /// state for a fresh signup — mapped to [WalletBalance.zero] rather than
  /// thrown so the balance card renders ₦0 instead of an error.
  Future<WalletBalance> wallet() async {
    try {
      final response = await _api.get<Map<String, dynamic>>(Endpoints.wallet);
      return WalletBalance.fromJson(response.data!);
    } on ApiFailure catch (failure) {
      if (failure.statusCode == 404) return WalletBalance.zero;
      rethrow;
    }
  }

  /// `GET /api/profile`.
  Future<UserProfile> profile() async {
    final response = await _api.get<Map<String, dynamic>>(Endpoints.profile);
    return UserProfile.fromJson(response.data!);
  }

  /// `GET /api/transactions/recent?limit=N`.
  Future<List<HomeTransaction>> recentTransactions({
    int limit = recentTransactionLimit,
  }) async {
    final response = await _api.get<List<dynamic>>(
      Endpoints.transactionsRecent,
      queryParameters: <String, dynamic>{'limit': limit},
    );
    return (response.data ?? const <dynamic>[])
        .map(
          (Object? item) =>
              HomeTransaction.fromJson(item! as Map<String, dynamic>),
        )
        .toList();
  }

  /// Roll-up behind the Bonde Insight card: the sum of every active card's
  /// `totalSpent` against the sum of their `monthlyLimit`.
  ///
  /// `totalSpent` is cumulative rather than period-scoped, so the aggregate is
  /// a lifetime spend measured against a monthly cap. Cards without a limit
  /// still contribute to [CardSpend.spent] but not to [CardSpend.limit].
  Future<CardSpend> cardSpend() async {
    final response = await _api.get<Map<String, dynamic>>(
      Endpoints.cards,
      queryParameters: <String, dynamic>{
        'page': 1,
        'pageSize': 100,
        // The backend mounts `hpp`, which collapses repeated query params to a
        // single value — one filter per request only.
        'filter': 'status:ACTIVE',
      },
    );

    final items =
        (response.data?['items'] as List<dynamic>?) ?? const <dynamic>[];
    double spent = 0;
    double limit = 0;
    for (final Object? item in items) {
      final card = item! as Map<String, dynamic>;
      spent += double.tryParse(card['totalSpent'] as String? ?? '') ?? 0;
      limit += double.tryParse(card['monthlyLimit'] as String? ?? '') ?? 0;
    }

    if (limit <= 0) {
      return CardSpend(spent: spent.toStringAsFixed(2), limit: '');
    }
    return CardSpend(
      spent: spent.toStringAsFixed(2),
      limit: limit.toStringAsFixed(2),
    );
  }
}

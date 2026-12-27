import 'package:bonde/core/constants/endpoints.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/network/paginated_response.dart';
import 'package:bonde/features/cards/data/card_models.dart';
import 'package:bonde/features/cards/data/cards_repository.dart';
import 'transaction_record.dart';

TransactionsRepository transactionsRepository() =>
    TransactionsRepository(getIt<ApiClient>());

class TransactionsRepository {
  TransactionsRepository(this.api);
  final ApiClient api;

  Future<PaginatedResponse<TransactionRecord>> list({int page = 1}) async {
    final response = await api.get<Map<String, dynamic>>(
      Endpoints.transactions,
      queryParameters: {'page': page, 'pageSize': 20},
    );
    return PaginatedResponse.fromJson(
      response.data!,
      (json) => TransactionRecord.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<TransactionRecord> get(String id) async {
    final response = await api.get<Map<String, dynamic>>(
      Endpoints.transaction(id),
    );
    final json = response.data!;
    final record = TransactionRecord.fromJson(json);
    if (record.cardId == null || record.card != null) return record;
    // Use the existing owned-card API. No PAN or CVV endpoint is requested.
    final cards = CardsRepository(api);
    try {
      final card = await cards.get(record.cardId!);
      String? type;
      try {
        final locks = await cards.locks(record.cardId!);
        type = cardVariantFromLocks(locks).label;
      } on ApiFailure {
        /* Card facts still render if optional locks cannot load. */
      }
      final checkout = record.metadata['bondeCheckout'];
      final method = checkout is Map ? checkout['method'] : null;
      return TransactionRecord.fromJson(
        json,
        cardSummary: TransactionCardSummary(
          name: card.cardName,
          last4: card.cardNumberLast4,
          type: type,
          origin: method == 'ONE_TIME'
              ? 'Created for this purchase'
              : method == 'EXISTING'
              ? 'Existing card'
              : null,
          status: card.stateLabel,
        ),
      );
    } on ApiFailure {
      // A deleted/inaccessible card must not hide its transaction or receipt.
      return record;
    }
  }
}

import '../../../core/constants/endpoints.dart';
import '../../../core/di/di.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/paginated_response.dart';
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
    if (record.id != id) {
      throw const FormatException('Transaction identity mismatch');
    }
    return record;
  }
}

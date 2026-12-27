import 'package:injectable/injectable.dart';

import 'package:bonde/core/constants/endpoints.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/network/paginated_response.dart';
import 'package:bonde/features/finance/finance_repository.dart';
import 'approval_item.dart';

/// Approval feed + single-record access.
///
/// Reads/writes are scoped to the authenticated user by the server; the auth +
/// refresh payloads/error interceptor attach the bearer token already. The
/// list endpoint is overridable per-page and accepts a server-side
/// `filter=status:…` that drives the Approval Center tabs.
@LazySingleton()
class ApprovalsRepository {
  ApprovalsRepository(this._api);

  final ApiClient _api;

  Future<PaginatedResponse<ApprovalItem>> list({
    int page = 1,
    int pageSize = 20,
    String? filter,
  }) async {
    final response = await _api.get<Map<String, dynamic>>(
      Endpoints.approvals,
      queryParameters: <String, dynamic>{
        'page': page,
        'pageSize': pageSize,
        'filter': filter,
      },
    );
    return PaginatedResponse.fromJson(
      response.data!,
      (json) => ApprovalItem.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<ApprovalItem> get(String id) async {
    final response = await _api.get<Map<String, dynamic>>(
      Endpoints.approval(id),
    );
    return ApprovalItem.fromJson(response.data!);
  }

  Future<ApprovalItem> decide({
    required String id,
    required bool approve,
    required String passcode,
  }) async {
    final current = await get(id);
    final finance = FinanceRepository(_api);
    final command = <String, dynamic>{
      'kind': approve ? 'APPROVE' : 'DECLINE',
      'currency': current.currency,
      'amount': '0.00',
      'fee': '0.00',
      'authorizationId': id,
    };
    await finance.execute(command, passcode);
    return get(id);
  }
}

import 'package:injectable/injectable.dart';

import '../../../core/constants/endpoints.dart';
import '../../../core/errors/api_failure.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/paginated_response.dart';
import '../../finance/finance_repository.dart';
import 'approval_item.dart';

/// A preflight read found a decision already recorded by another intent.
class ApprovalAlreadyDecided implements Exception {
  const ApprovalAlreadyDecided(this.item);
  final ApprovalItem item;
}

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
    final scope = activeFinanceHandoff;
    scope?.check();
    final current = await get(id);
    scope?.check();
    if (current.id != id) {
      throw const ApiFailure(
        kind: FailureKind.server,
        message: 'The approval reference changed. Reopen the request.',
      );
    }
    if (current.status != ApprovalStatus.pending) {
      throw ApprovalAlreadyDecided(current);
    }
    final finance = FinanceRepository(_api);
    if (scope != null) finance.bindHandoff(scope);
    final command = <String, dynamic>{
      'kind': approve ? 'APPROVE' : 'DECLINE',
      'currency': current.currency,
      'amount': '0.00',
      'fee': '0.00',
      'authorizationId': id,
    };
    final result = await finance.execute(command, passcode);
    scope?.check();
    if (result['status'] != 'SUCCEEDED') {
      throw const ApiFailure(
        kind: FailureKind.business,
        message:
            'The decision is not confirmed. Refresh the request before retrying.',
      );
    }
    final updated = await get(id);
    scope?.check();
    return updated;
  }
}

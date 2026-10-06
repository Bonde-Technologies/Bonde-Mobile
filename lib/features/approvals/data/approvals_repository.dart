import 'package:injectable/injectable.dart';

import '../../../core/constants/endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/paginated_response.dart';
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

  /// Records a decision (`PATCH /approvals/:id` → `status: APPROVED/DECLINED`)
  /// and returns the refreshed record.
  Future<ApprovalItem> decide({
    required String id,
    required bool approve,
  }) async {
    final response = await _api.patch<Map<String, dynamic>>(
      Endpoints.approval(id),
      data: <String, dynamic>{'status': approve ? 'APPROVED' : 'DECLINED'},
    );
    return ApprovalItem.fromJson(response.data!);
  }

  /// Adds/replaces the approval requester's note (`PATCH /approvals/:id`).
  Future<ApprovalItem> updateNotes({
    required String id,
    required String notes,
  }) async {
    final response = await _api.patch<Map<String, dynamic>>(
      Endpoints.approval(id),
      data: <String, dynamic>{'notes': notes},
    );
    return ApprovalItem.fromJson(response.data!);
  }
}

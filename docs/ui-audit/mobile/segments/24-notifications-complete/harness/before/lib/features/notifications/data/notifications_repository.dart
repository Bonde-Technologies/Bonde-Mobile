import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/network/paginated_response.dart';
import 'package:bonde/features/approvals/data/approvals_repository.dart';
import 'notification_item.dart';

/// Backend notification feed + push-device registration.
///
/// All reads/writes are scoped to the authenticated user by the server; the
/// auth + refresh interceptors already attach the bearer token.
@LazySingleton()
class NotificationsRepository {
  NotificationsRepository(this._api);

  final ApiClient _api;

  Future<PaginatedResponse<NotificationItem>> list({
    int page = 1,
    int pageSize = 20,
    String? filter,
    String? q,
  }) async {
    final response = await _api.get<Map<String, dynamic>>(
      '/notifications',
      queryParameters: <String, dynamic>{
        'page': page,
        'pageSize': pageSize,
        'filter': ?filter,
        'q': ?q,
      },
    );
    return PaginatedResponse.fromJson(
      response.data!,
      (json) => NotificationItem.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<NotificationItem> markRead(String id) async {
    final response = await _api.patch<Map<String, dynamic>>(
      '/notifications/$id/read',
    );
    return NotificationItem.fromJson(response.data!);
  }

  Future<MarkAllReadResult> markAllRead() async {
    final response = await _api.patch<Map<String, dynamic>>(
      '/notifications/read-all',
    );
    return MarkAllReadResult.fromJson(response.data!);
  }

  /// Uses the same passcode-bound authorization flow as Approval Center.
  Future<void> decideApproval({
    required String approvalId,
    required bool approve,
    required String passcode,
  }) async {
    await ApprovalsRepository(
      _api,
    ).decide(id: approvalId, approve: approve, passcode: passcode);
  }

  /// Registers (or upserts) this install's FCM token for push routing.
  Future<void> registerDevice(String token) {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return Future.value();
    }
    return _api.post<void>(
      '/notifications/devices',
      data: <String, dynamic>{'token': token, 'platform': _platformName},
    );
  }

  /// Removes this token so the server stops pushing to it (e.g. on logout).
  Future<void> unregisterDevice(String token) => _api.delete<void>(
    '/notifications/devices',
    data: <String, dynamic>{'token': token},
  );
}

String get _platformName {
  if (kIsWeb) return 'web';
  return switch (defaultTargetPlatform) {
    TargetPlatform.android => 'ANDROID',
    TargetPlatform.iOS => 'IOS',
    _ => 'other',
  };
}

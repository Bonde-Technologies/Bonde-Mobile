import 'package:freezed_annotation/freezed_annotation.dart';

part 'notification_item.freezed.dart';
part 'notification_item.g.dart';

/// Backend `NotificationStatus` values.
enum NotificationStatus {
  @JsonValue('UNREAD')
  unread,
  @JsonValue('READ')
  read,
}

/// Backend `NotificationType` values.
enum NotificationType {
  @JsonValue('SYSTEM')
  system,
  @JsonValue('TRANSACTION')
  transaction,
  @JsonValue('CHAT')
  chat,
  @JsonValue('CARD')
  card,
}

/// In-app notification as returned by `GET /api/notifications`.
@freezed
sealed class NotificationItem with _$NotificationItem {
  const NotificationItem._();

  const factory NotificationItem({
    required String id,
    required String title,
    required String content,
    required NotificationStatus status,
    required NotificationType type,
    @JsonKey(defaultValue: <String, dynamic>{}) Map<String, dynamic>? metadata,
    DateTime? readAt,
    required DateTime createdAt,
  }) = _NotificationItem;

  factory NotificationItem.fromJson(Map<String, dynamic> json) =>
      _$NotificationItemFromJson(json);

  bool get isUnread => status == NotificationStatus.unread;

  /// Whether this notification carries a decisionable approval request.
  ///
  /// Backend activity notifications always carry `{action, entityType,
  /// entityId}`. Only approval records (`entityType == 'transaction_approval'`
  /// with an `approval.*` action) map to a live `PATCH /approvals/:id` decision;
  /// every other emitters (cards, withdrawals, deposits) is informational.
  bool get isApprovalDecision {
    final String? action = metadata?['action'] as String?;
    return isUnread &&
        metadata?['entityType'] == 'transaction_approval' &&
        (action?.startsWith('approval.') ?? false) &&
        ((metadata?['entityId'] as String?) ?? '').isNotEmpty;
  }
}

/// Response DTO for `PATCH /api/notifications/read-all`.
@freezed
sealed class MarkAllReadResult with _$MarkAllReadResult {
  const factory MarkAllReadResult({required int updated}) = _MarkAllReadResult;

  factory MarkAllReadResult.fromJson(Map<String, dynamic> json) =>
      _$MarkAllReadResultFromJson(json);
}

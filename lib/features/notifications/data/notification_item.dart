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

  /// Only live card authorization requests can release a matching retry grant.
  bool get isApprovalDecision =>
      metadata?['live'] == true &&
      metadata?['entityType'] == 'finance_authorization' &&
      metadata?['action'] == 'finance.authorization.request' &&
      metadata?['entityId'] is String &&
      (metadata!['entityId'] as String).trim().isNotEmpty;
}

/// Response DTO for `PATCH /api/notifications/read-all`.
@freezed
sealed class MarkAllReadResult with _$MarkAllReadResult {
  const factory MarkAllReadResult({required int updated}) = _MarkAllReadResult;

  factory MarkAllReadResult.fromJson(Map<String, dynamic> json) =>
      _$MarkAllReadResultFromJson(json);
}

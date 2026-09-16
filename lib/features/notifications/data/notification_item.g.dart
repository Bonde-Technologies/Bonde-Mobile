// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notification_item.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_NotificationItem _$NotificationItemFromJson(Map<String, dynamic> json) =>
    _NotificationItem(
      id: json['id'] as String,
      title: json['title'] as String,
      content: json['content'] as String,
      status: $enumDecode(_$NotificationStatusEnumMap, json['status']),
      type: $enumDecode(_$NotificationTypeEnumMap, json['type']),
      metadata: json['metadata'] as Map<String, dynamic>? ?? {},
      readAt: json['readAt'] == null
          ? null
          : DateTime.parse(json['readAt'] as String),
      createdAt: DateTime.parse(json['createdAt'] as String),
    );

Map<String, dynamic> _$NotificationItemToJson(_NotificationItem instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'content': instance.content,
      'status': _$NotificationStatusEnumMap[instance.status]!,
      'type': _$NotificationTypeEnumMap[instance.type]!,
      'metadata': instance.metadata,
      'readAt': instance.readAt?.toIso8601String(),
      'createdAt': instance.createdAt.toIso8601String(),
    };

const _$NotificationStatusEnumMap = {
  NotificationStatus.unread: 'UNREAD',
  NotificationStatus.read: 'READ',
};

const _$NotificationTypeEnumMap = {
  NotificationType.system: 'SYSTEM',
  NotificationType.transaction: 'TRANSACTION',
  NotificationType.chat: 'CHAT',
  NotificationType.card: 'CARD',
};

_MarkAllReadResult _$MarkAllReadResultFromJson(Map<String, dynamic> json) =>
    _MarkAllReadResult(updated: (json['updated'] as num).toInt());

Map<String, dynamic> _$MarkAllReadResultToJson(_MarkAllReadResult instance) =>
    <String, dynamic>{'updated': instance.updated};

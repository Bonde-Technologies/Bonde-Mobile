import '../router/app_routes.dart';

/// A lightweight, platform-agnostic push/notification message.
class NotificationMessage {
  const NotificationMessage({
    this.title,
    this.body,
    this.data = const <String, String>{},
  });

  final String? title;
  final String? body;

  /// Key/value payload (FCM `data`). Always string-typed.
  final Map<String, String> data;
}

/// A route target derived from a push `{ entityType, entityId }` payload.
class NotificationDeepLink {
  const NotificationDeepLink({
    required this.entityType,
    required this.entityId,
  });

  factory NotificationDeepLink.fromData(Map<String, String> data) {
    final entityType = data['entityType'] ?? 'notification';
    final entityId = data['entityId'] ?? '';
    return NotificationDeepLink(entityType: entityType, entityId: entityId);
  }

  final String entityType;

  /// May be empty when the target is the notifications feed itself.
  final String entityId;

  /// Resolves to a routable location or falls back to the feed.
  String resolveRoute() {
    if (entityType == 'profile') return AppRoutes.profile;
    if (entityType == 'finance_operation') return AppRoutes.bankingActivity;
    if (!RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(entityId) ||
        entityId.trim().isEmpty ||
        entityId.contains('/') ||
        entityId.contains('?') ||
        entityId.contains('#')) {
      return AppRoutes.notifications;
    }
    switch (entityType) {
      case 'service_renewal':
        return '/app/services/$entityId';
      case 'card':
        return AppRoutes.cardDetail.withArg(entityId);
      case 'transaction':
        return AppRoutes.transactionDetail.withArg(entityId);
      case 'finance_authorization':
        return AppRoutes.approvalDetail.withArg(entityId);
      case 'finance_operation':
        return AppRoutes.bankingActivity;
      case 'profile':
        return AppRoutes.profile;
      case 'support-ticket':
        return '${AppRoutes.profile}/support/$entityId';
      case 'chat':
        return AppRoutes.chatDetail.withChatArg(entityId);
      default:
        return AppRoutes.notifications;
    }
  }
}

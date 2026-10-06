import '../data/notification_item.dart';

/// Maps a notification to its feed icon under `assets/icons/notification/`.
///
/// The model exposes only a coarse [NotificationType] and free-text title, so
/// the pick is type-first with a keyword override for events the type cannot
/// express (failures, renewals, subscriptions). Keyword checks are
/// case-insensitive and deliberately conservative: they must not swallow a
/// generic title just because a word appears inside another.
String notificationIconAsset(NotificationItem item) {
  final title = item.title.toLowerCase();

  if (title.contains('fail') ||
      title.contains('declin') ||
      title.contains('reject')) {
    return 'assets/icons/notification/failure.png';
  }
  if (title.contains('renew')) {
    return 'assets/icons/notification/renewal.png';
  }
  if (title.contains('subscription')) {
    return 'assets/icons/notification/subscription.png';
  }
  if (title.contains('approve') ||
      title.contains('success') ||
      title.contains('paid')) {
    return 'assets/icons/notification/check.png';
  }
  return switch (item.type) {
    NotificationType.transaction => 'assets/icons/notification/chart.png',
    NotificationType.card => 'assets/icons/notification/security.png',
    NotificationType.chat => 'assets/icons/notification/phone_outline.png',
    NotificationType.system => 'assets/icons/notification/bell.png',
  };
}

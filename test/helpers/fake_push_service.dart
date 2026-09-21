import 'package:bonde/core/notifications/notification_models.dart';
import 'package:bonde/core/notifications/push_service.dart';

/// No-op [PushService] so the widget smoke test never touches FCM plugins.
class FakePushService implements PushService {
  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<String?> getToken() async => 'fake-fcm-token';

  @override
  Stream<String> get onTokenRefresh => const Stream<String>.empty();

  @override
  Stream<NotificationMessage> get onForegroundMessage =>
      const Stream<NotificationMessage>.empty();

  @override
  Stream<NotificationDeepLink> get onNotificationOpened =>
      const Stream<NotificationDeepLink>.empty();

  @override
  Future<void> initialize() async {}

  @override
  Future<void> showLocalNotification(NotificationMessage message) async {}

  @override
  Future<void> dispose() async {}
}

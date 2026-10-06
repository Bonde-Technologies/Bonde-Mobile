import 'package:bonde/core/notifications/notification_models.dart';
import 'package:bonde/core/notifications/push_service.dart';

/// No-op [PushService] so the widget smoke test never touches FCM plugins.
///
/// [notificationsEnabled] drives both [checkPermission] and
/// [requestPermission]: it steers the bell between the notification list and
/// the permission pre-prompt, and standing in for an OS that will not grant
/// (the permanently-denied case, where the dialog never appears).
class FakePushService implements PushService {
  FakePushService({this.notificationsEnabled = true});

  bool notificationsEnabled;

  /// How many times the OS prompt was requested. Tests use it to prove the
  /// dismissal buttons never trigger the permission flow.
  int requestPermissionCalls = 0;

  @override
  Future<bool> requestPermission() async {
    requestPermissionCalls++;
    return notificationsEnabled;
  }

  @override
  Future<bool> checkPermission() async => notificationsEnabled;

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

import 'package:bonde/features/notifications/data/notification_item.dart';
import 'package:bonde/features/notifications/presentation/notification_icon.dart';
import 'package:flutter_test/flutter_test.dart';

NotificationItem _item({
  String title = 'Notification',
  NotificationType type = NotificationType.system,
}) => NotificationItem(
  id: 'n',
  title: title,
  content: '',
  status: NotificationStatus.unread,
  type: type,
  createdAt: DateTime.utc(2026, 1, 5, 10),
);

void main() {
  group('notificationIconAsset', () {
    test('falls back to the bell for system types', () {
      expect(
        notificationIconAsset(_item(type: NotificationType.system)),
        'assets/icons/notification/bell.png',
      );
    });

    test('maps transactions to the chart icon', () {
      expect(
        notificationIconAsset(_item(type: NotificationType.transaction)),
        'assets/icons/notification/chart.png',
      );
    });

    test('maps card events to the security icon', () {
      expect(
        notificationIconAsset(_item(type: NotificationType.card)),
        'assets/icons/notification/security.png',
      );
    });

    test('maps chat events to the phone icon', () {
      expect(
        notificationIconAsset(_item(type: NotificationType.chat)),
        'assets/icons/notification/phone_outline.png',
      );
    });

    test('a failure title wins over the type', () {
      expect(
        notificationIconAsset(
          _item(
            title: 'Withdrawal failed',
            type: NotificationType.transaction,
          ),
        ),
        'assets/icons/notification/failure.png',
      );
    });

    test('a declined approval reads as failure, not a check', () {
      expect(
        notificationIconAsset(
          _item(title: 'Approval declined', type: NotificationType.transaction),
        ),
        'assets/icons/notification/failure.png',
      );
    });

    test('renewal titles use the renewal icon', () {
      expect(
        notificationIconAsset(
          _item(title: 'Subscription renewed', type: NotificationType.system),
        ),
        'assets/icons/notification/renewal.png',
      );
    });

    test('subscription titles use the subscription icon', () {
      expect(
        notificationIconAsset(
          _item(title: 'New subscription detected'),
        ),
        'assets/icons/notification/subscription.png',
      );
    });

    test('approved titles use the check icon', () {
      expect(
        notificationIconAsset(
          _item(title: 'Approval approved', type: NotificationType.transaction),
        ),
        'assets/icons/notification/check.png',
      );
    });
  });
}
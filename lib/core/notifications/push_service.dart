import 'dart:async';
import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:injectable/injectable.dart';

import '../services/logging_service.dart';
import '../services/profile_preferences.dart';
import 'notification_models.dart';

/// FCM push abstraction.
///
/// Owns token lifecycle, permission, foreground presentation via
/// `flutter_local_notifications`, and deep-link extraction. Feature code
/// depends on this interface so tests can swap a fake.
///
/// Runs in a dedicated background isolate for data messages that arrive while
/// the app is backgrounded or terminated. Notification-payload messages are
/// rendered in the tray by the OS itself, so there is nothing to schedule here
/// today; the handler keeps the isolate warm for future data-only work.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Intentionally empty — see doc comment above.
}

abstract interface class PushService {
  /// Triggers the OS permission dialog if the platform will still show one,
  /// and returns whether notifications ended up enabled.
  ///
  /// A user who already denied for the second time gets no dialog — the call
  /// resolves immediately with `false`. There is no way to distinguish that
  /// case from an ordinary denial without an extra permission package, so
  /// callers treat `false` uniformly.
  Future<bool> requestPermission();

  /// Whether notifications are enabled *right now*, without prompting.
  ///
  /// `false` also covers "never asked", which is the state that should route
  /// the user to the pre-prompt before [requestPermission] is ever called.
  Future<bool> checkPermission();

  Future<String?> getToken();

  Stream<String> get onTokenRefresh;

  /// Messages received while the app is foregrounded (banner + local notif).
  Stream<NotificationMessage> get onForegroundMessage;

  /// Push taps that should route the user somewhere (background/terminated).
  Stream<NotificationDeepLink> get onNotificationOpened;

  Future<void> initialize();

  Future<void> showLocalNotification(NotificationMessage message);

  Future<void> dispose();
}

/// [PushService] backed by Firebase Cloud Messaging.
@LazySingleton(as: PushService)
class FirebasePushService implements PushService {
  FirebasePushService(this._log);

  final LoggingService _log;

  static const String _channelId = 'bonde_notifications';
  static const String _icon = 'ic_stat_bonde';

  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  final _foreground = StreamController<NotificationMessage>.broadcast();
  late final StreamController<NotificationDeepLink> _opened =
      StreamController<NotificationDeepLink>.broadcast(
        onListen: () {
          final pending = _pendingOpen;
          _pendingOpen = null;
          if (pending != null) scheduleMicrotask(() => _opened.add(pending));
        },
      );
  NotificationDeepLink? _pendingOpen;
  void _publishOpen(NotificationDeepLink link) {
    if (_opened.hasListener) {
      _opened.add(link);
    } else {
      _pendingOpen = link;
    }
  }

  Future<void>? _initializing;
  int _localId = 1000;
  bool _initialized = false;
  StreamSubscription<RemoteMessage>? _messageSub, _openedSub;

  void _openLocal(String? payload) {
    if (payload == null) return;
    try {
      final decoded = jsonDecode(payload);
      if (decoded is! Map<String, dynamic>) return;
      final data = decoded.map(
        (key, value) => MapEntry(key, value is String ? value : ''),
      );
      _publishOpen(NotificationDeepLink.fromData(data));
    } on FormatException {
      // Malformed or legacy payloads cannot choose an app destination.
    }
  }

  @override
  Future<void> initialize() async {
    if (_initialized) return;
    return _initializing ??= _initialize()
        .catchError((Object error, StackTrace stack) async {
          await _messageSub?.cancel();
          await _openedSub?.cancel();
          _messageSub = null;
          _openedSub = null;
          Error.throwWithStackTrace(error, stack);
        })
        .then((_) {
          _initialized = true;
        })
        .whenComplete(() => _initializing = null);
  }

  Future<void> _initialize() async {
    const channel = AndroidNotificationChannel(
      _channelId,
      'Notifications',
      description: 'Bonde account activity, transactions and alerts',
      importance: Importance.max,
    );

    await _local.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings(_icon),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) =>
          _openLocal(response.payload),
    );
    final launch = await _local.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp == true) {
      _openLocal(launch?.notificationResponse?.payload);
    }

    final android = _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.createNotificationChannel(channel);

    // iOS presentation while foregrounded.
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      try {
        await FirebaseMessaging.instance
            .setForegroundNotificationPresentationOptions(
              alert: true,
              badge: true,
              sound: true,
            );
      } catch (error, stackTrace) {
        _log.warning(
          'setForegroundNotificationPresentationOptions failed',
          error,
          stackTrace,
        );
      }
    }

    _messageSub = FirebaseMessaging.onMessage.listen(_onForegroundMessage);

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    _openedSub = FirebaseMessaging.onMessageOpenedApp.listen(
      (message) => _emitDeepLink(message),
    );

    final initial = await FirebaseMessaging.instance.getInitialMessage();
    if (initial != null) {
      _emitDeepLink(initial);
    }
  }

  void _onForegroundMessage(RemoteMessage message) {
    final safe = _toNotificationMessage(message);
    _foreground.add(safe);
    if (ProfilePreferences.instance.value['pushEnabled'] == false) return;
    // On iOS the system presents the banner itself via the
    // `setForegroundNotificationPresentationOptions` call in `initialize`;
    // showing a local notification as well would duplicate it. Android has no
    // native foreground presentation, so it still needs the local notification.
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) {
      unawaited(showLocalNotification(safe));
    }
  }

  void _emitDeepLink(RemoteMessage message) {
    final data = _stringData(message.data);
    final entityType = data['entityType'];
    if (entityType == null) return;
    _publishOpen(
      NotificationDeepLink(
        entityType: entityType,
        entityId: data['entityId'] ?? '',
      ),
    );
  }

  NotificationMessage _toNotificationMessage(RemoteMessage message) =>
      NotificationMessage(
        title: message.notification?.title,
        body: message.notification?.body,
        data: _stringData(message.data),
      );

  static Map<String, String> _stringData(Map<String, dynamic> data) =>
      data.map((key, value) => MapEntry(key, value.toString()));

  @override
  Future<bool> requestPermission() async {
    if (kIsWeb) return false;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        final android = _local
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        return (await android?.requestNotificationsPermission()) ?? false;
      case TargetPlatform.iOS:
        final ios = _local
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        return (await ios?.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            )) ??
            false;
      default:
        return false;
    }
  }

  @override
  Future<bool> checkPermission() async {
    if (kIsWeb) return false;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        final android = _local
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        return (await android?.areNotificationsEnabled()) ?? false;
      case TargetPlatform.iOS:
        final ios = _local
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        // `null` means nothing has been asked yet, which reads as "not
        // enabled" so the user meets the pre-prompt first.
        final settings = await ios?.checkPermissions();
        return settings?.isEnabled ?? false;
      default:
        return false;
    }
  }

  @override
  Future<String?> getToken() async {
    try {
      final token = await FirebaseMessaging.instance.getToken();
      return token;
    } catch (error, stackTrace) {
      _log.warning('getToken failed', error, stackTrace);
      return null;
    }
  }

  @override
  Stream<String> get onTokenRefresh {
    try {
      return FirebaseMessaging.instance.onTokenRefresh;
    } catch (error, stackTrace) {
      _log.warning('onTokenRefresh unavailable', error, stackTrace);
      return const Stream<String>.empty();
    }
  }

  @override
  Stream<NotificationMessage> get onForegroundMessage => _foreground.stream;

  @override
  Stream<NotificationDeepLink> get onNotificationOpened => _opened.stream;

  @override
  Future<void> showLocalNotification(NotificationMessage message) async {
    final title = message.title;
    final body = message.body;
    if ((title == null || title.isEmpty) && (body == null || body.isEmpty)) {
      return;
    }
    await _local.show(
      id: _localId++,
      title: title ?? 'Bonde',
      body: body ?? '',
      payload: jsonEncode(message.data),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          'Notifications',
          channelDescription: 'Bonde account activity, transactions and alerts',
          icon: _icon,
          importance: Importance.max,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  @override
  Future<void> dispose() async {
    await _messageSub?.cancel();
    await _openedSub?.cancel();
    await _foreground.close();
    await _opened.close();
  }
}

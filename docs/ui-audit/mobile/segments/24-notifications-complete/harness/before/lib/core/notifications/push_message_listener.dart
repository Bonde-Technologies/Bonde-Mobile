import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:bonde/core/widgets/bonde_notification_banner.dart';
import '../../features/notifications/notification_cubit.dart';
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/di/di.dart';
import 'notification_models.dart';
import 'push_service.dart';

/// Subscribes to the [PushService] streams while mounted (typically at the app
/// root) and translates them into user-facing feedback and navigation.
///
/// - Foreground message → system-style [BondeNotificationBanner] in the root
///   overlay (app icon, title, body, timestamp), auto-dismissed after a hold
///   and queueing one message at a time.
/// - Push/open tap (background/terminated) → deep-link via GoRouter.
class PushMessageListener extends StatefulWidget {
  const PushMessageListener({super.key});

  @override
  State<PushMessageListener> createState() => _PushMessageListenerState();
}

class _PushMessageListenerState extends State<PushMessageListener>
    with SingleTickerProviderStateMixin {
  /// How long a banner stays visible before sliding away.
  static const Duration _hold = Duration(milliseconds: 4200);

  /// Slide-in animation.
  static const Duration _enter = Duration(milliseconds: 300);

  /// Slide-out animation.
  static const Duration _exit = Duration(milliseconds: 220);

  final List<NotificationMessage> _queue = <NotificationMessage>[];
  StreamSubscription<NotificationMessage>? _foregroundSub;
  StreamSubscription<NotificationDeepLink>? _openedSub;
  late final AnimationController _slideController;
  late final Animation<Offset> _slide;

  NotificationMessage? _current;
  Timer? _dismissTimer;

  @override
  void initState() {
    super.initState();
    _slideController = AnimationController(
      vsync: this,
      duration: _enter,
      reverseDuration: _exit,
    );
    _slide = Tween<Offset>(begin: const Offset(0, -1.1), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _slideController,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          ),
        );

    final push = getIt<PushService>();
    _foregroundSub = push.onForegroundMessage.listen(_enqueue);
    _openedSub = push.onNotificationOpened.listen(_navigate);
  }

  void _enqueue(NotificationMessage message) {
    if (getIt.isRegistered<NotificationCubit>()) {
      unawaited(getIt<NotificationCubit>().refreshUnread());
    }
    final title = message.title?.trim();
    final body = message.body?.trim();
    if ((title == null || title.isEmpty) && (body == null || body.isEmpty)) {
      return;
    }
    _queue.add(message);
    if (_current == null) _showNext();
  }

  void _showNext() {
    if (!mounted || _current != null || _queue.isEmpty) return;
    setState(() => _current = _queue.removeAt(0));
    _slideController.forward(from: 0);
    _dismissTimer = Timer(_hold + _enter, _dismiss);
  }

  /// Slides the current banner out; [showNext] then promotes the next queued
  /// message (false after a tap, so a fresh banner doesn't pop over the screen
  /// we just navigated to).
  void _dismiss({bool showNext = true}) {
    if (_current == null) return;
    _dismissTimer?.cancel();
    _dismissTimer = null;
    _slideController.reverse().whenComplete(() {
      if (!mounted) return;
      setState(() => _current = null);
      if (showNext) {
        _showNext();
      } else {
        _queue.clear();
      }
    });
  }

  void _onBannerTap(NotificationMessage message) {
    if (message.data.isNotEmpty) {
      _navigate(NotificationDeepLink.fromData(message.data));
    }
    _dismiss(showNext: false);
  }

  void _navigate(NotificationDeepLink link) {
    if (!mounted) return;
    final context = AppGlobals.navigatorKey.currentContext;
    if (context == null) return;
    GoRouter.of(context).go(link.resolveRoute());
  }

  @override
  void dispose() {
    _dismissTimer?.cancel();
    unawaited(_foregroundSub?.cancel());
    unawaited(_openedSub?.cancel());
    _slideController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final message = _current;
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        const SizedBox.expand(),
        if (message != null)
          SafeArea(
            minimum: const EdgeInsets.only(top: 8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: Alignment.topCenter,
                child: SlideTransition(
                  position: _slide,
                  child: BondeNotificationBanner(
                    title: message.title,
                    body: message.body,
                    onTap: () => _onBannerTap(message),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

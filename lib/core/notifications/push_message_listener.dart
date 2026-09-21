import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/bonde_snackbar.dart';

import '../config/app_globals.dart';
import '../di/di.dart';
import '../services/ui_feedback_service.dart';
import 'notification_models.dart';
import 'push_service.dart';

/// Subscribes to the [PushService] streams while mounted (typically at the app
/// root) and translates them into user-facing feedback and navigation.
///
/// - Foreground message → floating [BondeSnackBar] banner.
/// - Push/open tap (background/terminated) → deep-link via GoRouter.
class PushMessageListener extends StatefulWidget {
  const PushMessageListener({super.key});

  @override
  State<PushMessageListener> createState() => _PushMessageListenerState();
}

class _PushMessageListenerState extends State<PushMessageListener> {
  StreamSubscription<NotificationMessage>? _foregroundSub;
  StreamSubscription<NotificationDeepLink>? _openedSub;

  @override
  void initState() {
    super.initState();
    final push = getIt<PushService>();
    final feedback = getIt<UiFeedbackService>();

    _foregroundSub = push.onForegroundMessage.listen((message) {
      final text = message.title ?? message.body;
      if (text == null || text.isEmpty) return;
      feedback.showSnackBar(text, type: FeedbackType.info);
    });
    _openedSub = push.onNotificationOpened.listen(_navigate);
  }

  void _navigate(NotificationDeepLink link) {
    if (!mounted) return;
    final context = AppGlobals.navigatorKey.currentContext;
    if (context == null) return;
    GoRouter.of(context).go(link.resolveRoute());
  }

  @override
  void dispose() {
    unawaited(_foregroundSub?.cancel());
    unawaited(_openedSub?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

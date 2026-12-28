import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:bonde/core/widgets/bonde_notification_banner.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/notifications/notification_cubit.dart';
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/models/session_state.dart';
import 'package:bonde/core/notifications/notification_models.dart';
import 'package:bonde/core/notifications/push_service.dart';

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
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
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
  SessionCubit? _session;
  StreamSubscription<SessionState>? _sessionSub;
  String? _account;
  int? _revision;
  NotificationDeepLink? _pending;
  bool get _ready {
    final s = _session?.state;
    return (WidgetsBinding.instance.lifecycleState == null ||
            WidgetsBinding.instance.lifecycleState ==
                AppLifecycleState.resumed) &&
        s is SessionAuthenticated &&
        s.user?.id != null &&
        s.user!.isEmailVerified &&
        s.passcodeSet == true &&
        (!s.isRestoredSession || s.passcodeUnlocked);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_session != null) return;
    try {
      _session = context.read<SessionCubit>();
    } on ProviderNotFoundException {
      return;
    }
    _sessionChanged(_session!.state);
    _sessionSub = _session!.stream.listen(_sessionChanged);
  }

  void _sessionChanged(SessionState state) {
    final next = state is SessionAuthenticated ? state.user?.id : null;
    final revision = _session?.enrollmentRevision;
    if (next != _account ||
        revision != _revision ||
        state is SessionLoggedOut ||
        state is SessionExpired) {
      if (_account != null && getIt.isRegistered<NotificationCubit>()) {
        getIt<NotificationCubit>().reset();
      }
      // Unknown cold-start links may bind only to restoration of an existing session.
      final restore =
          _account == null &&
          _pending != null &&
          state is SessionAuthenticated &&
          state.isRestoredSession;
      if (!restore) _pending = null;
      _dismissTimer?.cancel();
      _queue.clear();
      _slideController.stop();
      if (mounted && _current != null) setState(() => _current = null);
      _account = next;
      _revision = revision;
    }
    if (_ready && _pending != null) {
      final link = _pending!;
      _pending = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _ready && _account == next && _revision == revision) {
          _navigate(link);
        }
      });
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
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

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final session = _session;
      if (session != null) _sessionChanged(session.state);
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _dismissTimer?.cancel();
      _queue.clear();
      _slideController.stop();
      if (mounted && _current != null) setState(() => _current = null);
    }
  }

  void _enqueue(NotificationMessage message) {
    if (!_ready) return;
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
    final dismissed = _current;
    _slideController.reverse().whenComplete(() {
      if (!mounted || !identical(_current, dismissed)) return;
      setState(() => _current = null);
      if (showNext) {
        _showNext();
      } else {
        _queue.clear();
      }
    });
  }

  void _onBannerTap(NotificationMessage message) {
    if (!identical(_current, message) || !_ready) return;
    if (message.data.isNotEmpty) {
      _navigate(NotificationDeepLink.fromData(message.data));
    }
    _dismiss(showNext: false);
  }

  void _navigate(NotificationDeepLink link) {
    if (!mounted) return;
    if (!_ready) {
      final s = _session?.state;
      if (s is SessionUnknown || s is SessionAuthenticated) _pending = link;
      return;
    }
    final context = AppGlobals.navigatorKey.currentContext;
    if (context == null) return;
    GoRouter.of(context).go(link.resolveRoute());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _dismissTimer?.cancel();
    unawaited(_sessionSub?.cancel());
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

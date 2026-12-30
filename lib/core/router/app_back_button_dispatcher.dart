import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/session_cubit.dart';
import '../models/session_state.dart';
import 'app_routes.dart';

/// Lets Navigator and screen PopScopes handle Back first. At a branch root,
/// returns through visited tabs or a safe parent instead of closing Android.
/// History is in memory, contains tab paths only, and never crosses a lock or
/// account boundary. It does not collect analytics or retain query/route data.
class AppBackButtonDispatcher extends RootBackButtonDispatcher {
  AppBackButtonDispatcher({
    required this.router,
    required this.session,
    required this.navigatorKey,
  }) {
    router.routerDelegate.addListener(_observe);
    _subscription = session.stream.listen(
      (_) => _observe(sessionChanged: true),
    );
    _observe();
  }

  final GoRouter router;
  final SessionCubit session;
  final GlobalKey<NavigatorState> navigatorKey;
  late final StreamSubscription<SessionState> _subscription;
  final _tabs = <String>[];
  Object? _owner;
  String? _currentTab, _returningTo;
  bool _exitDialogOpen = false;

  /// Root routes still handle Back through this dispatcher. Tell Android's
  /// predictive-back integration to send the event to Flutter at an empty
  /// Navigator stack, rather than finishing the activity directly.
  bool onNavigationNotification(NavigationNotification notification) {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      unawaited(SystemNavigator.setFrameworkHandlesBack(true));
    }
    return true;
  }

  static const _tabPaths = {
    AppRoutes.home,
    AppRoutes.wallet,
    AppRoutes.cards,
    AppRoutes.transactions,
  };

  bool get _ready {
    final s = session.state;
    return s is SessionAuthenticated &&
        s.user?.isEmailVerified == true &&
        s.passcodeSet == true &&
        (!s.isRestoredSession || s.passcodeUnlocked);
  }

  void _observe({bool sessionChanged = false}) {
    final s = session.state;
    final owner = (
      session.enrollmentRevision,
      s is SessionAuthenticated ? s.user?.id : null,
      _ready,
    );
    if (owner != _owner) {
      _tabs.clear();
      _currentTab = null;
      _returningTo = null;
      _owner = owner;
      // The router has not applied the new session's redirect yet. Its current
      // route still belongs to the old epoch; wait for the route notification.
      if (sessionChanged) return;
    }
    final path = router.routerDelegate.currentConfiguration.uri.path;
    if (!_ready || !_tabPaths.contains(path) || path == _currentTab) return;
    if (_returningTo == path) {
      _returningTo = null;
    } else if (_currentTab != null) {
      _tabs.add(_currentTab!);
      if (_tabs.length > 20) _tabs.removeAt(0);
    }
    _currentTab = path;
  }

  @override
  Future<bool> didPopRoute() async {
    // Includes sheets, dialogs, pushed detail pages and their PopScopes.
    if (await super.didPopRoute()) return true;
    if (_exitDialogOpen) return true;
    final path = router.routerDelegate.currentConfiguration.uri.path;
    if (session.state is SessionAuthenticated) {
      // Never navigate around onboarding or an unresolved/locked session.
      if (!_ready) return true;
      if (_tabPaths.contains(path) && _tabs.isNotEmpty) {
        final target = _tabs.removeLast();
        _returningTo = target;
        router.go(target);
        return true;
      }
      final parent = _parent(path);
      if (parent != null) {
        // Do not append an abandoned tab when falling back to Home, or the
        // next Back would replay it and create a loop after a cold link.
        if (_tabPaths.contains(parent)) _returningTo = parent;
        router.go(parent);
        return true;
      }
    } else if (session.state is SessionUnknown) {
      return true;
    } else if (path != AppRoutes.login &&
        path != AppRoutes.onboarding &&
        path != AppRoutes.splash) {
      router.go(AppRoutes.login);
      return true;
    }

    final context = navigatorKey.currentContext;
    if (context == null || !context.mounted) return true;
    final owner = _owner;
    _exitDialogOpen = true;
    try {
      final exit = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Exit Bonde?'),
          content: const Text('Do you want to close the app?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Stay'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Exit'),
            ),
          ],
        ),
      );
      if (exit == true && owner == _owner) await SystemNavigator.pop();
    } finally {
      _exitDialogOpen = false;
    }
    return true;
  }

  String? _parent(String path) {
    if (path == AppRoutes.home) return null;
    if (path.startsWith('${AppRoutes.profile}/')) return AppRoutes.profile;
    if (path.startsWith('${AppRoutes.settings}/')) return AppRoutes.settings;
    if (path == AppRoutes.settings) return AppRoutes.profile;
    if (path.startsWith('${AppRoutes.cards}/')) return AppRoutes.cards;
    if (path.startsWith('${AppRoutes.transactions}/')) {
      return AppRoutes.transactions;
    }
    if (path.startsWith('${AppRoutes.approvals}/')) return AppRoutes.approvals;
    if (path.startsWith('${AppRoutes.chat}/')) return AppRoutes.chatHistory;
    return AppRoutes.home;
  }

  void dispose() {
    router.routerDelegate.removeListener(_observe);
    unawaited(_subscription.cancel());
    _tabs.clear();
  }
}

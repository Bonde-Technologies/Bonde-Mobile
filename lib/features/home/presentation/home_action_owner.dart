import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/models/session_state.dart';
import '../../../core/router/app_routes.dart';
import '../../auth/presentation/session_cubit.dart';

/// One explicit intent. Retirement is irreversible, including after uncovering.
class HomeActionOwner with WidgetsBindingObserver {
  HomeActionOwner(
    this.context, {
    this.onRetired,
    SessionCubit? session,
    int? revision,
    String? account,
  }) {
    _session = session ?? _readSession(context);
    _revision = revision ?? _session?.enrollmentRevision;
    final state = _session?.state;
    _account =
        account ?? (state is SessionAuthenticated ? state.user?.id : null);
    // Home is inside a shell branch Navigator. Root overlays and inactive
    // branches cannot be detected using only the nearest page route.
    void include(ModalRoute<dynamic>? route) {
      if (route != null && !_routes.contains(route)) _routes.add(route);
    }

    include(ModalRoute.of(context));
    NavigatorState? navigator = Navigator.maybeOf(context);
    while (navigator != null) {
      include(ModalRoute.of(navigator.context));
      navigator = navigator.context.findAncestorStateOfType<NavigatorState>();
    }
    _animations.addAll(
      _routes
          .map((route) => route.secondaryAnimation)
          .whereType<Animation<double>>(),
    );
    for (final animation in _animations) {
      animation.addListener(observeRoute);
    }
    _router = GoRouter.maybeOf(context);
    _router?.routerDelegate.addListener(observeRoute);
    _subscription = _session?.stream.listen((_) {
      if (!_sameSession) retire();
    });
    WidgetsBinding.instance.addObserver(this);
  }
  static SessionCubit? _readSession(BuildContext context) {
    try {
      return context.read<SessionCubit>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  final BuildContext context;
  final VoidCallback? onRetired;
  late final SessionCubit? _session;
  late final int? _revision;
  late final String? _account;
  final _routes = <ModalRoute<dynamic>>[];
  final _animations = <Animation<double>>[];
  GoRouter? _router;
  bool get _routesCurrent => _routes.every((route) => route.isCurrent);
  bool get _atHome => _router?.state.uri.path == AppRoutes.home;
  bool get _transitioning =>
      _animations.any((animation) => animation.value > 0);
  StreamSubscription<SessionState>? _subscription;
  final cancel = CancelToken();
  bool _retired = false, _disposed = false;
  int _navigation = 0;
  Completer<void>? _settling;
  String? get account => _account;
  int? get revision => _revision;
  SessionCubit? get session => _session;
  bool get _sameSession {
    final s = _session?.state;
    if (_session == null) return false;
    return !_session.isClosed &&
        _revision == _session.enrollmentRevision &&
        s is SessionAuthenticated &&
        _account != null &&
        s.user?.id == _account &&
        s.user?.isEmailVerified == true &&
        s.passcodeSet == true &&
        (!s.isRestoredSession || s.passcodeUnlocked);
  }

  bool get owned =>
      !_disposed &&
      !_retired &&
      context.mounted &&
      _sameSession &&
      (WidgetsBinding.instance.lifecycleState == null ||
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed);
  bool get active => owned && _routesCurrent && _atHome;
  void observeRoute() {
    if (!_disposed &&
        _navigation == 0 &&
        (!owned || !_routesCurrent || !_atHome || _transitioning)) {
      retire();
    }
  }

  void retire() {
    if (_retired || _disposed) return;
    _retired = true;
    if (!(_settling?.isCompleted ?? true)) _settling!.complete();
    cancel.cancel('Home action owner retired');
    onRetired?.call();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if ([
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.detached,
    ].contains(state)) {
      retire();
    }
  }

  Future<T?> navigate<T>(Future<T?> Function() open) async {
    if (!active) return null;
    _navigation++;
    try {
      final result = await open();
      if (!owned) return null;
      if ((!_routesCurrent || !_atHome)) {
        retire();
        return null;
      }
      if (_transitioning) {
        final settled = _settling = Completer<void>();
        void changed() {
          if ((!_routesCurrent || !_atHome)) retire();
          if ((!owned || !_transitioning) && !settled.isCompleted) {
            settled.complete();
          }
        }

        for (final animation in _animations) {
          animation.addListener(changed);
        }
        try {
          changed();
          await settled.future;
        } finally {
          for (final animation in _animations) {
            animation.removeListener(changed);
          }
          _settling = null;
        }
      }
      return active ? result : null;
    } finally {
      _navigation--;
      if ((!_routesCurrent || !_atHome)) retire();
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    if (!(_settling?.isCompleted ?? true)) _settling!.complete();
    cancel.cancel('Home action owner disposed');
    for (final animation in _animations) {
      animation.removeListener(observeRoute);
    }
    _router?.routerDelegate.removeListener(observeRoute);
    _subscription?.cancel();
    WidgetsBinding.instance.removeObserver(this);
  }
}

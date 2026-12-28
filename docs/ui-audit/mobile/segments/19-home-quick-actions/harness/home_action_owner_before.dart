import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:bonde/core/models/session_state.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';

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
    _route = ModalRoute.of(context);
    _animation = _route?.secondaryAnimation;
    _animation?.addListener(observeRoute);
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
  late final ModalRoute<dynamic>? _route;
  Animation<double>? _animation;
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
  bool get active => owned && (_route?.isCurrent ?? true);
  void observeRoute() {
    if (!_disposed && _navigation == 0 && (_animation?.value ?? 0) > 0) {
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
      if (!(_route?.isCurrent ?? true)) {
        retire();
        return null;
      }
      if ((_animation?.value ?? 0) > 0) {
        final settled = _settling = Completer<void>();
        void changed() {
          if (!(_route?.isCurrent ?? true)) retire();
          if ((!owned || (_animation?.value ?? 0) == 0) &&
              !settled.isCompleted) {
            settled.complete();
          }
        }

        _animation?.addListener(changed);
        try {
          changed();
          await settled.future;
        } finally {
          _animation?.removeListener(changed);
          _settling = null;
        }
      }
      return active ? result : null;
    } finally {
      _navigation--;
      if (!(_route?.isCurrent ?? true)) retire();
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    if (!(_settling?.isCompleted ?? true)) _settling!.complete();
    cancel.cancel('Home action owner disposed');
    _animation?.removeListener(observeRoute);
    _subscription?.cancel();
    WidgetsBinding.instance.removeObserver(this);
  }
}

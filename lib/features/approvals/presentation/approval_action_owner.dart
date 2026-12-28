import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/models/session_state.dart';
import '../../auth/presentation/session_cubit.dart';
import '../../finance/finance_repository.dart';
import '../../passcode/presentation/enter_passcode_screen.dart';

/// One explicit intent. Retirement is irreversible, including after uncovering.
class ApprovalActionOwner with WidgetsBindingObserver {
  ApprovalActionOwner(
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
    // Approvals may be inside a shell branch Navigator. Root overlays and inactive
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
    _location = _router?.state.uri.toString();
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
  late final String? _location;
  bool get _atHome =>
      _router == null || _router!.state.uri.toString() == _location;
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
    cancel.cancel('Approval action owner retired');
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
    cancel.cancel('Card action owner disposed');
    for (final animation in _animations) {
      animation.removeListener(observeRoute);
    }
    _router?.routerDelegate.removeListener(observeRoute);
    _subscription?.cancel();
    WidgetsBinding.instance.removeObserver(this);
  }
}

/// Read responses may finish behind a known route, but never cross accounts.
class ApprovalSessionLease {
  ApprovalSessionLease(BuildContext context) : _context = context {
    _leaseSession = ApprovalActionOwner._readSession(context);
    _leaseRevision = _leaseSession?.enrollmentRevision;
    final s = _leaseSession?.state;
    _leaseAccount = s is SessionAuthenticated ? s.user?.id : null;
  }
  final BuildContext _context;
  SessionCubit? _leaseSession;
  int? _leaseRevision;
  String? _leaseAccount;
  String? get account => _leaseAccount;
  int? get revision => _leaseRevision;
  Stream<SessionState>? get changes => _leaseSession?.stream;
  bool get active {
    final s = _leaseSession?.state;
    return _context.mounted &&
        _leaseSession?.enrollmentRevision == _leaseRevision &&
        s is SessionAuthenticated &&
        s.user?.id == _leaseAccount &&
        s.user?.isEmailVerified == true &&
        s.passcodeSet == true &&
        (!s.isRestoredSession || s.passcodeUnlocked);
  }
}

Future<String?> confirmOwnedApprovalAction(
  BuildContext context,
  ApprovalActionOwner owner, {
  String reason = 'Confirm this approval decision with your passcode',
}) async {
  var completed = false;
  ModalRoute<dynamic>? authRoute;
  Animation<double>? covering;
  void observeCover() {
    if (authRoute?.isCurrent == false || (covering?.value ?? 0) > 0) {
      owner.retire();
    }
  }

  try {
    return await owner.navigate(
      () => Navigator.of(context).push<String>(
        MaterialPageRoute(
          builder: (auth) {
            authRoute ??= ModalRoute.of(auth);
            if (covering == null) {
              covering = authRoute?.secondaryAnimation;
              covering?.addListener(observeCover);
            }
            return EnterPasscodeScreen(
              allowBiometrics: false,
              reason: reason,
              onValidated: (code) {
                if (completed ||
                    !owner.owned ||
                    ModalRoute.of(auth)?.isCurrent != true) {
                  return;
                }
                completed = true;
                Navigator.of(auth).pop(code);
              },
            );
          },
        ),
      ),
    );
  } finally {
    covering?.removeListener(observeCover);
  }
}

Future<T> withApprovalAction<T>(
  ApprovalActionOwner owner,
  Future<T> Function() action,
) => withFinanceHandoff(
  FinanceRequestScope(
    cancel: owner.cancel,
    isActive: () => owner.active,
    owner: owner.account!,
  ),
  action,
);

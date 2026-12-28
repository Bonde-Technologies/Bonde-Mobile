import '../models/session_state.dart';
import 'app_routes.dart';

/// Memory-only return destination for an existing session. Never stores forms,
/// PINs, payment consent, or a destination to replay after a fresh sign-in.
class SessionDestination {
  String? _path, _account;
  int? _revision;
  bool _restoring = false;
  void observe(SessionState state, int revision) {
    if (state is SessionLoggedOut || state is SessionExpired) {
      clear();
      return;
    }
    if (state is! SessionAuthenticated) return;
    if (_path == null) return;
    if (_restoring) {
      if (!state.isRestoredSession) {
        clear();
        return;
      }
      if (state.user?.id != null) {
        _account = state.user!.id;
        _revision = revision;
        _restoring = false;
      }
    } else if (_account != state.user?.id || _revision != revision) {
      clear();
    }
  }

  void remember(Uri uri, SessionState state, int revision) {
    final path = readDestination(uri);
    if (path == null || (_path != null && path == AppRoutes.home)) return;
    if (state is SessionUnknown ||
        (state is SessionAuthenticated &&
            state.isRestoredSession &&
            state.user == null)) {
      _path = path;
      _restoring = true;
      return;
    }
    if (state is SessionAuthenticated && state.user?.id != null) {
      _path = path;
      _account = state.user!.id;
      _revision = revision;
      _restoring = false;
    }
  }

  String? take(
    SessionAuthenticated state,
    int revision, {
    required String location,
  }) {
    observe(state, revision);
    if (_path == null ||
        _restoring ||
        _account != state.user?.id ||
        state.passcodeSet != true ||
        state.user?.isEmailVerified != true ||
        (state.isRestoredSession && !state.passcodeUnlocked)) {
      return null;
    }
    if (location == _path) {
      clear();
      return null;
    }
    if (const {
      AppRoutes.home,
      AppRoutes.loading,
      AppRoutes.splash,
      AppRoutes.onboarding,
    }.contains(location)) {
      return _path;
    }
    return null;
  }

  void clear() {
    _path = null;
    _account = null;
    _revision = null;
    _restoring = false;
  }
}

/// Only registered read destinations resume automatically; action forms require
/// a fresh user choice. Ignore query/fragment data rather than replaying it.
String? readDestination(Uri uri) {
  if (uri.hasScheme || uri.hasAuthority) return null;
  final path = uri.path;
  if (const {
    AppRoutes.home,
    AppRoutes.wallet,
    AppRoutes.cards,
    AppRoutes.transactions,
    AppRoutes.notifications,
    AppRoutes.approvals,
    AppRoutes.profile,
    AppRoutes.settings,
    AppRoutes.bankingActivity,
    AppRoutes.chatHistory,
  }.contains(path)) {
    return path;
  }
  if (RegExp(
    r'^/app/(?:cards/[A-Za-z0-9_-]+(?:/(?:transactions|history))?|transactions/[A-Za-z0-9_-]+(?:/receipt)?|approvals/[A-Za-z0-9_-]+|chat/[A-Za-z0-9_-]+|services/[A-Za-z0-9_-]+|profile/support/[A-Za-z0-9_-]+)$',
  ).hasMatch(path)) {
    return path;
  }
  return null;
}

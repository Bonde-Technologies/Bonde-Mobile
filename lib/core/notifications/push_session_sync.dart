import 'dart:async';

import 'package:injectable/injectable.dart';

import '../../features/notifications/data/notifications_repository.dart';
import '../errors/api_failure.dart';
import '../services/logging_service.dart';
import 'push_service.dart';

/// Binds the session lifecycle to push token registration.
///
/// On start (session authenticated): initialize messaging, request
/// permission, upload the current FCM token and keep it fresh on refresh.
/// On stop (logout/expiry): cancel the refresh listener and best-effort
/// unregister the token so the server stops pushing to this install.
@LazySingleton()
class PushSessionSync {
  PushSessionSync(this._push, this._repository, this._log);

  final PushService _push;
  final NotificationsRepository _repository;
  final LoggingService _log;

  StreamSubscription<String>? _refreshSub;
  bool _started = false;
  bool _hasRegistered = false;

  Future<void> start() async {
    if (_started) return;
    _started = true;

    try {
      await _push.initialize();
      await _push.requestPermission();
    } catch (error, stackTrace) {
      _log.warning('[push] init failed', error, stackTrace);
    }

    final token = await _push.getToken();
    if (token != null) await _register(token);

    _refreshSub ??= _push.onTokenRefresh.listen(
      (fresh) => _register(fresh),
      onError: (Object error, StackTrace stackTrace) =>
          _log.warning('[push] token refresh error', error, stackTrace),
    );
  }

  Future<void> stop() async {
    _started = false;
    await _refreshSub?.cancel();
    _refreshSub = null;

    // Only reach the network when we actually registered a token this session —
    // a cold start that never authenticated has nothing to unregister.
    if (!_hasRegistered) return;
    _hasRegistered = false;

    final token = await _push.getToken();
    if (token != null) {
      try {
        await _repository.unregisterDevice(token);
        _log.debug('[push] token unregistered');
      } on ApiFailure catch (failure, stackTrace) {
        _log.warning(
          '[push] unregister failed: ${failure.message}',
          null,
          stackTrace,
        );
      }
    }
  }

  Future<void> _register(String token) async {
    try {
      await _repository.registerDevice(token);
      _hasRegistered = true;
      _log.debug('[push] token registered');
    } on ApiFailure catch (failure, stackTrace) {
      // Backend push support may be unavailable (e.g. older server) — never
      // let token sync surface as an app error.
      _log.warning(
        '[push] registration skipped: ${failure.message}',
        null,
        stackTrace,
      );
    }
  }
}

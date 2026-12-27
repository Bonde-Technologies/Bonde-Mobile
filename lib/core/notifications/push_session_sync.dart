import 'dart:async';

import 'package:injectable/injectable.dart';

import '../../features/notifications/data/notifications_repository.dart';
import '../services/logging_service.dart';
import 'push_service.dart';

/// Binds the session lifecycle to push token registration.
///
/// On start (session authenticated): initialize messaging, check existing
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
  int _generation = 0;
  String? _registeredToken;
  bool get registered => _started && _registeredToken != null;
  bool removalUnconfirmed = false;
  Future<void>? _registration, _stopping;

  Future<void> start() async {
    await _stopping;
    if (_started) return;
    _started = true;
    final generation = ++_generation;
    try {
      await _push.initialize();
      if (generation != _generation) return;
      final allowed = await _push.checkPermission();
      if (generation != _generation) return;
      if (!allowed) {
        _started = false;
        return;
      }
      final token = await _push.getToken();
      if (generation != _generation) return;
      if (token != null) await _queueRegistration(token, generation);
      if (generation != _generation) return;
      if (_registeredToken == null) {
        _started = false;
        return;
      }
      _refreshSub ??= _push.onTokenRefresh.listen(
        (fresh) => _queueRegistration(fresh, generation),
        onError: (Object error, StackTrace stackTrace) =>
            _log.warning('[push] token refresh error', error, stackTrace),
      );
    } catch (error, stackTrace) {
      if (generation == _generation) _started = false;
      _log.warning('[push] initialization failed', error, stackTrace);
    }
  }

  Future<void> stop() =>
      _stopping ??= _stop().whenComplete(() => _stopping = null);

  Future<void> _stop() async {
    _generation++;
    _started = false;
    await _refreshSub?.cancel();
    _refreshSub = null;
    await _registration;
    final token = _registeredToken;
    _registeredToken = null;
    if (token == null) return;
    removalUnconfirmed = false;
    try {
      await _repository.unregisterDevice(token);
      _log.debug('[push] token unregistered');
    } catch (error, stackTrace) {
      removalUnconfirmed = true;
      _log.warning('[push] unregister failed', error, stackTrace);
    }
  }

  Future<void> _queueRegistration(String token, int generation) {
    final previous = _registration ?? Future<void>.value();
    final next = previous.then((_) async {
      if (generation != _generation || !_started) return;
      try {
        await _repository.registerDevice(token);
        final old = _registeredToken;
        _registeredToken = token;
        if (old != null && old != token) {
          await _repository.unregisterDevice(old);
        }
        _log.debug('[push] token registered');
      } catch (error, stackTrace) {
        _log.warning('[push] registration skipped', error, stackTrace);
      }
    });
    _registration = next;
    return next;
  }
}

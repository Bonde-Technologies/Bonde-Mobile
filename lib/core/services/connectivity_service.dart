import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:injectable/injectable.dart';

/// Exposes the current network status and a stream of changes.
///
/// `ConnectivityPlus` reports both online/offline and the active transport
/// (wifi/mobile/ethernet). The service normalizes these into a simple
/// `online` boolean while keeping the raw results available.
@LazySingleton()
class ConnectivityService {
  ConnectivityService() {
    _subscription = _connectivity.onConnectivityChanged.listen(
      (results) {
        _rawResult = results;
        _emit();
      },
      onError: (_) {
        _online = false;
      },
    );
  }

  final Connectivity _connectivity = Connectivity();
  StreamController<bool>? _controller;
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  List<ConnectivityResult> _rawResult = <ConnectivityResult>[];
  bool _online = true;

  /// Latest raw connectivity results.
  List<ConnectivityResult> get rawResult =>
      List<ConnectivityResult>.unmodifiable(_rawResult);

  /// A broadcast stream of `true`/`false` changes for network availability.
  Stream<bool> get onlineChanges {
    _controller ??= StreamController<bool>.broadcast();
    return _controller!.stream;
  }

  /// Whether the device is currently online.
  bool get isOnline => _online;

  /// One-shot check against the platform.
  Future<bool> checkNow() async {
    final results = await _connectivity.checkConnectivity();
    _rawResult = results;
    _emit();
    return _online;
  }

  void _emit() {
    _online = _rawResult.any((r) => r != ConnectivityResult.none);
    _controller?.add(_online);
  }

  void dispose() {
    _subscription?.cancel();
    _controller?.close();
  }
}

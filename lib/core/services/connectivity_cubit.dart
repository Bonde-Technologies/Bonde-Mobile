import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import 'connectivity_service.dart';

/// App-wide connectivity state. True = online.
///
/// Provided at the root of the app so any feature can react to the
/// connection dropping (retry banners, offline queues, etc.).
@injectable
class ConnectivityCubit extends Cubit<bool> {
  ConnectivityCubit(this._service) : super(true) {
    _subscription = _service.onlineChanges.listen(emit);
    unawaited(_service.checkNow());
  }

  final ConnectivityService _service;
  StreamSubscription<bool>? _subscription;

  /// Manually re-evaluate connectivity (e.g. on app resume).
  Future<void> refresh() => _service.checkNow();

  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
}

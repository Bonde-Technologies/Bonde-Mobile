// ignore_for_file: comment_references

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../features/auth/presentation/session_cubit.dart';
import '../models/session_state.dart';

/// Adapts [SessionCubit]'s stream to a [Listenable] for [GoRouter.refreshListenable].
class SessionRefreshAdapter extends ChangeNotifier {
  SessionRefreshAdapter(this._cubit) {
    _subscription = _cubit.stream.listen((_) => notifyListeners());
  }

  final SessionCubit _cubit;
  late final StreamSubscription<SessionState> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

import 'dart:async';

import 'package:flutter/foundation.dart';

/// Tracks overlapping work so one completed request cannot hide another's UI.
class AppProcessing extends ChangeNotifier {
  static final instance = AppProcessing();

  final Map<Object?, int> _active = {};
  Object? _scope;
  bool _notificationScheduled = false;
  bool get isProcessing => (_active[_scope] ?? 0) > 0;

  /// Work remains attached to the screen where it started. Navigation never
  /// cancels that work, but a destination renders its own loading skeleton.
  void setScope(Object? scope) {
    if (_scope == scope) return;
    _scope = scope;
    _changed();
  }

  VoidCallback begin() {
    final scope = _scope;
    _active[scope] = (_active[scope] ?? 0) + 1;
    _changed();
    var finished = false;
    return () {
      if (finished) return;
      finished = true;
      final remaining = (_active[scope] ?? 1) - 1;
      if (remaining == 0) {
        _active.remove(scope);
      } else {
        _active[scope] = remaining;
      }
      _changed();
    };
  }

  Future<T> run<T>(Future<T> Function() action) async {
    final finish = begin();
    try {
      return await action();
    } finally {
      finish();
    }
  }

  void _changed() {
    if (_notificationScheduled) return;
    _notificationScheduled = true;
    // A screen may start a request in initState during a parent build.
    scheduleMicrotask(() {
      _notificationScheduled = false;
      notifyListeners();
    });
  }
}

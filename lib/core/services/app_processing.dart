import 'dart:async';

import 'package:flutter/foundation.dart';

/// Tracks overlapping work so one completed request cannot hide another's UI.
class AppProcessing extends ChangeNotifier {
  static final instance = AppProcessing();

  int _active = 0;
  bool _notificationScheduled = false;
  bool get isProcessing => _active > 0;

  VoidCallback begin() {
    _active++;
    _changed();
    var finished = false;
    return () {
      if (finished) return;
      finished = true;
      _active--;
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

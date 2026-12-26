import 'dart:async';

import 'biometric_outcome.dart';

/// One prompt's result and cancellation, never a global stop command.
/// Cancel settles the caller immediately. The service can release native
/// ownership on a confirmed stop even when the platform omits the old reply.
class BiometricPrompt {
  factory BiometricPrompt({
    required Future<BiometricOutcome> Function() operation,
    Future<void> Function()? onCancel,
    void Function()? onFinished,
  }) => BiometricPrompt._(operation, onCancel, onFinished);

  BiometricPrompt._(
    Future<BiometricOutcome> Function() operation,
    this._onCancel,
    void Function()? onFinished,
  ) {
    unawaited(_run(operation, onFinished));
  }

  BiometricPrompt.completed(BiometricOutcome outcome) : _onCancel = null {
    _result.complete(outcome);
  }

  final _result = Completer<BiometricOutcome>();
  final Future<void> Function()? _onCancel;
  Future<void>? _stopping;
  Future<BiometricOutcome> get result => _result.future;

  Future<void> cancel() {
    if (_result.isCompleted) return _stopping ?? Future<void>.value();
    _result.complete(const BiometricOutcome.failure(BiometricIssue.canceled));
    // Memoize before invoking the platform, including synchronous failures.
    final stopped = Completer<void>();
    _stopping = stopped.future;
    unawaited(() async {
      try {
        await _onCancel?.call();
      } catch (_) {
        // A failed stop never turns cancellation into authentication success.
        // The owner remains busy until the native operation actually settles.
      } finally {
        stopped.complete();
      }
    }());
    return stopped.future;
  }

  Future<void> _run(
    Future<BiometricOutcome> Function() operation,
    void Function()? onFinished,
  ) async {
    BiometricOutcome outcome;
    try {
      outcome = await operation();
    } catch (_) {
      outcome = const BiometricOutcome.failure(BiometricIssue.unavailable);
    }
    final stopping = _stopping;
    if (stopping != null) await stopping;
    onFinished?.call();
    if (!_result.isCompleted) _result.complete(outcome);
  }
}

abstract interface class BiometricPromptService {
  BiometricPrompt beginPrompt({required String reason});
}

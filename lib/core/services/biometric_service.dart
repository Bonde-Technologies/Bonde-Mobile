import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:injectable/injectable.dart';
import 'package:local_auth/local_auth.dart';

import '../constants/storage_keys.dart';
import 'app_processing.dart';
import 'biometric_outcome.dart';
import 'biometric_prompt.dart';
export 'biometric_outcome.dart';
export 'biometric_prompt.dart';

const _secureOptions = AndroidOptions();

/// Biometric support façade used by UI + app-lock.
abstract interface class BiometricService {
  static int _activePrompts = 0;
  static int _interactivePrompts = 0;

  /// App-lock exemption applies only to an attempt still accepting a result,
  /// never to canceled native cleanup that might take time to acknowledge.
  static bool get isAuthenticating => _interactivePrompts > 0;

  /// Whether the device is capable AND user has a biometric enrolled.
  Future<bool> isBiometricAvailable();

  /// Prompt the OS biometric dialog; returns success/failure.
  Future<bool> authenticate({required String reason});

  /// Whether the user enabled biometric unlock in Bonde settings.
  Future<bool> isBiometricEnabled();

  /// Persist the local unlock preference. Biometric data stays on the device;
  /// enrollment only reports device metadata to the server.
  Future<void> setBiometricEnabled(bool enabled);
}

/// Optional detailed contract keeps established bool consumers compatible.
abstract interface class DetailedBiometricService {
  Future<BiometricCapability> checkCapability();
  Future<BiometricOutcome> verify({required String reason});
}

extension BiometricDetails on BiometricService {
  /// Legacy implementations can suppress late replies; the native implementation
  /// additionally stops only the OS prompt owned by this handle.
  BiometricPrompt beginVerification({required String reason}) {
    final service = this;
    if (service is BiometricPromptService) {
      return (service as BiometricPromptService).beginPrompt(reason: reason);
    }
    return BiometricPrompt(operation: () => verification(reason: reason));
  }

  Future<BiometricCapability> capability() async {
    final service = this;
    if (service is DetailedBiometricService) {
      return (service as DetailedBiometricService).checkCapability();
    }
    return await isBiometricAvailable()
        ? const BiometricCapability(modalities: {BiometricModality.device})
        : const BiometricCapability(issue: BiometricIssue.unavailable);
  }

  Future<BiometricOutcome> verification({required String reason}) async {
    final service = this;
    if (service is DetailedBiometricService) {
      return (service as DetailedBiometricService).verify(reason: reason);
    }
    return await authenticate(reason: reason)
        ? const BiometricOutcome.success()
        : const BiometricOutcome.failure(BiometricIssue.notRecognized);
  }
}

/// [BiometricService] backed by `local_auth`.
@LazySingleton(as: BiometricService)
class LocalAuthBiometricService
    implements
        BiometricService,
        DetailedBiometricService,
        BiometricPromptService {
  static Object? _owner;
  LocalAuthBiometricService(this._storage) : _auth = LocalAuthentication();

  /// Allows deterministic platform-contract tests without a native prompt.
  LocalAuthBiometricService.withAuthentication(this._storage, this._auth);
  final LocalAuthentication _auth;

  final FlutterSecureStorage _storage;

  @override
  Future<bool> isBiometricAvailable() async => (await checkCapability()).ready;

  @override
  Future<BiometricCapability> checkCapability() async {
    try {
      final auth = _auth;
      // A false probe can also represent lockout/denied access on Darwin.
      // Reserve definite hardware/enrollment diagnoses for explicit OS errors.
      if (!await auth.canCheckBiometrics) {
        return const BiometricCapability(issue: BiometricIssue.unavailable);
      }
      final enrolled = await auth.getAvailableBiometrics();
      if (enrolled.isEmpty) {
        return const BiometricCapability(issue: BiometricIssue.notReady);
      }
      if (!await auth.isDeviceSupported()) {
        return const BiometricCapability(issue: BiometricIssue.unavailable);
      }
      // Strength and iris reports cannot be labeled face/fingerprint.
      final generic = enrolled.any(
        (type) =>
            type != BiometricType.face && type != BiometricType.fingerprint,
      );
      return BiometricCapability(
        modalities: generic
            ? const {BiometricModality.device}
            : Set.unmodifiable(
                enrolled.map(
                  (type) => type == BiometricType.face
                      ? BiometricModality.face
                      : BiometricModality.fingerprint,
                ),
              ),
      );
    } catch (error) {
      return BiometricCapability(issue: _issue(error));
    }
  }

  @override
  Future<bool> authenticate({required String reason}) async =>
      (await verify(reason: reason)).succeeded;

  @override
  Future<BiometricOutcome> verify({required String reason}) =>
      beginPrompt(reason: reason).result;

  @override
  BiometricPrompt beginPrompt({required String reason}) {
    if (BiometricService._activePrompts > 0) {
      return BiometricPrompt.completed(
        const BiometricOutcome.failure(BiometricIssue.busy),
      );
    }
    final token = Object();
    _owner = token;
    BiometricService._activePrompts++;
    BiometricService._interactivePrompts++;
    var interactive = true;
    void finishInteraction() {
      if (!interactive) return;
      interactive = false;
      BiometricService._interactivePrompts--;
    }

    final finishProcessing = AppProcessing.instance.begin();
    var released = false;
    void releaseOwnership() {
      if (released) return;
      released = true;
      finishInteraction();
      if (identical(_owner, token)) _owner = null;
      BiometricService._activePrompts--;
      finishProcessing();
    }

    return BiometricPrompt(
      operation: () async {
        try {
          final granted = await _auth.authenticate(
            localizedReason: reason,
            biometricOnly: true,
            // Resuming must never reopen an abandoned prompt automatically.
            persistAcrossBackgrounding: false,
          );
          return granted
              ? const BiometricOutcome.success()
              : const BiometricOutcome.failure(BiometricIssue.notRecognized);
        } catch (error) {
          return BiometricOutcome.failure(_issue(error));
        }
      },
      onCancel: () async {
        // Keep native ownership busy, but do not keep app-lock or the old
        // screen's processing UI suspended while a canceled prompt cleans up.
        finishInteraction();
        finishProcessing();
        if (identical(_owner, token)) {
          final stopped = await _auth.stopAuthentication();
          // Android's plugin can acknowledge the stop and suppress the old
          // authenticate callback. A confirmed stop is terminal evidence;
          // waiting for that callback would leave every later attempt busy.
          if (stopped) releaseOwnership();
        }
      },
      // Idempotent: a late old reply cannot release a newer prompt's owner.
      onFinished: releaseOwnership,
    );
  }

  static BiometricIssue _issue(Object error) {
    if (error is LocalAuthException) {
      return switch (error.code) {
        LocalAuthExceptionCode.noBiometricHardware => BiometricIssue.noHardware,
        LocalAuthExceptionCode.noBiometricsEnrolled ||
        LocalAuthExceptionCode.noCredentialsSet => BiometricIssue.notEnrolled,
        LocalAuthExceptionCode.userCanceled ||
        LocalAuthExceptionCode.systemCanceled ||
        LocalAuthExceptionCode.userRequestedFallback => BiometricIssue.canceled,
        LocalAuthExceptionCode.temporaryLockout =>
          BiometricIssue.temporaryLockout,
        LocalAuthExceptionCode.biometricLockout => BiometricIssue.lockedOut,
        LocalAuthExceptionCode.authInProgress => BiometricIssue.busy,
        _ => BiometricIssue.unavailable,
      };
    }
    if (error is PlatformException) {
      return switch (error.code) {
        'NotEnrolled' || 'PasscodeNotSet' => BiometricIssue.notEnrolled,
        'LockedOut' => BiometricIssue.temporaryLockout,
        'PermanentlyLockedOut' => BiometricIssue.lockedOut,
        'UserCanceled' || 'SystemCanceled' => BiometricIssue.canceled,
        _ => BiometricIssue.unavailable,
      };
    }
    return BiometricIssue.unavailable;
  }

  @override
  Future<bool> isBiometricEnabled() async {
    final raw = await _storage.read(
      key: StorageKeys.biometricEnabled,
      aOptions: _secureOptions,
    );
    return raw == 'true';
  }

  @override
  Future<void> setBiometricEnabled(bool enabled) async {
    await _storage.write(
      key: StorageKeys.biometricEnabled,
      value: enabled.toString(),
      aOptions: _secureOptions,
    );
  }
}

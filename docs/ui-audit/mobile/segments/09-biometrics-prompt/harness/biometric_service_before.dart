import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:injectable/injectable.dart';
import 'package:local_auth/local_auth.dart';

import 'package:bonde/core/constants/storage_keys.dart';
import 'package:bonde/core/services/app_processing.dart';
import 'package:bonde/core/services/biometric_outcome.dart';
export 'package:bonde/core/services/biometric_outcome.dart';

const _secureOptions = AndroidOptions();

/// Biometric support façade used by UI + app-lock.
abstract interface class BiometricService {
  static int _activePrompts = 0;
  static bool get isAuthenticating => _activePrompts > 0;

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
    implements BiometricService, DetailedBiometricService {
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
  Future<BiometricOutcome> verify({required String reason}) async {
    if (BiometricService.isAuthenticating) {
      return const BiometricOutcome.failure(BiometricIssue.busy);
    }
    BiometricService._activePrompts++;
    try {
      final granted = await AppProcessing.instance.run(
        () => _auth.authenticate(
          localizedReason: reason,
          biometricOnly: true,
          persistAcrossBackgrounding: true,
        ),
      );
      return granted
          ? const BiometricOutcome.success()
          : const BiometricOutcome.failure(BiometricIssue.notRecognized);
    } catch (error) {
      return BiometricOutcome.failure(_issue(error));
    } finally {
      BiometricService._activePrompts--;
    }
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

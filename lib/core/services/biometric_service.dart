import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:injectable/injectable.dart';
import 'package:local_auth/local_auth.dart';

import '../constants/storage_keys.dart';
import 'app_processing.dart';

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

/// [BiometricService] backed by `local_auth`.
@LazySingleton(as: BiometricService)
class LocalAuthBiometricService implements BiometricService {
  LocalAuthBiometricService(this._storage);

  final FlutterSecureStorage _storage;

  @override
  Future<bool> isBiometricAvailable() async {
    try {
      // Recheck: users can add/remove biometrics in device settings at any time.
      final auth = LocalAuthentication();
      if (!await auth.canCheckBiometrics || !await auth.isDeviceSupported()) {
        return false;
      }
      return (await auth.getAvailableBiometrics()).isNotEmpty;
    } on LocalAuthException {
      return false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<bool> authenticate({required String reason}) async {
    if (BiometricService.isAuthenticating) return false;
    BiometricService._activePrompts++;
    try {
      return await AppProcessing.instance.run(() async {
        final auth = LocalAuthentication();
        return auth.authenticate(
          localizedReason: reason,
          biometricOnly: true,
          persistAcrossBackgrounding: true,
        );
      });
    } on LocalAuthException {
      return false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    } finally {
      BiometricService._activePrompts--;
    }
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

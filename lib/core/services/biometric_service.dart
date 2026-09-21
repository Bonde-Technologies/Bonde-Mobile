import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:injectable/injectable.dart';
import 'package:local_auth/local_auth.dart';

import '../constants/storage_keys.dart';

const _secureOptions = AndroidOptions();

/// Biometric support façade used by UI + app-lock.
abstract interface class BiometricService {
  /// Whether the device is capable AND user has a biometric enrolled.
  Future<bool> isBiometricAvailable();

  /// Prompt the OS biometric dialog; returns success/failure.
  Future<bool> authenticate({required String reason});

  /// Whether the user enabled biometric unlock in Bonde settings.
  Future<bool> isBiometricEnabled();

  /// Persist the user's biometric preference (handled locally; the
  /// fingerprint itself is registered server-side via the enrolment call).
  Future<void> setBiometricEnabled(bool enabled);
}

/// [BiometricService] backed by `local_auth`.
@LazySingleton(as: BiometricService)
class LocalAuthBiometricService implements BiometricService {
  LocalAuthBiometricService(this._storage);

  final FlutterSecureStorage _storage;

  bool _hasChecked = false;
  bool _isAvailable = false;

  @override
  Future<bool> isBiometricAvailable() async {
    if (_hasChecked) return _isAvailable;
    final auth = LocalAuthentication();
    _isAvailable =
        await auth.canCheckBiometrics && await auth.isDeviceSupported();
    if (_isAvailable) {
      final biometrics = await auth.getAvailableBiometrics();
      _isAvailable = biometrics.isNotEmpty;
    }
    _hasChecked = true;
    return _isAvailable;
  }

  @override
  Future<bool> authenticate({required String reason}) async {
    final auth = LocalAuthentication();
    return auth.authenticate(
      localizedReason: reason,
      biometricOnly: true,
      persistAcrossBackgrounding: true,
    );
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

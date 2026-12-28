import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:injectable/injectable.dart';

import 'package:bonde/core/constants/storage_keys.dart';

const _secureOptions = AndroidOptions();

/// Abstraction over encrypted token persistence (Keystore/Keychain).
abstract interface class TokenStorage {
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
    required DateTime expiry,
  });

  Future<String?> readAccessToken();

  Future<String?> readRefreshToken();

  Future<DateTime?> readExpiry();

  Future<void> clearAll();
}

/// [TokenStorage] backed by [FlutterSecureStorage].
@LazySingleton(as: TokenStorage)
class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage(this._storage);

  final FlutterSecureStorage _storage;

  Future<void> _write(String key, String value) async {
    await _storage.write(key: key, value: value, aOptions: _secureOptions);
  }

  Future<String?> _read(String key) =>
      _storage.read(key: key, aOptions: _secureOptions);

  Future<void> _delete(String key) async {
    await _storage.delete(key: key, aOptions: _secureOptions);
  }

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
    required DateTime expiry,
  }) async {
    await Future.wait(<Future<void>>[
      _write(StorageKeys.accessToken, accessToken),
      _write(StorageKeys.refreshToken, refreshToken),
      _write(
        StorageKeys.sessionExpiry,
        expiry.millisecondsSinceEpoch.toString(),
      ),
    ]);
  }

  @override
  Future<String?> readAccessToken() => _read(StorageKeys.accessToken);

  @override
  Future<String?> readRefreshToken() => _read(StorageKeys.refreshToken);

  @override
  Future<DateTime?> readExpiry() async {
    final raw = await _read(StorageKeys.sessionExpiry);
    if (raw == null) return null;
    final millis = int.tryParse(raw);
    return millis == null ? null : DateTime.fromMillisecondsSinceEpoch(millis);
  }

  @override
  Future<void> clearAll() async {
    await Future.wait(<Future<void>>[
      _delete(StorageKeys.accessToken),
      _delete(StorageKeys.refreshToken),
      _delete(StorageKeys.sessionExpiry),
      _delete(StorageKeys.biometricEnabled),
      _delete(StorageKeys.biometricEnrollmentPending),
    ]);
  }
}

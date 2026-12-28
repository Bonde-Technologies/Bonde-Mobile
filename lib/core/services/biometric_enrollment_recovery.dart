import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/endpoints.dart';
import '../constants/storage_keys.dart';
import '../network/api_client.dart';
import 'biometric_service.dart';

abstract interface class BiometricEnrollmentStore {
  Future<String?> read();
  Future<void> write(String value);
  Future<void> clear();
}

class SecureBiometricEnrollmentStore implements BiometricEnrollmentStore {
  const SecureBiometricEnrollmentStore(this.storage);
  static const key = StorageKeys.biometricEnrollmentPending;
  final FlutterSecureStorage storage;
  @override
  Future<String?> read() => storage.read(key: key);
  @override
  Future<void> write(String value) => storage.write(key: key, value: value);
  @override
  Future<void> clear() => storage.delete(key: key);
}

/// A session lease is revoked on logout, account replacement or passcode lock.
/// It is never persisted as authorization for a future native prompt.
class BiometricEnrollmentLease {
  const BiometricEnrollmentLease(this.accountId, this.valid, {this.revoked});
  final String accountId;
  final bool Function() valid;
  final Stream<void>? revoked;
}

class BiometricEnrollmentPending {
  const BiometricEnrollmentPending({
    required this.accountId,
    required this.deviceId,
    required this.enabled,
    required this.reported,
  });
  factory BiometricEnrollmentPending.parse(String raw) {
    final map = jsonDecode(raw) as Map<String, dynamic>;
    if (map['version'] != 1 ||
        map['accountId'] is! String ||
        map['deviceId'] is! String ||
        (map['deviceId'] as String).isEmpty ||
        map['enabled'] is! bool ||
        map['reported'] is! bool) {
      throw const FormatException('Unreadable biometric recovery record');
    }
    return BiometricEnrollmentPending(
      accountId: map['accountId'] as String,
      deviceId: map['deviceId'] as String,
      enabled: map['enabled'] as bool,
      reported: map['reported'] as bool,
    );
  }
  final String accountId, deviceId;
  final bool enabled, reported;
  String encode({bool? acknowledged}) => jsonEncode({
    'version': 1,
    'accountId': accountId,
    'deviceId': deviceId,
    'enabled': enabled,
    'reported': acknowledged ?? reported,
  });
}

class BiometricEnrollmentException implements Exception {
  const BiometricEnrollmentException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Durable, report-first enrollment. Metadata upserts are scoped by the backend
/// to (authenticated account, stable installation). No biometric material is
/// stored. A journal never substitutes for fresh OS confirmation on recovery.
class BiometricEnrollmentRecovery {
  BiometricEnrollmentRecovery({
    required this.service,
    required this.api,
    required this.store,
    required this.lease,
    this.reportTimeout = const Duration(seconds: 20),
  });
  final BiometricService service;
  final ApiClient api;
  final BiometricEnrollmentStore store;
  final BiometricEnrollmentLease Function() lease;
  final Duration reportTimeout;
  static bool _working = false;
  static final changes = ValueNotifier<int>(0);

  Future<BiometricEnrollmentPending?> pending() async {
    final owner = lease();
    if (!owner.valid()) return null;
    final raw = await store.read();
    if (!owner.valid() || raw == null) return null;
    final result = BiometricEnrollmentPending.parse(raw);
    return result.accountId == owner.accountId ? result : null;
  }

  void _check(BiometricEnrollmentLease owner) {
    if (!owner.valid()) {
      throw const BiometricEnrollmentException(
        'Your session changed. Unlock Bonde and resume setup.',
      );
    }
  }

  Future<void> enable(BiometricOutcome confirmation) =>
      _commit(true, confirmation: confirmation);

  /// Disabling first removes local access, even offline. The durable inactive
  /// report can be retried from Security without requiring biometric access.
  Future<void> disable() => _commit(false);

  Future<void> _commit(bool enabled, {BiometricOutcome? confirmation}) async {
    if (enabled && confirmation?.succeeded != true) {
      throw const BiometricEnrollmentException(
        'Device verification is required.',
      );
    }
    if (_working) {
      throw const BiometricEnrollmentException(
        'Biometric setup is already saving. Please wait.',
      );
    }
    final owner = lease();
    _check(owner);
    _working = true;
    CancelToken? activeRequest;
    final revoked = owner.revoked?.listen(
      (_) => activeRequest?.cancel('Enrollment session changed'),
    );
    try {
      final previouslyEnabled = await service.isBiometricEnabled();
      _check(owner);
      final raw = await store.read();
      _check(owner);
      var journal = raw == null ? null : BiometricEnrollmentPending.parse(raw);
      if (journal != null && journal.accountId != owner.accountId) {
        // Never replay another account's journal. Logout clears secure state;
        // stale residual metadata cannot authorize an enable on this account.
        throw const BiometricEnrollmentException(
          'Sign out and sign in again before setting up biometrics.',
        );
      }
      if (journal == null || journal.enabled != enabled) {
        final prefs = await SharedPreferences.getInstance();
        _check(owner);
        var id = prefs.getString('biometric.install_id');
        if (id == null) {
          final random = Random.secure();
          id = List.generate(
            24,
            (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
          ).join();
          if (!await prefs.setString('biometric.install_id', id)) {
            throw StateError('Could not persist installation ID');
          }
        }
        _check(owner);
        journal = BiometricEnrollmentPending(
          accountId: owner.accountId,
          deviceId: id,
          enabled: enabled,
          reported: false,
        );
        await store.write(journal.encode());
        _check(owner);
      }
      if (!enabled) {
        await service.setBiometricEnabled(false);
        _check(owner);
      }
      if (!journal.reported) {
        final cancel = CancelToken();
        activeRequest = cancel;
        try {
          _check(owner);
          await api
              .post<dynamic>(
                '${Endpoints.biometricDevices}/local',
                data: {
                  'deviceId': journal.deviceId,
                  'deviceName': 'Bonde · ${defaultTargetPlatform.name}',
                  'biometricType': 'DEVICE',
                  'isActive': enabled,
                },
                cancelToken: cancel,
              )
              .timeout(
                reportTimeout,
                onTimeout: () {
                  cancel.cancel('Biometric device sync timed out');
                  throw TimeoutException('Device sync pending');
                },
              );
        } finally {
          // A response after timeout cannot write a preference or clear journal.
          if (!owner.valid()) cancel.cancel('Enrollment session changed');
        }
        _check(owner);
        await store.write(journal.encode(acknowledged: true));
        _check(owner);
      }
      if (enabled && !previouslyEnabled) {
        await service.setBiometricEnabled(true);
        // A session transition during the storage operation cannot leave local
        // biometric access enabled for an abandoned account.
        if (!owner.valid()) {
          await service.setBiometricEnabled(false);
          _check(owner);
        }
      }
      _check(owner);
      await store.clear();
      _check(owner);
    } finally {
      await revoked?.cancel();
      _working = false;
      changes.value++;
    }
  }
}

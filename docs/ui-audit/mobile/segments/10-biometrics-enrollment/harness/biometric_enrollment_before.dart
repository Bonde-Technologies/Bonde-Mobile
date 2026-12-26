import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/endpoints.dart';
import '../network/api_client.dart';

/// Records OS-local enrollment metadata. No biometric data or signing key is
/// sent, and this record never substitutes for a server-verified passcode.
Future<void> recordLocalBiometricEnrollment(
  ApiClient api, {
  required bool enabled,
  String type = 'DEVICE',
}) async {
  final prefs = await SharedPreferences.getInstance();
  const key = 'biometric.install_id';
  var id = prefs.getString(key);
  if (id == null) {
    final random = Random.secure();
    id = List.generate(
      24,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    await prefs.setString(key, id);
  }
  await api.post<dynamic>(
    '${Endpoints.biometricDevices}/local',
    data: {
      'deviceId': id,
      'deviceName': 'Bonde · ${defaultTargetPlatform.name}',
      'biometricType': type,
      'isActive': enabled,
    },
  );
}

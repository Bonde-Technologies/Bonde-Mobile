import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/storage_keys.dart';

/// Abstraction over non-sensitive key-value persistence.
abstract interface class PrefsStorage {
  Future<bool> getOnboardingSeen();

  Future<void> setOnboardingSeen(bool value);

  Future<String?> getLocale();

  Future<void> setLocale(String value);

  Future<String?> getFcmToken();

  Future<void> setFcmToken(String token);

  Future<DateTime?> getLastLoggedInAt();

  Future<void> setLastLoggedInAt(DateTime value);

  Future<void> clearAll();
}

/// [PrefsStorage] backed by [SharedPreferences].
@LazySingleton(as: PrefsStorage)
class SharedPrefsStorage implements PrefsStorage {
  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  @override
  Future<bool> getOnboardingSeen() async {
    final prefs = await _prefs;
    return prefs.getBool(StorageKeys.onboardingSeen) ?? false;
  }

  @override
  Future<void> setOnboardingSeen(bool value) async {
    final prefs = await _prefs;
    await prefs.setBool(StorageKeys.onboardingSeen, value);
  }

  @override
  Future<String?> getLocale() async {
    final prefs = await _prefs;
    return prefs.getString(StorageKeys.locale);
  }

  @override
  Future<void> setLocale(String value) async {
    final prefs = await _prefs;
    await prefs.setString(StorageKeys.locale, value);
  }

  @override
  Future<String?> getFcmToken() async {
    final prefs = await _prefs;
    return prefs.getString(StorageKeys.fcmToken);
  }

  @override
  Future<void> setFcmToken(String token) async {
    final prefs = await _prefs;
    await prefs.setString(StorageKeys.fcmToken, token);
  }

  @override
  Future<DateTime?> getLastLoggedInAt() async {
    final prefs = await _prefs;
    final millis = prefs.getInt(StorageKeys.lastLoggedInAt);
    return millis == null ? null : DateTime.fromMillisecondsSinceEpoch(millis);
  }

  @override
  Future<void> setLastLoggedInAt(DateTime value) async {
    final prefs = await _prefs;
    await prefs.setInt(
      StorageKeys.lastLoggedInAt,
      value.millisecondsSinceEpoch,
    );
  }

  @override
  Future<void> clearAll() async {
    final prefs = await _prefs;
    await prefs.clear();
  }
}

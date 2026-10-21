import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Account-scoped display preferences and pending purchase identities.
/// Passwords, tokens, passcodes and card credentials are never stored here.
class ProfilePreferences extends ValueNotifier<Map<String, dynamic>> {
  ProfilePreferences._() : super(const {});
  static final instance = ProfilePreferences._();
  String? _userId;
  int _generation = 0;
  Future<void> bind(String? userId) async {
    if (_userId == userId) return;
    _userId = userId;
    final generation = ++_generation;
    value = const {};
    if (userId == null) return;
    final prefs = await SharedPreferences.getInstance();
    try {
      final raw = prefs.getString('profile.preferences.$userId');
      if (raw != null && generation == _generation) {
        value = Map<String, dynamic>.from(
          jsonDecode(raw) as Map<String, dynamic>,
        );
      }
    } catch (_) {
      /* Corrupt cache falls back to server defaults. */
    }
  }

  Future<void> update(Map<String, dynamic> settings) async {
    final userId = _userId;
    if (userId == null) return;
    value = {...value, ...settings};
    final encoded = jsonEncode(value);
    await (await SharedPreferences.getInstance()).setString(
      'profile.preferences.$userId',
      encoded,
    );
  }

  Future<void> local(String key, dynamic setting) => update({key: setting});
}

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
  int _revision = 0;
  int get revision => _revision;
  Future<void> bind(String? userId) async {
    if (_userId == userId) return;
    _userId = userId;
    final generation = ++_generation;
    final revision = ++_revision;
    value = const {};
    if (userId == null) return;
    final prefs = await SharedPreferences.getInstance();
    try {
      final raw = prefs.getString('profile.preferences.$userId');
      if (raw != null && generation == _generation && revision == _revision) {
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
    final generation = _generation;
    final revision = ++_revision;
    value = {...value, ...settings};
    final encoded = jsonEncode(value);
    final prefs = await SharedPreferences.getInstance();
    if (generation != _generation || revision != _revision) return;
    await prefs.setString('profile.preferences.$userId', encoded);
  }

  Future<void> local(String key, dynamic setting) => update({key: setting});
}

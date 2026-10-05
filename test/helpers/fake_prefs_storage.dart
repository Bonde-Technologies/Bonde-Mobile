import 'package:bonde/core/storage/prefs_storage.dart';

/// In-memory [PrefsStorage] for tests.
///
/// Every getter/setter is overridable, and the writes are recorded so a test
/// can assert *what was not* persisted as easily as what was — which is how the
/// one-time biometrics offer stays owned by the passcode screen rather than
/// quietly growing a second source of truth here.
class FakePrefsStorage implements PrefsStorage {
  FakePrefsStorage({
    this.onboardingSeen = false,
    this.biometricsPrompted = false,
    this.locale,
    this.fcmToken,
    this.lastLoggedInAt,
  });

  bool onboardingSeen;
  bool biometricsPrompted;
  String? locale;
  String? fcmToken;
  DateTime? lastLoggedInAt;

  /// Names of the setters that ran, in order.
  final List<String> writes = <String>[];

  @override
  Future<bool> getOnboardingSeen() async => onboardingSeen;

  @override
  Future<void> setOnboardingSeen(bool value) async {
    onboardingSeen = value;
    writes.add('onboardingSeen');
  }

  @override
  Future<String?> getLocale() async => locale;

  @override
  Future<void> setLocale(String value) async {
    locale = value;
    writes.add('locale');
  }

  @override
  Future<String?> getFcmToken() async => fcmToken;

  @override
  Future<void> setFcmToken(String token) async {
    fcmToken = token;
    writes.add('fcmToken');
  }

  @override
  Future<DateTime?> getLastLoggedInAt() async => lastLoggedInAt;

  @override
  Future<void> setLastLoggedInAt(DateTime value) async {
    lastLoggedInAt = value;
    writes.add('lastLoggedInAt');
  }

  @override
  Future<bool> getBiometricsPrompted() async => biometricsPrompted;

  @override
  Future<void> setBiometricsPrompted(bool value) async {
    biometricsPrompted = value;
    writes.add('biometricsPrompted');
  }

  @override
  Future<void> clearAll() async {
    onboardingSeen = false;
    biometricsPrompted = false;
    locale = null;
    fcmToken = null;
    lastLoggedInAt = null;
  }
}


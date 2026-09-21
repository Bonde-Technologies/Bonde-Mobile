/// Keys for persisted values (secure + plain prefs). Kept in one place so
/// storage backends stay consistent.
abstract final class StorageKeys {
  // TokenStorage (secure)
  static const accessToken = 'auth.access_token';
  static const refreshToken = 'auth.refresh_token';
  static const sessionExpiry = 'auth.expiry';

  // PrefsStorage (shared_preferences)
  static const onboardingSeen = 'prefs.onboarding_seen';
  static const lastLoggedInAt = 'prefs.last_logged_in_at';
  static const locale = 'prefs.locale';
  static const fcmToken = 'prefs.fcm_token';

  // Biometric hint (secure)
  static const biometricEnabled = 'biometric.enabled';
}

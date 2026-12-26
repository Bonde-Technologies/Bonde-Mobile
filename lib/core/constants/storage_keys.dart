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
  static const biometricEnrollmentPending = 'biometric.pending_enrollment.v1';

  /// Whether this device has been *offered* biometric enrollment.
  ///
  /// Deliberately separate from [biometricEnabled], which records that the user
  /// actually enrolled. Collapsing them would make declining look identical to
  /// enrolling, and "Not Right Now" would permanently mark the device as
  /// having a biometric the app cannot then use.
  ///
  /// Lives in PrefsStorage rather than TokenStorage on purpose: secure storage
  /// is wiped by `clearAll()` on logout, which would re-ask and break the rule
  /// that the prompt never returns for this device.
  static const biometricsPrompted = 'prefs.biometrics_prompted';
}

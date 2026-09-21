import 'package:flutter/material.dart';

/// Application-wide navigation and feedback slots.
///
/// Consumers (e.g. `UiFeedbackService`, interceptors) use these to surface
/// overlays/toasts from outside the widget tree.
abstract final class AppGlobals {
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();
  static final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();

  /// Ephemeral credentials held only for the register → verify-email → auto-login
  /// transition. Written by the sign-up screen and consumed (then cleared) by
  /// the email-verification screen; never persisted.
  static ({String email, String password})? pendingAutoLogin;

  /// Set when the user skips phone verification on the onboarding gate. While
  /// true the phone gate lets the user reach the shell without a verified
  /// phone. In-memory only: cleared on logout/expiry and reset on restart.
  static bool phoneVerificationSkipped = false;

  /// Set when the user taps "Not Right Now" on the biometrics enrollment
  /// screen. While true the biometrics gate is skipped for the current
  /// session. In-memory only: cleared on logout/expiry and reset on restart.
  static bool biometricsSkipped = false;
}

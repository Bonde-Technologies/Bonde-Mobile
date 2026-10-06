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
}

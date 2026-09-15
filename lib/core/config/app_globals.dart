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
}
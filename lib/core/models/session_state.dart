// ignore_for_file: comment_references
import 'package:freezed_annotation/freezed_annotation.dart';

part 'session_state.freezed.dart';

/// Global session state managed by [SessionCubit].
@freezed
sealed class SessionState with _$SessionState {
  /// Initial / loading state while checking for stored credentials.
  const factory SessionState.unknown() = SessionUnknown;

  /// No active session — user must sign in.
  const factory SessionState.loggedOut() = SessionLoggedOut;

  /// Authenticated with an active session.
  ///
  /// Hydration is staged, so two fields start out `null` and mean *"not known
  /// yet"* rather than `false`:
  ///
  /// - [SessionAuthenticated.passcodeSet] arrives first, from `GET /passcode`.
  ///   It decides lock vs setup, and is the only network call on the boot's
  ///   blocking path.
  /// - [SessionAuthenticated.user] arrives second, from `GET /profile`. It only
  ///   feeds the verification gates, which sit downstream of the passcode, so
  ///   it is fetched while the user is typing their passcode.
  ///
  /// Collapsing these to `false` is what previously let an unanswered gate read
  /// as "requirement not met" and push a fully-onboarded user back through setup.
  const factory SessionState.authenticated({
    required AuthSessionData session,
    bool? passcodeSet,
    AuthUserData? user,
    @Default(false) bool passcodeUnlocked,
    @Default(true) bool isRestoredSession,
  }) = SessionAuthenticated;

  /// Session was invalidated (401, refresh failure).
  const factory SessionState.sessionExpired() = SessionExpired;
}

/// Minimal data subset of [AuthSession] held in-memory by the cubit.
class AuthSessionData {
  const AuthSessionData({
    required this.accessToken,
    required this.refreshToken,
    required this.expiry,
  });

  final String accessToken;
  final String refreshToken;
  final DateTime expiry;

  bool get isExpired => DateTime.now().isAfter(expiry);
}

/// Minimal user data held in-memory by the cubit.
///
/// Only the fields the router's onboarding gates read are kept. The name,
/// avatar and role used to live here and were fetched from `/auth/me` on every
/// cold start, but nothing ever read them — the home screen's greeting comes
/// from `HomeCubit`'s `ProfileDto` instead.
class AuthUserData {
  const AuthUserData({
    required this.id,
    required this.email,
    this.isEmailVerified = false,
    this.isPhoneVerified = false,
  });

  final String id;
  final String email;

  /// Verification flags for the onboarding gates.
  final bool isEmailVerified;
  final bool isPhoneVerified;
}

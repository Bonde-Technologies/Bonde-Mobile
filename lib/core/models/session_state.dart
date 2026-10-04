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
  const factory SessionState.authenticated({
    required AuthSessionData session,
    AuthUserData? user,
    @Default(false) bool passcodeUnlocked,
    @Default(true) bool isRestoredSession,
  }) = SessionAuthenticated;

  /// Session was invalidated (401, refresh failure).
  const factory SessionState.sessionExpired() = SessionExpired;

  /// Tokens are still valid, but the profile fetch exhausted its retries.
  ///
  /// The onboarding gates are derived from that profile, so this state fails
  /// **closed**. Previously `_fetchAndEmitUser` swallowed the error and never
  /// re-emitted, leaving `user == null` — and every gate read `user?.flag ?? true`,
  /// so a single failed `/profile` or `/passcode` request on a cold start let
  /// the user bypass email, phone, biometrics and passcode entirely and land in
  /// the shell. Retrying here rather than guessing the flags keeps an
  /// already-onboarded user from being pushed back through setup.
  const factory SessionState.hydrationFailed() = SessionHydrationFailed;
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
class AuthUserData {
  const AuthUserData({
    required this.id,
    required this.email,
    this.fullName,
    this.phone,
    this.avatarUrl,
    this.isEmailVerified = false,
    this.isPhoneVerified = false,
    this.isBiometricEnabled = false,
    this.isPasscodeSet = false,
    this.role = 'USER',
  });

  final String id;
  final String email;
  final String? fullName;
  final String? phone;
  final String? avatarUrl;
  final bool isEmailVerified;
  final bool isPhoneVerified;

  /// Whether the user has enabled biometric enrollment on this device. Read
  /// from local secure storage during session fetch; drives the biometrics
  /// onboarding gate.
  final bool isBiometricEnabled;

  /// Whether the user has set their transaction passcode (backend source of
  /// truth). Drives the passcode onboarding gate.
  final bool isPasscodeSet;
  final String role;
}

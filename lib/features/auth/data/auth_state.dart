part of 'auth_bloc.dart';

/// States produced by [AuthBloc].
sealed class AuthState {
  const AuthState();
}

final class AuthInitial extends AuthState {
  const AuthInitial();
}

final class AuthLoading extends AuthState {
  const AuthLoading();
}

final class AuthSuccess extends AuthState {
  const AuthSuccess();
}

/// Email OTP confirmed (`/auth/verify-email` succeeded). The account is fully
/// usable; a session may not exist yet (register flow) so callers continue the
/// onboarding gate from here.
final class AuthEmailVerified extends AuthState {
  const AuthEmailVerified({required this.email});
  final String email;
}

/// Login failed with 403 — the account's email has not been verified yet.
final class AuthEmailVerificationRequired extends AuthState {
  const AuthEmailVerificationRequired({required this.email});
  final String email;
}

/// The password was accepted but the account has a second factor enabled, which
/// this app cannot yet satisfy.
///
/// `POST /auth/login` answers **200** with `{mfaRequired, challengeId,
/// expiresIn}` instead of tokens, so without this state the missing token read
/// as `AuthFailure('Login failed. Please try again.')` — indistinguishable from
/// a wrong password. The challenge is single-use and expires in five minutes,
/// and the backend consumes it before checking the code, so there is nothing
/// to resume: signing in again with the password is the only way forward.
///
/// Surfaced rather than implemented on purpose. Completing the challenge needs
/// a 6-digit code screen and a call to `POST /auth/login/mfa`, which is a
/// separate piece of work.
final class AuthTwoFactorRequired extends AuthState {
  const AuthTwoFactorRequired({required this.email});
  final String email;
}

/// The caller must complete phone verification before entering the app.
final class AuthNeedsPhoneVerification extends AuthState {
  const AuthNeedsPhoneVerification({required this.phone});
  final String phone;
}

final class AuthFailure extends AuthState {
  const AuthFailure(this.message);
  final String message;
}

final class AuthNeedsVerification extends AuthState {
  const AuthNeedsVerification({
    required this.email,
    this.registrationToken,
    this.isResetFlow = false,
  });
  final String email;

  /// One-time token returned by `/auth/register`; consumed by
  /// `/auth/verify-email` together with the 4-digit OTP.
  final String? registrationToken;
  final bool isResetFlow;
}

final class AuthResetTokenReady extends AuthState {
  const AuthResetTokenReady({required this.email, required this.resetToken});
  final String email;
  final String resetToken;
}

final class AuthLoggedOut extends AuthState {
  const AuthLoggedOut();
}

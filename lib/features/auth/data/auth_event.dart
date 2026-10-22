part of 'auth_bloc.dart';

/// Events consumed by [AuthBloc].
sealed class AuthEvent {
  const AuthEvent();
}

final class AuthLoginRequested extends AuthEvent {
  const AuthLoginRequested({required this.email, required this.password});
  final String email;
  final String password;
}

final class AuthMfaLoginRequested extends AuthEvent {
  const AuthMfaLoginRequested({required this.challenge, required this.code});
  final AuthTwoFactorRequired challenge;
  final String code;
}

final class AuthRegisterRequested extends AuthEvent {
  const AuthRegisterRequested({
    required this.email,
    required this.password,
    required this.fullName,
  });
  final String email;
  final String password;
  final String fullName;
}

final class AuthVerifyEmailRequested extends AuthEvent {
  const AuthVerifyEmailRequested({
    required this.email,
    required this.token,
    required this.otp,
  });

  /// Email the code belongs to (used to continue the auto-login gate).
  final String email;

  /// One-time `registrationToken` returned by `/auth/register` or
  /// `/auth/resend-verification-otp`.
  final String token;
  final String otp;
}

final class AuthResendVerificationOtp extends AuthEvent {
  const AuthResendVerificationOtp({required this.email});
  final String email;
}

/// Saves the phone on the profile and dispatches a fresh phone OTP to it.
final class AuthUpdatePhoneRequested extends AuthEvent {
  const AuthUpdatePhoneRequested({required this.phone});
  final String phone;
}

/// Re-sends a phone OTP to the caller's saved phone number.
final class AuthResendPhoneOtp extends AuthEvent {
  const AuthResendPhoneOtp({required this.phone});
  final String phone;
}

/// Confirms the phone with the 4-digit code delivered by SMS.
final class AuthVerifyPhoneOtpRequested extends AuthEvent {
  const AuthVerifyPhoneOtpRequested({required this.phone, required this.otp});
  final String phone;
  final String otp;
}

final class AuthForgotPasswordRequested extends AuthEvent {
  const AuthForgotPasswordRequested({required this.email});
  final String email;
}

final class AuthVerifyResetOtpRequested extends AuthEvent {
  const AuthVerifyResetOtpRequested({required this.email, required this.otp});
  final String email;
  final String otp;
}

final class AuthResetPasswordRequested extends AuthEvent {
  const AuthResetPasswordRequested({
    required this.token,
    required this.newPassword,
  });

  /// One-time `resetToken` returned by `/auth/verify-reset-otp`.
  final String token;
  final String newPassword;
}

final class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}

final class AuthReset extends AuthEvent {
  const AuthReset();
}

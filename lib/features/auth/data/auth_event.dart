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
  const AuthVerifyEmailRequested({required this.token, required this.otp});

  /// One-time `registrationToken` returned by `/auth/register`.
  final String token;
  final String otp;
}

final class AuthResendVerificationOtp extends AuthEvent {
  const AuthResendVerificationOtp({required this.email});
  final String email;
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
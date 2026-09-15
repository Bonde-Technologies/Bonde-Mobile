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
  const AuthResetTokenReady({
    required this.email,
    required this.resetToken,
  });
  final String email;
  final String resetToken;
}

final class AuthLoggedOut extends AuthState {
  const AuthLoggedOut();
}
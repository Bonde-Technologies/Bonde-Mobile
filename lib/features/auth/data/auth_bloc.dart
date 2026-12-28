import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/endpoints.dart';
import '../../../core/errors/api_failure.dart';
import '../../../core/models/session_state.dart';
import '../../../core/network/api_client.dart';
import '../../../core/services/ui_feedback_service.dart';
import '../../../core/widgets/bonde_snackbar.dart';
import '../presentation/session_cubit.dart';

part 'auth_event.dart';
part 'auth_state.dart';

/// Handles all authentication flows (login, register, verify, forgot-password).
///
/// On a successful login/register, delegates session persistence to
/// [SessionCubit]. The bloc itself is request-scoped per flow.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({required this._api, required this._session, this._feedback})
    : super(const AuthInitial()) {
    on<AuthLoginRequested>(_onLogin);
    on<AuthMfaLoginRequested>(_onMfaLogin);
    on<AuthRegisterRequested>(_onRegister);
    on<AuthVerifyEmailRequested>(_onVerifyEmail);
    on<AuthResendVerificationOtp>(_onResendOtp);
    on<AuthUpdatePhoneRequested>(_onUpdatePhone);
    on<AuthResendPhoneOtp>(_onResendPhoneOtp);
    on<AuthVerifyPhoneOtpRequested>(_onVerifyPhoneOtp);
    on<AuthForgotPasswordRequested>(_onForgotPassword);
    on<AuthVerifyResetOtpRequested>(_onVerifyResetOtp);
    on<AuthResetPasswordRequested>(_onResetPassword);
    on<AuthLogoutRequested>(_onLogout);
    on<AuthReset>((_, emit) => emit(const AuthInitial()));
  }

  final ApiClient _api;
  final SessionCubit _session;
  final UiFeedbackService? _feedback;

  /// Whether a session is already live.
  ///
  /// The email gate routes an authenticated user onto the verification screen,
  /// where there are no stashed register credentials to replay. They must stay
  /// put and let the router advance once the profile refresh lands, rather than
  /// being handed back to login.
  bool get hasActiveSession => _session.state is SessionAuthenticated;

  // ---- login ----

  Future<void> _onLogin(
    AuthLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final response = await _api.post<dynamic>(
        Endpoints.authLogin,
        data: <String, dynamic>{
          'email': event.email,
          'password': event.password,
        },
      );
      final data = (response.data as Map<String, dynamic>?) ?? {};

      // A second factor turns the same 200 into a challenge response with no
      // tokens. Detect it explicitly, otherwise the missing accessToken below
      // reports it as a generic failure and the user retries a password that
      // was in fact correct.
      if (data['mfaRequired'] == true) {
        final challengeId = data['challengeId'] as String?;
        if (challengeId == null || challengeId.isEmpty) {
          emit(
            const AuthFailure(
              'Unable to start two-factor verification. Sign in again.',
            ),
          );
          return;
        }
        emit(
          AuthTwoFactorRequired(
            email: event.email,
            challengeId: challengeId,
            expiresAt: DateTime.now().add(
              Duration(seconds: (data['expiresIn'] as num?)?.toInt() ?? 300),
            ),
          ),
        );
        return;
      }

      await _completeLogin(data);
      // Signing in never requests phone verification. Only registration does
      // (via the email-verification handoff); afterwards an unverified phone is
      // nudged by the dashboard banner, not gated at the router.
      emit(const AuthSuccess());
    } on Exception catch (e) {
      if (e is ApiFailure && e.statusCode == 403) {
        emit(AuthEmailVerificationRequired(email: event.email));
        return;
      }
      final failure = e is ApiFailure ? e : ApiFailure.unknown(e);
      emit(AuthFailure(failure.message));
    }
  }

  Future<void> _completeLogin(Map<String, dynamic> data) async {
    final access =
        (data['accessToken'] ?? data['access_token'] ?? data['token'])
            as String?;
    final refresh = (data['refreshToken'] ?? data['refresh_token']) as String?;
    if (access == null ||
        access.isEmpty ||
        refresh == null ||
        refresh.isEmpty) {
      throw const FormatException('Login failed. Please sign in again.');
    }
    await _session.onAuthSuccess(
      accessToken: access,
      refreshToken: refresh,
      expiry: DateTime.now().add(
        Duration(seconds: (data['expiresIn'] as num?)?.toInt() ?? 900),
      ),
    );
  }

  Future<void> _onMfaLogin(
    AuthMfaLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    if (!DateTime.now().isBefore(event.challenge.expiresAt)) {
      emit(
        const AuthFailure(
          'Two-factor verification expired. Sign in again for a new code attempt.',
        ),
      );
      return;
    }
    try {
      final response = await _api.post<Map<String, dynamic>>(
        Endpoints.authLoginMfa,
        data: {
          'challengeId': event.challenge.challengeId,
          'code': event.code.trim(),
        },
      );
      await _completeLogin(response.data!);
      emit(const AuthSuccess());
    } on Exception catch (e) {
      final message = e is ApiFailure
          ? e.message
          : 'Unable to verify the code.';
      // The server consumes a challenge even when its code is rejected.
      emit(
        AuthFailure(
          '$message Sign in again to start a new verification attempt.',
        ),
      );
    }
  }

  // ---- register ----

  Future<void> _onRegister(
    AuthRegisterRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final response = await _api.post<dynamic>(
        Endpoints.authRegister,
        data: <String, dynamic>{
          'email': event.email,
          'password': event.password,
          'fullName': event.fullName,
        },
      );
      final data = response.data;
      final rawToken = data is Map ? data['registrationToken'] : null;
      final registrationToken = rawToken is String ? rawToken.trim() : null;
      if (registrationToken == null || registrationToken.isEmpty) {
        emit(
          const AuthFailure(
            'We could not start verification. Please try again.',
          ),
        );
        return;
      }
      _feedback?.showToast(
        'Verification OTP sent to your email',
        type: FeedbackType.info,
      );
      emit(
        AuthNeedsVerification(
          email: event.email,
          registrationToken: registrationToken,
        ),
      );
    } on Exception catch (e) {
      final failure = e is ApiFailure ? e : ApiFailure.unknown(e);
      emit(AuthFailure(failure.message));
    }
  }

  // ---- verify email ----

  Future<void> _onVerifyEmail(
    AuthVerifyEmailRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final response = await _api.post<dynamic>(
        Endpoints.authVerifyEmail,
        data: <String, dynamic>{'token': event.token, 'code': event.otp},
      );
      final data = response.data;
      if (data is! Map || data['verified'] != true) {
        emit(
          const AuthFailure(
            'Could not confirm email verification. Please try again.',
          ),
        );
        return;
      }
      // The email gate reads `isEmailVerified` off the session, and the verify
      // endpoint does not mutate the in-memory user. Without this the flag
      // stayed false and the router bounced the user straight back to
      // /verify-email, looping a verification that had actually succeeded.
      final hadSession = hasActiveSession;
      await _session.refreshProfileNow(failClosed: true);
      _feedback?.showToast(
        hadSession && !hasActiveSession
            ? 'Email verified. Please sign in again to continue.'
            : 'Email verified',
        type: FeedbackType.success,
      );
      emit(AuthEmailVerified(email: event.email));
    } on Exception catch (e) {
      final failure = e is ApiFailure ? e : ApiFailure.unknown(e);
      emit(AuthFailure(failure.message));
    }
  }

  // ---- resend verification OTP ----

  Future<void> _onResendOtp(
    AuthResendVerificationOtp event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final response = await _api.post<dynamic>(
        Endpoints.authResendVerificationOtp,
        data: <String, dynamic>{'email': event.email},
      );
      final data = response.data;
      final rawToken = data is Map ? data['registrationToken'] : null;
      final token = rawToken is String ? rawToken.trim() : null;
      if (token == null || token.isEmpty) {
        emit(
          const AuthFailure(
            'Could not prepare email verification. Please request a new code.',
          ),
        );
        return;
      }
      _feedback?.showToast(
        'If verification is needed, a new code has been sent.',
        type: FeedbackType.info,
      );
      emit(AuthNeedsVerification(email: event.email, registrationToken: token));
    } on Exception catch (e) {
      emit(
        AuthFailure(
          e is ApiFailure
              ? e.message
              : 'Unable to resend the verification code. Please try again.',
        ),
      );
    }
  }

  // ---- phone verification ----

  /// Confirms that the server accepted a phone-code request.
  Future<void> _requestPhoneCode(String phone) async {
    final response = await _api.post<dynamic>(
      Endpoints.otpSend,
      data: <String, dynamic>{'channel': 'PHONE', 'target': phone},
    );
    if (response.data is! Map || (response.data as Map)['status'] != 'sent') {
      throw const ApiFailure(
        kind: FailureKind.server,
        message:
            'We could not confirm that a verification code was sent. Please try again.',
      );
    }
  }

  Future<void> _onUpdatePhone(
    AuthUpdatePhoneRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    var phoneSaved = false;
    try {
      await _api.patch<dynamic>(
        Endpoints.profile,
        data: <String, dynamic>{'phone': event.phone},
      );
      phoneSaved = true;
      await _requestPhoneCode(event.phone);
      emit(AuthNeedsPhoneVerification(phone: event.phone));
    } on Exception catch (e) {
      final failure = e is ApiFailure ? e : ApiFailure.unknown(e);
      emit(
        AuthFailure(
          phoneSaved
              ? 'Your phone number is still unverified.\n${failure.message}\nTap Send Code to try again.'
              : failure.message,
        ),
      );
    }
  }

  /// Re-sends an SMS code to the saved phone number.
  Future<void> _onResendPhoneOtp(
    AuthResendPhoneOtp event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      await _requestPhoneCode(event.phone);
      _feedback?.showToast('OTP resent', type: FeedbackType.info);
      emit(AuthPhoneCodeSent(phone: event.phone));
    } on Exception catch (e) {
      final failure = e is ApiFailure ? e : ApiFailure.unknown(e);
      emit(AuthFailure(failure.message));
    }
  }

  /// Confirms the phone code, then refreshes the session's profile so the
  /// onboarding gate releases the user into the app.
  Future<void> _onVerifyPhoneOtp(
    AuthVerifyPhoneOtpRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final response = await _api.post<dynamic>(
        Endpoints.otpVerify,
        data: <String, dynamic>{
          'channel': 'PHONE',
          'target': event.phone,
          'code': event.otp,
        },
      );
      final data = response.data;
      if (data is! Map || data['verified'] != true) {
        emit(
          const AuthFailure(
            'Could not confirm phone verification. Please try again.',
          ),
        );
        return;
      }
      final hadSession = hasActiveSession;
      await _session.refreshProfileNow(failClosed: true);
      if (hadSession && !hasActiveSession) {
        _feedback?.showSnackBar(
          'Phone verified. Please sign in again to continue.',
          type: FeedbackType.info,
        );
      }
      emit(const AuthSuccess());
    } on Exception catch (e) {
      final failure = e is ApiFailure ? e : ApiFailure.unknown(e);
      emit(AuthFailure(failure.message));
    }
  }

  // ---- forgot password ----

  Future<void> _onForgotPassword(
    AuthForgotPasswordRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final response = await _api.post<dynamic>(
        Endpoints.authForgotPassword,
        data: <String, dynamic>{'email': event.email},
      );
      final data = response.data;
      if (data is! Map || data['status'] != 'sent') {
        emit(
          const AuthFailure(
            'We could not confirm that a reset code was sent. Please try again.',
          ),
        );
        return;
      }
      _feedback?.showToast(
        'If an account exists, a reset code has been sent.',
        type: FeedbackType.info,
      );
      emit(AuthNeedsVerification(email: event.email, isResetFlow: true));
    } on Exception catch (e) {
      final failure = e is ApiFailure ? e : ApiFailure.unknown(e);
      emit(AuthFailure(failure.message));
    }
  }

  // ---- verify reset OTP ----

  Future<void> _onVerifyResetOtp(
    AuthVerifyResetOtpRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final response = await _api.post<dynamic>(
        Endpoints.authVerifyResetOtp,
        data: <String, dynamic>{'email': event.email, 'code': event.otp},
      );
      final data = response.data;
      final rawToken = data is Map ? data['resetToken'] : null;
      final resetToken = rawToken is String ? rawToken.trim() : null;
      if (resetToken == null || resetToken.isEmpty) {
        emit(const AuthFailure('Could not verify the code. Please try again.'));
        return;
      }
      emit(AuthResetTokenReady(email: event.email, resetToken: resetToken));
    } on Exception catch (e) {
      final failure = e is ApiFailure ? e : ApiFailure.unknown(e);
      emit(AuthFailure(failure.message));
    }
  }

  // ---- reset password ----

  Future<void> _onResetPassword(
    AuthResetPasswordRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      await _api.patch<dynamic>(
        Endpoints.authResetPassword,
        data: <String, dynamic>{
          'token': event.token,
          'newPassword': event.newPassword,
        },
      );
      _feedback?.showToast(
        'Password reset. Please sign in.',
        type: FeedbackType.success,
      );
      emit(const AuthSuccess());
    } on Exception catch (e) {
      final failure = e is ApiFailure ? e : ApiFailure.unknown(e);
      emit(AuthFailure(failure.message));
    }
  }

  // ---- logout ----

  Future<void> _onLogout(AuthLogoutRequested _, Emitter<AuthState> emit) async {
    await _session.logout();
    emit(const AuthLoggedOut());
  }
}

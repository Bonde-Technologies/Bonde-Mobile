import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_globals.dart';
import '../../../core/di/di.dart';
import '../../../core/network/api_client.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/services/ui_feedback_service.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/bonde_snackbar.dart';
import '../data/auth_bloc.dart';
import 'session_cubit.dart';
import 'widgets/auth_entry_widgets.dart';
import 'widgets/recovery_widgets.dart';
import 'widgets/two_factor_prompt.dart';
import 'widgets/verification_widgets.dart';

/// Email-OTP verification screen. Reached from two entry points:
///
/// 1. **Register flow** — the one-time `registrationToken` from `/auth/register`
///    is passed through the route; submitting the code calls
///    [AuthVerifyEmailRequested] and, on success, auto-logs the user in with the
///    credentials held in `AppGlobals.pendingAutoLogin`.
/// 2. **Login 403 (email not verified)** — no token is available, so on first
///    build the screen re-requests the OTP via [AuthResendVerificationOtp]
///    (which the backend answers with a fresh one-time token) and stores it.
///
/// After verification the post-login onboarding gate takes over: phone
/// verification if the account has no verified phone, otherwise home.
class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({
    super.key,
    required this.email,
    this.registrationToken,
    this.bloc,
    this.clock,
  });

  /// Email the code was sent to.
  final String email;

  /// One-time token from `/auth/register`. When null/empty the screen requests
  /// it (and a fresh OTP) via the resend endpoint on first build.
  final String? registrationToken;

  /// Optional pre-built [AuthBloc]; defaults to a fresh one wired from the
  /// service locator + [SessionCubit]. Injected in tests.
  final AuthBloc? bloc;
  final DateTime Function()? clock;

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  final List<TextEditingController> _controllers = List.generate(
    4,
    (_) => TextEditingController(),
  );
  final List<FocusNode> _focusNodes = List.generate(4, (_) => FocusNode());

  late final AuthBloc _bloc;
  late final bool _ownsBloc;

  String? _registrationToken;
  bool _submitting = false;
  bool _sending = false, _emailVerified = false, _leaving = false;
  String? _error;
  late final VerificationCountdown _countdown;

  /// True while the auto-login that follows a registration is still in flight.
  /// Only that path is obliged to continue into phone verification.
  bool _registrationHandoff = false;

  bool get _emailValid =>
      widget.email.trim().runes.length <= 254 &&
      Validators.email(widget.email.trim()) == null;
  bool get _hasToken => _registrationToken?.isNotEmpty ?? false;
  bool get _busy => _submitting || _sending || _leaving;
  bool get _canSubmit =>
      _emailValid &&
      _hasToken &&
      !_emailVerified &&
      _controllers.every((c) => RegExp(r'^\d$').hasMatch(c.text));
  void _clockUpdated() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _ownsBloc = widget.bloc == null;
    _bloc =
        widget.bloc ??
        AuthBloc(
          api: getIt<ApiClient>(),
          session: context.read<SessionCubit>(),
          feedback: getIt<UiFeedbackService>(),
        );
    _registrationToken = widget.registrationToken?.trim();
    _countdown = VerificationCountdown(clock: widget.clock, ready: !_hasToken)
      ..addListener(_clockUpdated);
    if (!_hasToken && _emailValid) {
      _sending = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _bloc.add(AuthResendVerificationOtp(email: widget.email.trim()));
        }
      });
    }
  }

  @override
  void dispose() {
    _countdown.removeListener(_clockUpdated);
    _countdown.dispose();
    for (final controller in _controllers) {
      controller.dispose();
    }
    for (final node in _focusNodes) {
      node.dispose();
    }
    if (_ownsBloc) _bloc.close();
    super.dispose();
  }

  void _submit() {
    final token = _registrationToken;
    if (!_canSubmit || _busy || token == null || token.isEmpty) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _submitting = true;
      _error = null;
    });
    _bloc.add(
      AuthVerifyEmailRequested(
        email: widget.email.trim(),
        token: token,
        otp: _controllers.map((c) => c.text).join(),
      ),
    );
  }

  void _resend() {
    _countdown.refresh();
    if (_busy ||
        !_emailValid ||
        _emailVerified ||
        (_hasToken && !_countdown.ready)) {
      return;
    }
    setState(() {
      _sending = true;
      _registrationToken = null;
      _error = null;
    });
    _countdown.allowRetry();
    _bloc.add(AuthResendVerificationOtp(email: widget.email.trim()));
  }

  /// Verified → resume whichever flow brought us here.
  ///
  /// 1. **Register** stashed credentials for this email: auto-log in.
  /// 2. **Email gate** — the router drove an already-authenticated user here
  ///    because `isEmailVerified` was false. [AuthBloc] has just refreshed the
  ///    profile, so the flag is correct now and the router advances to the next
  ///    outstanding step on its own. Navigating anywhere would re-enter this
  ///    screen, and `context.go('/login')` would bounce straight back off the
  ///    auth gate, so this branch deliberately stays put.
  /// 3. **Login 403**: no credentials and no session, so hand back to login.
  void _continueAfterVerified() {
    if (_emailVerified) return;
    _emailVerified = true;
    final pending = AppGlobals.pendingAutoLogin;
    if (pending != null &&
        pending.email.trim().toLowerCase() ==
            widget.email.trim().toLowerCase()) {
      AppGlobals.pendingAutoLogin = null;
      // This sign-in is the tail of a *registration*, so it still owes phone
      // verification. A plain login does not — see [AuthBloc._onLogin] — so the
      // handoff has to be what carries that intent across the auto-login.
      _registrationHandoff = true;
      _bloc.add(
        AuthLoginRequested(email: pending.email, password: pending.password),
      );
      return;
    }

    if (_bloc.hasActiveSession) {
      if (mounted) setState(() => _submitting = false);
      return;
    }

    AppGlobals.pendingAutoLogin = null;
    context.go(AppRoutes.login);
  }

  Future<void> _requestSecondFactor(AuthTwoFactorRequired challenge) async {
    final code = await showTwoFactorPrompt(context);
    if (!mounted) return;
    if (code == null) {
      setState(() => _submitting = false);
      _leave();
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    _bloc.add(AuthMfaLoginRequested(challenge: challenge, code: code));
  }

  void _leave() {
    if (_submitting || _leaving) return;
    AppGlobals.pendingAutoLogin = null;
    if (_bloc.hasActiveSession) {
      setState(() => _leaving = true);
      _bloc.add(const AuthLogoutRequested());
    } else {
      context.go(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) => BlocListener<AuthBloc, AuthState>(
    bloc: _bloc,
    listenWhen: (previous, current) =>
        previous.runtimeType != current.runtimeType,
    listener: (context, state) {
      if (_leaving && state is! AuthLoggedOut && state is! AuthFailure) return;
      switch (state) {
        case AuthFailure():
          if (!mounted) return;
          final wasSending = _sending;
          final wasLeaving = _leaving;
          setState(() {
            _submitting = false;
            _sending = false;
            _leaving = false;
            _error = state.message;
          });
          if (wasSending) _countdown.allowRetry();
          if (_emailVerified) {
            getIt<UiFeedbackService>().showSnackBar(
              state.message,
              type: FeedbackType.error,
            );
          }
          // Verification has already consumed this code. A failed automatic
          // sign-in must resume at Login instead of reusing a spent code.
          if (_emailVerified && !wasLeaving) _leave();
        case AuthNeedsVerification():
          if (state.isResetFlow ||
              state.email.trim().toLowerCase() !=
                  widget.email.trim().toLowerCase()) {
            return;
          }
          final token = state.registrationToken?.trim();
          setState(() {
            _sending = false;
            _registrationToken = token;
            _error = token == null || token.isEmpty
                ? 'Could not prepare email verification. Please request a new code.'
                : null;
          });
          if (_hasToken) {
            for (final c in _controllers) {
              c.clear();
            }
            _countdown.restart();
          } else {
            _countdown.allowRetry();
          }
        case AuthLoggedOut():
          if (mounted) context.go(AppRoutes.login);
        case AuthTwoFactorRequired():
          if (!mounted) return;
          unawaited(_requestSecondFactor(state));
        case AuthEmailVerified():
          _continueAfterVerified();
        case AuthNeedsPhoneVerification():
          if (!mounted) return;
          setState(() => _submitting = false);
          context.go(AppRoutes.phoneVerification);
        case AuthSuccess():
          if (!mounted) return;
          setState(() => _submitting = false);
          // Registration still asks for a phone; a normal sign-in goes home and
          // is nudged by the dashboard banner instead.
          context.go(
            _registrationHandoff ? AppRoutes.phoneVerification : AppRoutes.home,
          );
        default:
          break;
      }
    },
    child: RecoveryBackScope(
      onBack: _leave,
      child: VerificationPage(
        title: 'Verify Your Email',
        icon: 'assets/icons/verification/email.png',
        subtitle: Text.rich(
          TextSpan(
            style: verificationBody,
            children: [
              const TextSpan(text: 'We sent a 4-digit verification code to\n'),
              TextSpan(
                text: widget.email.trim(),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          textAlign: TextAlign.center,
        ),
        children: [
          VerificationCodeFields(
            controllers: _controllers,
            focusNodes: _focusNodes,
            enabled: !_busy && _hasToken && _emailValid && !_emailVerified,
            onChanged: () => setState(() {}),
            onSubmitted: _submit,
          ),
          if (!_emailValid)
            const VerificationFeedback(
              'Enter a valid email to verify your account.',
            ),
          if (_error != null) VerificationFeedback(_error!),
          const SizedBox(height: 32),
          AuthEntryButton(
            label: 'Verify',
            onPressed: _canSubmit && !_busy ? _submit : null,
            isLoading: _submitting,
          ),
          const SizedBox(height: 20),
          VerificationResend(
            countdown: _countdown,
            onPressed: _resend,
            sending: _sending,
            enabled:
                !_submitting && !_leaving && _emailValid && !_emailVerified,
            requestCode: !_hasToken,
          ),
          VerificationAction(
            label: _bloc.hasActiveSession ? 'Sign out' : 'Back to Login',
            onPressed: _submitting || _leaving ? null : _leave,
          ),
        ],
      ),
    ),
  );
}

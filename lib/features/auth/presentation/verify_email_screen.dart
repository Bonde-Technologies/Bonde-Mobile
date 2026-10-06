import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_globals.dart';
import '../../../core/di/di.dart';
import '../../../core/network/api_client.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/services/ui_feedback_service.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/bonde_button.dart';
import '../../../core/widgets/bonde_otp_fields.dart';
import '../../../core/widgets/bonde_scaffold.dart';
import '../../../core/widgets/bonde_screen_background.dart';
import '../../../core/widgets/bonde_snackbar.dart';
import '../data/auth_bloc.dart';
import 'session_cubit.dart';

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
  });

  /// Email the code was sent to.
  final String email;

  /// One-time token from `/auth/register`. When null/empty the screen requests
  /// it (and a fresh OTP) via the resend endpoint on first build.
  final String? registrationToken;

  /// Optional pre-built [AuthBloc]; defaults to a fresh one wired from the
  /// service locator + [SessionCubit]. Injected in tests.
  final AuthBloc? bloc;

  static const int _secondsPerResend = 59;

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

  /// True while the auto-login that follows a registration is still in flight.
  /// Only that path is obliged to continue into phone verification.
  bool _registrationHandoff = false;
  int _secondsRemaining = VerifyEmailScreen._secondsPerResend;
  Timer? _timer;

  bool get _canSubmit => _controllers.every((c) => c.text.isNotEmpty);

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
    _registrationToken = widget.registrationToken;
    if (_registrationToken == null || _registrationToken!.isEmpty) {
      _bloc.add(AuthResendVerificationOtp(email: widget.email));
    }
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final controller in _controllers) {
      controller.dispose();
    }
    for (final node in _focusNodes) {
      node.dispose();
    }
    if (_ownsBloc) _bloc.close();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() {
      _secondsRemaining = VerifyEmailScreen._secondsPerResend;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining > 0) {
        setState(() => _secondsRemaining--);
      } else {
        timer.cancel();
      }
    });
  }

  void _submit() {
    final token = _registrationToken;
    if (!_canSubmit || _submitting || token == null || token.isEmpty) return;
    setState(() => _submitting = true);
    _bloc.add(
      AuthVerifyEmailRequested(
        email: widget.email,
        token: token,
        otp: _controllers.map((c) => c.text).join(),
      ),
    );
  }

  void _resend() {
    _startTimer();
    _bloc.add(AuthResendVerificationOtp(email: widget.email));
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
    final pending = AppGlobals.pendingAutoLogin;
    if (pending != null && pending.email == widget.email) {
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

    context.go(AppRoutes.login);
  }

  Widget _buildResend(BuildContext context) {
    final bool canResend = _secondsRemaining == 0;

    final Widget child = canResend
        ? Text(
            'Resend code',
            style: TextStyle(
              color: Brand.primary,
              fontSize: context.dsSp(14),
              fontWeight: FontWeight.bold,
            ),
          )
        : RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: TextStyle(
                color: Colors.white70,
                fontSize: context.dsSp(14),
              ),
              children: [
                const TextSpan(text: 'Resend code in '),
                TextSpan(
                  text: '0:${_secondsRemaining.toString().padLeft(2, '0')}',
                  style: const TextStyle(
                    color: Brand.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          );

    return GestureDetector(onTap: canResend ? _resend : null, child: child);
  }

  @override
  Widget build(BuildContext context) => BlocListener<AuthBloc, AuthState>(
    bloc: _bloc,
    listenWhen: (previous, current) =>
        previous.runtimeType != current.runtimeType,
    listener: (context, state) {
      switch (state) {
        case AuthFailure():
          if (!mounted) return;
          setState(() => _submitting = false);
          getIt<UiFeedbackService>().showSnackBar(
            state.message,
            type: FeedbackType.error,
          );
        case AuthNeedsVerification():
          if (state.registrationToken != null &&
              state.registrationToken!.isNotEmpty) {
            setState(() => _registrationToken = state.registrationToken);
          }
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
    child: BondeScaffold(
      showBack: false,
      background: const BondeBlurBackground(),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: context.dsW(24),
          vertical: context.dsH(36),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: context.dsH(64)),
            // Mail badge header
            Center(
              child: Container(
                width: context.dsW(72),
                height: context.dsW(72),
                decoration: BoxDecoration(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(context.dsR(20)),
                ),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    child: Image.asset(
                      'assets/icons/verification/email.png',
                      width: context.dsW(48),
                      height: context.dsW(48),
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(height: context.dsH(32)),
            // Title & subtitle
            Center(
              child: Text(
                'Verify Your Email',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: context.dsSp(32),
                ),
              ),
            ),
            SizedBox(height: context.dsH(12)),
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(
                    style: TextStyle(
                      color: Colors.white60,
                      fontSize: context.dsSp(14),
                      height: 1.4,
                    ),
                    children: [
                      const TextSpan(
                        text: 'We sent a 4-digit verification code to\n',
                      ),
                      TextSpan(
                        text: widget.email,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SizedBox(height: context.dsH(36)),
            BondeOtpFields(
              controllers: _controllers,
              focusNodes: _focusNodes,
              onChanged: (_, _) => setState(() {}),
              onSubmittedLast: () => _submit(),
            ),
            SizedBox(height: context.dsH(36)),
            BondeButton.primary(
              onPressed: (_submitting || !_canSubmit) ? null : _submit,
              label: 'Verify',
              isLoading: _submitting,
            ),
            SizedBox(height: context.dsH(24)),
            Center(child: _buildResend(context)),
            SizedBox(height: context.dsH(24)),
          ],
        ),
      ),
    ),
  );
}

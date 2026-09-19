import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/di.dart';
import '../../../core/network/api_client.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/services/ui_feedback_service.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/bonde_button.dart';
import '../../../core/widgets/bonde_scaffold.dart';
import '../../../core/widgets/bonde_screen_background.dart';
import '../../../core/widgets/bonde_snackbar.dart';
import '../data/auth_bloc.dart';
import 'session_cubit.dart';

/// Forgot-password OTP verification screen (second step of the reset flow):
/// collects the 4-digit code emailed to [email] and submits an
/// [AuthVerifyResetOtpRequested] through [AuthBloc].
///
/// On success the bloc emits [AuthResetTokenReady] and the user is routed to
/// `/reset-password/:resetToken` with the one-time ticket. While the countdown
/// runs, "Resend code" is disabled; once it reaches zero, tapping it re-sends
/// a fresh code (via [AuthForgotPasswordRequested], which the backend treats
/// as the reset resend) and restarts the countdown.
class ForgotPasswordOtpScreen extends StatefulWidget {
  const ForgotPasswordOtpScreen({super.key, required this.email, this.bloc});

  /// Email the code was sent to (passed from the forgot-password screen).
  final String email;

  /// Optional pre-built [AuthBloc]; defaults to a fresh one wired from the
  /// service locator + [SessionCubit]. Injected in tests.
  final AuthBloc? bloc;

  static const int _secondsPerResend = 59;

  @override
  State<ForgotPasswordOtpScreen> createState() =>
      _ForgotPasswordOtpScreenState();
}

class _ForgotPasswordOtpScreenState extends State<ForgotPasswordOtpScreen> {
  static const Color _otpFill = Color(0xFF221E1F);

  final List<TextEditingController> _controllers = List.generate(
    4,
    (_) => TextEditingController(),
  );
  final List<FocusNode> _focusNodes = List.generate(4, (_) => FocusNode());

  late final AuthBloc _bloc;
  late final bool _ownsBloc;

  bool _submitting = false;
  int _secondsRemaining = ForgotPasswordOtpScreen._secondsPerResend;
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
      _secondsRemaining = ForgotPasswordOtpScreen._secondsPerResend;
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
    if (!_canSubmit || _submitting) return;
    setState(() => _submitting = true);
    _bloc.add(
      AuthVerifyResetOtpRequested(
        email: widget.email,
        otp: _controllers.map((c) => c.text).join(),
      ),
    );
  }

  void _resend() {
    _startTimer();
    _bloc.add(AuthForgotPasswordRequested(email: widget.email));
  }

  Widget _buildOtpField(BuildContext context, int index) {
    final bool isFilled = _controllers[index].text.isNotEmpty;

    return Container(
      width: context.dsW(64),
      height: context.dsW(64),
      margin: EdgeInsets.symmetric(horizontal: context.dsW(6)),
      decoration: BoxDecoration(
        color: _otpFill.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(context.dsR(20)),
        border: Border.all(
          color: isFilled
              ? Brand.primary
              : Colors.white.withValues(alpha: 0.08),
          width: isFilled ? 1.5 : 1.0,
        ),
      ),
      child: Center(
        child: TextField(
          controller: _controllers[index],
          focusNode: _focusNodes[index],
          textAlign: TextAlign.center,
          keyboardType: TextInputType.number,
          inputFormatters: <TextInputFormatter>[
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(1),
          ],
          style: TextStyle(
            color: Colors.white,
            fontSize: context.dsSp(26),
            fontWeight: FontWeight.bold,
          ),
          decoration: const InputDecoration(
            isCollapsed: true,
            filled: false,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            disabledBorder: InputBorder.none,
            contentPadding: EdgeInsets.zero,
          ),
          textInputAction: index == 3
              ? TextInputAction.done
              : TextInputAction.next,
          onChanged: (value) {
            setState(() {});
            if (value.isNotEmpty && index < 3) {
              _focusNodes[index + 1].requestFocus();
            } else if (value.isEmpty && index > 0) {
              _focusNodes[index - 1].requestFocus();
            }
          },
          onSubmitted: index == 3 ? (_) => _submit() : null,
        ),
      ),
    );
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
        case AuthResetTokenReady():
          if (!mounted) return;
          setState(() => _submitting = false);
          if (state.resetToken.isEmpty) {
            getIt<UiFeedbackService>().showSnackBar(
              'Could not verify the code. Please try again.',
              type: FeedbackType.error,
            );
            return;
          }
          context.go(
            '${AppRoutes.resetPassword}/${Uri.encodeComponent(state.resetToken)}',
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
            // Brand logo
            Center(
              child: Image.asset(
                'assets/logo/logo.png',
                width: context.dsW(120),
              ),
            ),
            SizedBox(height: context.dsH(36)),
            // Title
            Center(
              child: Text(
                'Enter Code',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: context.dsSp(32),
                ),
              ),
            ),
            SizedBox(height: context.dsH(12)),
            // Subtitle w/ recipient email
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
                        text: 'Enter the 4-digit code we sent to\n',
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
            // OTP boxes
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                4,
                (index) => _buildOtpField(context, index),
              ),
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

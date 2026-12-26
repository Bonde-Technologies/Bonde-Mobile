import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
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

/// Verifies a reset code. Resend and verification share a busy guard, and a
/// resend cooldown starts only after confirmed success. No session is created.
class ForgotPasswordOtpScreen extends StatefulWidget {
  const ForgotPasswordOtpScreen({
    super.key,
    required this.email,
    this.bloc,
    this.clock,
  });
  final String email;
  final AuthBloc? bloc;

  /// Wall clock injection for lifecycle/countdown tests.
  final DateTime Function()? clock;
  @override
  State<ForgotPasswordOtpScreen> createState() =>
      _ForgotPasswordOtpScreenState();
}

class _ForgotPasswordOtpScreenState extends State<ForgotPasswordOtpScreen>
    with WidgetsBindingObserver {
  final _controllers = List.generate(4, (_) => TextEditingController());
  final _focusNodes = List.generate(4, (_) => FocusNode());
  late final AuthBloc _bloc;
  late final bool _ownsBloc;
  bool _submitting = false, _resending = false;
  int _remaining = 59;
  late DateTime _deadline;
  Timer? _timer;
  DateTime get _now => (widget.clock ?? DateTime.now)();
  bool get _busy => _submitting || _resending;
  bool get _emailValid =>
      widget.email.trim().runes.length <= 254 &&
      Validators.email(widget.email.trim()) == null;
  bool get _canSubmit =>
      _emailValid &&
      _controllers.every((c) => RegExp(r'^\d$').hasMatch(c.text));
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ownsBloc = widget.bloc == null;
    _bloc =
        widget.bloc ??
        AuthBloc(
          api: getIt<ApiClient>(),
          session: context.read<SessionCubit>(),
          feedback: getIt<UiFeedbackService>(),
        );
    _restartCountdown();
  }

  void _restartCountdown() {
    _timer?.cancel();
    _remaining = 59;
    _deadline = _now.add(const Duration(seconds: 59));
    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _updateCountdown(),
    );
  }

  void _updateCountdown() {
    final remaining = (_deadline.difference(_now).inMilliseconds / 1000)
        .ceil()
        .clamp(0, 59);
    if (mounted && remaining != _remaining) {
      setState(() => _remaining = remaining);
    }
    if (remaining == 0) _timer?.cancel();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _updateCountdown();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final n in _focusNodes) {
      n.dispose();
    }
    if (_ownsBloc) _bloc.close();
    super.dispose();
  }

  void _submit() {
    if (_busy || !_canSubmit) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _submitting = true);
    _bloc.add(
      AuthVerifyResetOtpRequested(
        email: widget.email.trim(),
        otp: _controllers.map((c) => c.text).join(),
      ),
    );
  }

  void _resend() {
    _updateCountdown();
    if (_busy || _remaining > 0 || !_emailValid) return;
    setState(() => _resending = true);
    _bloc.add(AuthForgotPasswordRequested(email: widget.email.trim()));
  }

  void _changeEmail() => context.go(
    '${AppRoutes.forgotPassword}?email=${Uri.encodeQueryComponent(widget.email.trim())}',
  );
  @override
  Widget build(BuildContext context) => BlocListener<AuthBloc, AuthState>(
    bloc: _bloc,
    listener: (context, state) {
      if (!mounted) return;
      switch (state) {
        case AuthFailure():
          setState(() {
            _submitting = false;
            _resending = false;
          });
          getIt<UiFeedbackService>().showSnackBar(
            state.message,
            type: FeedbackType.error,
          );
        case AuthNeedsVerification():
          if (!_resending || !state.isResetFlow) return;
          setState(() {
            _resending = false;
            for (final c in _controllers) {
              c.clear();
            }
            _restartCountdown();
          });
        case AuthResetTokenReady():
          setState(() => _submitting = false);
          final token = state.resetToken.trim();
          if (token.isEmpty) {
            getIt<UiFeedbackService>().showSnackBar(
              'Could not verify the code. Please try again.',
              type: FeedbackType.error,
            );
            return;
          }
          context.go(
            '${AppRoutes.resetPassword}/${Uri.encodeComponent(token)}',
          );
        default:
          break;
      }
    },
    child: RecoveryBackScope(
      onBack: _changeEmail,
      child: AuthEntryPage(
        title: 'Enter Code',
        subtitle: '',
        subtitleWidget: RecoverySubtitle(
          '',
          child: Text.rich(
            TextSpan(
              style: const TextStyle(
                fontFamily: 'Geist',
                fontSize: 14,
                height: 18 / 14,
                color: authEntryMuted,
                fontWeight: FontWeight.w400,
              ),
              children: [
                const TextSpan(text: 'Enter the 4-digit code we sent to\n'),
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
        ),
        children: [
          if (!_emailValid)
            const Padding(
              padding: EdgeInsets.only(bottom: 16),
              child: Text(
                'Enter a valid email to request a code.',
                style: TextStyle(
                  fontFamily: 'Geist',
                  color: Color(0xFFE53935),
                  fontSize: 14,
                ),
              ),
            ),
          RecoveryOtpFields(
            controllers: _controllers,
            focusNodes: _focusNodes,
            onChanged: () => setState(() {}),
            onSubmitted: _submit,
            enabled: !_busy && _emailValid,
          ),
          const SizedBox(height: 32),
          AuthEntryButton(
            label: 'Verify',
            onPressed: _canSubmit && !_busy ? _submit : null,
            isLoading: _submitting,
          ),
          const SizedBox(height: 20),
          Center(
            child: TextButton(
              onPressed: _remaining == 0 && !_busy && _emailValid
                  ? _resend
                  : null,
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 44),
                padding: EdgeInsets.zero,
                alignment: Alignment.topCenter,
                foregroundColor: authEntryOrange,
                textStyle: const TextStyle(
                  fontFamily: 'Geist',
                  fontSize: 14,
                  height: 18 / 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: _resending
                  ? const Text('Sending code…')
                  : _remaining == 0
                  ? const Text('Resend code')
                  : Text.rich(
                      TextSpan(
                        style: const TextStyle(
                          fontFamily: 'Geist',
                          fontSize: 14,
                          height: 18 / 14,
                          color: authEntryMuted,
                          fontWeight: FontWeight.w400,
                        ),
                        children: [
                          const TextSpan(text: 'Resend code in '),
                          TextSpan(
                            text: '0:${_remaining.toString().padLeft(2, '0')}',
                            style: const TextStyle(
                              color: authEntryOrange,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                    ),
            ),
          ),
          AuthEntryFooter(
            prompt: 'Wrong email? ',
            action: 'Change email',
            onTap: _changeEmail,
          ),
        ],
      ),
    ),
  );
}

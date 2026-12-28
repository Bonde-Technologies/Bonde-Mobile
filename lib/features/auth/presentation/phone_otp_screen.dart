import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../core/di/di.dart';
import '../../../core/network/api_client.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/services/ui_feedback_service.dart';
import '../../../core/utils/validators.dart';
import '../data/auth_bloc.dart';
import 'session_cubit.dart';
import 'widgets/auth_entry_widgets.dart';
import 'widgets/recovery_widgets.dart';
import 'widgets/verification_widgets.dart';

/// Keeps the existing six-digit SMS contract, with confirmed resend feedback
/// and an explicit way to correct the recipient without marking it verified.
class PhoneOtpScreen extends StatefulWidget {
  const PhoneOtpScreen({super.key, required this.phone, this.bloc, this.clock});
  final String phone;
  final AuthBloc? bloc;
  final DateTime Function()? clock;
  @override
  State<PhoneOtpScreen> createState() => _PhoneOtpScreenState();
}

class _PhoneOtpScreenState extends State<PhoneOtpScreen> {
  final _controllers = List.generate(6, (_) => TextEditingController());
  final _focusNodes = List.generate(6, (_) => FocusNode());
  late final AuthBloc _bloc;
  late final bool _ownsBloc;
  late final VerificationCountdown _countdown;
  bool _submitting = false, _resending = false;
  String? _error;
  String get _phone => normalizeVerificationPhone(widget.phone);
  bool get _phoneValid => Validators.phone(_phone) == null;
  bool get _busy => _submitting || _resending;
  bool get _canSubmit =>
      _phoneValid &&
      _controllers.every((c) => RegExp(r'^\d$').hasMatch(c.text));
  String get _maskedPhone {
    if (!_phoneValid) return 'your phone number';
    final digits = _phone.substring(1);
    return '+${digits.substring(0, 4)} ${List.filled(digits.length - 6, '•').join()} ${digits.substring(digits.length - 2)}';
  }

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
    _countdown = VerificationCountdown(clock: widget.clock)
      ..addListener(_clockUpdated);
  }

  @override
  void dispose() {
    _countdown.removeListener(_clockUpdated);
    _countdown.dispose();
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
    setState(() {
      _submitting = true;
      _error = null;
    });
    _bloc.add(
      AuthVerifyPhoneOtpRequested(
        phone: _phone,
        otp: _controllers.map((c) => c.text).join(),
      ),
    );
  }

  void _resend() {
    _countdown.refresh();
    if (_busy || !_countdown.ready || !_phoneValid) return;
    setState(() {
      _resending = true;
      _error = null;
    });
    _bloc.add(AuthResendPhoneOtp(phone: _phone));
  }

  void _changePhone() {
    if (_busy) return;
    context.go(
      '${AppRoutes.phoneVerification}?phone=${Uri.encodeQueryComponent(_phone)}',
    );
  }

  @override
  Widget build(BuildContext context) => BlocListener<AuthBloc, AuthState>(
    bloc: _bloc,
    listener: (context, state) {
      if (!mounted) return;
      switch (state) {
        case AuthFailure():
          final wasResending = _resending;
          setState(() {
            _submitting = false;
            _resending = false;
            _error = state.message;
          });
          if (wasResending) _countdown.allowRetry();
        case AuthPhoneCodeSent():
          if (normalizeVerificationPhone(state.phone) != _phone) return;
          setState(() => _resending = false);
          for (final c in _controllers) {
            c.clear();
          }
          _countdown.restart();
        case AuthSuccess():
          setState(() => _submitting = false);
          context.go(AppRoutes.home);
        default:
          break;
      }
    },
    child: RecoveryBackScope(
      onBack: _changePhone,
      child: VerificationPage(
        title: 'Verify Your Phone',
        icon: 'assets/icons/verification/phone.png',
        subtitle: Text.rich(
          TextSpan(
            style: verificationBody,
            children: [
              const TextSpan(text: 'Enter the 6-digit code we sent to\n'),
              TextSpan(
                text: _maskedPhone,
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
            enabled: !_busy && _phoneValid,
            onChanged: () => setState(() {}),
            onSubmitted: _submit,
          ),
          if (!_phoneValid)
            const VerificationFeedback(
              'Enter a valid phone number to receive a code.',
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
            sending: _resending,
            enabled: !_submitting && _phoneValid,
          ),
          VerificationAction(
            label: 'Change phone number',
            onPressed: _busy ? null : _changePhone,
          ),
        ],
      ),
    ),
  );
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/core/widgets/bonde_otp_fields.dart';
import 'package:bonde/core/widgets/bonde_resend_countdown.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:bonde/core/widgets/bonde_screen_background.dart';
import 'package:bonde/core/widgets/bonde_snackbar.dart';
import 'package:bonde/features/auth/data/auth_bloc.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';

/// Phone-OTP screen: collects the 6-digit SMS code sent to [phone] and submits
/// it through [AuthVerifyPhoneOtpRequested]. On success the session profile is
/// refreshed (so the onboarding gate releases) and the user lands on home.
class PhoneOtpScreen extends StatefulWidget {
  const PhoneOtpScreen({super.key, required this.phone, this.bloc});

  /// Phone number the code was sent to (passed from the phone-verification
  /// screen).
  final String phone;

  /// Optional pre-built [AuthBloc]; defaults to a fresh one wired from the
  /// service locator + [SessionCubit]. Injected in tests.
  final AuthBloc? bloc;

  @override
  State<PhoneOtpScreen> createState() => _PhoneOtpScreenState();
}

class _PhoneOtpScreenState extends State<PhoneOtpScreen> {
  final List<TextEditingController> _controllers = List.generate(
    6,
    (_) => TextEditingController(),
  );
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());

  late final AuthBloc _bloc;
  late final bool _ownsBloc;

  bool _submitting = false;

  bool get _canSubmit => _controllers.every((c) => c.text.isNotEmpty);

  String get _maskedPhone {
    final String digits = widget.phone.replaceAll(RegExp(r'\D'), '');
    if (digits.length <= 6) return widget.phone;

    final String prefix = widget.phone.startsWith('+') ? '+' : '';
    final int hiddenLength = digits.length - 6;
    final String hiddenDigits = List.filled(hiddenLength, '•').join();
    return '$prefix${digits.substring(0, 4)}$hiddenDigits${digits.substring(digits.length - 2)}';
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
  }

  @override
  void dispose() {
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
    if (!_canSubmit || _submitting) return;
    setState(() => _submitting = true);
    _bloc.add(
      AuthVerifyPhoneOtpRequested(
        phone: widget.phone,
        otp: _controllers.map((c) => c.text).join(),
      ),
    );
  }

  void _resend() {
    _bloc.add(AuthResendPhoneOtp(phone: widget.phone));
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
        case AuthSuccess():
          if (!mounted) return;
          setState(() => _submitting = false);
          context.go(AppRoutes.home);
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
            // Phone badge header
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
                    padding: EdgeInsets.all(context.dsW(12)),
                    child: Image.asset(
                      'assets/icons/verification/phone.png',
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
                'Enter Code',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: context.dsSp(32),
                ),
              ),
            ),
            SizedBox(height: context.dsH(12)),
            Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: context.dsW(16)),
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
                        text: 'Enter the 6-digit code we sent to\n',
                      ),
                      TextSpan(
                        text: _maskedPhone,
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
            Center(child: BondeResendCountdown(onResend: _resend)),
            SizedBox(height: context.dsH(24)),
          ],
        ),
      ),
    ),
  );
}

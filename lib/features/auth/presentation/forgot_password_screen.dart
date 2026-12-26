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

/// Forgot-password screen (first step of the reset flow): collects the user's
/// email and submits an [AuthForgotPasswordRequested] through [AuthBloc].
///
/// On success the backend emails a 4-digit OTP and the bloc emits
/// [AuthNeedsVerification] (with `isResetFlow`), routing the email on to the
/// forgot-password OTP verification screen at `/verify-reset-otp/:email`.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.bloc, this.initialEmail});

  /// Optional pre-built [AuthBloc]; defaults to a fresh one wired from the
  /// service locator + [SessionCubit]. Injected in tests.
  final AuthBloc? bloc;
  final String? initialEmail;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final TextEditingController _emailController = TextEditingController();

  late final AuthBloc _bloc;
  late final bool _ownsBloc;

  bool _submitting = false;
  bool _emailTouched = false;

  bool get _emailValid =>
      _emailController.text.trim().runes.length <= 254 &&
      Validators.email(_emailController.text.trim()) == null;
  bool get _canSubmit => _emailValid;

  String? get _emailError {
    if (!_emailTouched) return null;
    final email = _emailController.text.trim();
    return email.runes.length > 254
        ? 'Email must be at most 254 characters'
        : Validators.email(email);
  }

  @override
  void initState() {
    super.initState();
    _emailController.text = widget.initialEmail?.trim() ?? '';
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
    _emailController.dispose();
    if (_ownsBloc) _bloc.close();
    super.dispose();
  }

  void _submit() {
    if (_submitting) return;
    if (!_canSubmit) {
      setState(() => _emailTouched = true);
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    AppGlobals.pendingAutoLogin = null;
    setState(() => _submitting = true);
    _bloc.add(AuthForgotPasswordRequested(email: _emailController.text.trim()));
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
          if (!state.isResetFlow) return;
          if (!mounted) return;
          setState(() => _submitting = false);
          context.go(
            '${AppRoutes.verifyResetOtp}/${Uri.encodeComponent(state.email)}',
          );
        default:
          break;
      }
    },
    child: RecoveryBackScope(
      onBack: () => context.go(AppRoutes.login),
      child: AuthEntryPage(
        title: 'Reset Password',
        subtitle: '',
        subtitleWidget: const RecoverySubtitle(
          'Enter your registered email. We will send you a code to reset your password.',
        ),
        children: [
          AuthEntryField(
            controller: _emailController,
            hint: 'Email',
            iconAsset: 'assets/icons/input/email.png',
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.email],
            enabled: !_submitting,
            errorText: _emailError,
            onSubmitted: (_) => _submit(),
            onChanged: (_) => setState(() => _emailTouched = true),
          ),
          const SizedBox(height: 32),
          AuthEntryButton(
            label: 'Send Code',
            onPressed: _canSubmit ? _submit : null,
            isLoading: _submitting,
          ),
          const SizedBox(height: 20),
          AuthEntryFooter(
            prompt: 'Back to ',
            action: 'Login',
            onTap: () => context.go(AppRoutes.login),
          ),
        ],
      ),
    ),
  );
}

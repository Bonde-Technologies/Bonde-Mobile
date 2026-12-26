import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/utils/validators.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/core/widgets/bonde_scaffold.dart';
import 'package:bonde/core/widgets/bonde_screen_background.dart';
import 'package:bonde/core/widgets/bonde_snackbar.dart';
import 'package:bonde/core/widgets/bonde_text_field.dart';
import 'package:bonde/features/auth/data/auth_bloc.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/auth/presentation/widgets/auth_page_header.dart';

/// Forgot-password screen (first step of the reset flow): collects the user's
/// email and submits an [AuthForgotPasswordRequested] through [AuthBloc].
///
/// On success the backend emails a 4-digit OTP and the bloc emits
/// [AuthNeedsVerification] (with `isResetFlow`), routing the email on to the
/// forgot-password OTP verification screen at `/verify-reset-otp/:email`.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.bloc});

  /// Optional pre-built [AuthBloc]; defaults to a fresh one wired from the
  /// service locator + [SessionCubit]. Injected in tests.
  final AuthBloc? bloc;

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
      Validators.email(_emailController.text.trim()) == null;
  bool get _canSubmit => _emailValid;

  String? get _emailError =>
      _emailTouched ? Validators.email(_emailController.text.trim()) : null;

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
    _emailController.dispose();
    if (_ownsBloc) _bloc.close();
    super.dispose();
  }

  void _submit() {
    if (!_canSubmit) return;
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
          if (!mounted) return;
          setState(() => _submitting = false);
          context.go(
            '${AppRoutes.verifyResetOtp}/${Uri.encodeComponent(state.email)}',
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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AuthPageHeader(
              title: 'Reset Password',
              subtitleWidget: Padding(
                padding: EdgeInsets.symmetric(horizontal: context.dsW(16)),
                child: Text(
                  'Enter your registered email. We will send you a code to reset your password.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white60,
                    fontSize: context.dsSp(14),
                    height: 1.4,
                  ),
                ),
              ),
            ),
            // Email
            BondeTextField.emailOrPhone(
              controller: _emailController,
              hint: 'Email',
              errorText: _emailError,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.email],
              onSubmitted: (_) => _submit(),
              onChanged: (_) => setState(() => _emailTouched = true),
            ),
            SizedBox(height: context.dsH(32)),
            BondeButton.primary(
              onPressed: (_submitting || !_canSubmit) ? null : _submit,
              label: 'Send Code',
              isLoading: _submitting,
            ),
            SizedBox(height: context.dsH(24)),
            AuthFooterLink(
              prompt: 'Back to ',
              action: 'Login',
              onTap: () => context.go(AppRoutes.login),
            ),
            SizedBox(height: context.dsH(24)),
          ],
        ),
      ),
    ),
  );
}

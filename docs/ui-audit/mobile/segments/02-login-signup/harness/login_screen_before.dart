import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_palette.dart';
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
import 'package:bonde/features/auth/presentation/widgets/two_factor_prompt.dart';

/// Login screen: collects email/password and submits an
/// [AuthLoginRequested] through [AuthBloc].
///
/// On success the bloc persists the session and emits [AuthSuccess], which
/// routes the user to `/home`.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.bloc});

  /// Optional pre-built [AuthBloc]; defaults to a fresh one wired from the
  /// service locator + [SessionCubit]. Injected in tests.
  final AuthBloc? bloc;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  late final AuthBloc _bloc;
  late final bool _ownsBloc;

  bool _submitting = false;

  bool _emailTouched = false;
  bool _passwordTouched = false;

  bool get _emailValid =>
      Validators.email(_emailController.text.trim()) == null;
  bool get _passwordValid =>
      Validators.required(_passwordController.text, 'Password') == null;
  bool get _canSubmit => _emailValid && _passwordValid;

  String? get _emailError =>
      _emailTouched ? Validators.email(_emailController.text.trim()) : null;
  String? get _passwordError => _passwordTouched
      ? Validators.required(_passwordController.text, 'Password')
      : null;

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
    _passwordController.dispose();
    if (_ownsBloc) _bloc.close();
    super.dispose();
  }

  void _submit() {
    if (_submitting || !_canSubmit) return;
    setState(() => _submitting = true);
    _bloc.add(
      AuthLoginRequested(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      ),
    );
  }

  Future<void> _requestSecondFactor(AuthTwoFactorRequired challenge) async {
    final code = await showTwoFactorPrompt(context);
    if (!mounted) return;
    if (code == null) {
      setState(() => _submitting = false);
      return;
    }
    setState(() => _submitting = true);
    _bloc.add(AuthMfaLoginRequested(challenge: challenge, code: code));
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
        case AuthTwoFactorRequired():
          if (!mounted) return;
          setState(() => _submitting = false);
          unawaited(_requestSecondFactor(state));
        case AuthEmailVerificationRequired():
          if (!mounted) return;
          // 403 — email not yet verified. Hold the credentials in memory
          // (never persisted) so once the email OTP is entered the user is
          // auto-logged-in and continues to phone verification — no second
          // login step.
          AppGlobals.pendingAutoLogin = (
            email: state.email,
            password: _passwordController.text,
          );
          setState(() => _submitting = false);
          context.go(
            '${AppRoutes.verifyEmail}'
            '?email=${Uri.encodeQueryComponent(state.email)}',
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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AuthPageHeader(
              title: 'Welcome Back',
              subtitle: 'Sign in to manage your AI finance agents',
            ),
            // Email
            BondeTextField.emailOrPhone(
              controller: _emailController,
              hint: 'Email',
              errorText: _emailError,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              onChanged: (_) => setState(() => _emailTouched = true),
            ),
            SizedBox(height: context.dsH(16)),
            // Password
            BondeTextField.password(
              controller: _passwordController,
              hint: 'Password',
              errorText: _passwordError,
              onSubmitted: (_) => _submit(),
              autofillHints: const [AutofillHints.password],
              onChanged: (_) => setState(() => _passwordTouched = true),
            ),
            SizedBox(height: context.dsH(10)),
            // Forgot password
            Align(
              alignment: Alignment.centerRight,
              child: GestureDetector(
                onTap: () => context.go(AppRoutes.forgotPassword),
                child: Text(
                  'Forgot Password?',
                  style: TextStyle(
                    color: Brand.primary,
                    fontSize: context.dsSp(14),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            SizedBox(height: context.dsH(28)),
            BondeButton.primary(
              onPressed: (_submitting || !_canSubmit) ? null : _submit,
              label: 'Login',
              isLoading: _submitting,
            ),
            SizedBox(height: context.dsH(24)),
            AuthFooterLink(
              prompt: "Don't have an account? ",
              action: 'Sign Up',
              onTap: () => context.go(AppRoutes.register),
            ),
            SizedBox(height: context.dsH(24)),
          ],
        ),
      ),
    ),
  );
}

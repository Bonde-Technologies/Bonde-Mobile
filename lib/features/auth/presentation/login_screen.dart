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
import 'widgets/two_factor_prompt.dart';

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
    if (_submitting) return;
    if (!_canSubmit) {
      setState(() {
        _emailTouched = true;
        _passwordTouched = true;
      });
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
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
    child: AuthEntryPage(
      title: 'Welcome Back',
      subtitle: 'Sign in to manage your AI finance agents',
      children: [
        AuthEntryField(
          controller: _emailController,
          hint: 'Email',
          iconAsset: 'assets/icons/input/email.png',
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.username, AutofillHints.email],
          enabled: !_submitting,
          errorText: _emailError,
          onChanged: (_) => setState(() => _emailTouched = true),
        ),
        const SizedBox(height: 16),
        AuthEntryField(
          controller: _passwordController,
          hint: 'Password',
          iconAsset: 'assets/icons/input/padlock.png',
          isPassword: true,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.password],
          enabled: !_submitting,
          errorText: _passwordError,
          onSubmitted: (_) => _submit(),
          onChanged: (_) => setState(() => _passwordTouched = true),
        ),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.topRight,
          child: TextButton(
            onPressed: _submitting
                ? null
                : () => context.go(AppRoutes.forgotPassword),
            style: TextButton.styleFrom(
              alignment: Alignment.topRight,
              padding: EdgeInsets.zero,
              minimumSize: const Size(48, 44),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              foregroundColor: authEntryOrange,
              textStyle: const TextStyle(
                fontFamily: 'Geist',
                fontSize: 14,
                height: 18 / 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: const Text('Forgot Password?'),
          ),
        ),
        const SizedBox(height: 6),
        AuthEntryButton(
          label: 'Login',
          isLoading: _submitting,
          onPressed: _canSubmit ? _submit : null,
        ),
        const SizedBox(height: 20),
        AuthEntryFooter(
          prompt: "Don't have an account? ",
          action: 'Sign Up',
          onTap: () => context.go(AppRoutes.register),
        ),
      ],
    ),
  );
}

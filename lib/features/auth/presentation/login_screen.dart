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
import '../../../core/utils/validators.dart';
import '../../../core/widgets/bonde_button.dart';
import '../../../core/widgets/bonde_scaffold.dart';
import '../../../core/widgets/bonde_screen_background.dart';
import '../../../core/widgets/bonde_snackbar.dart';
import '../../../core/widgets/bonde_text_field.dart';
import '../data/auth_bloc.dart';
import 'session_cubit.dart';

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
    if (!_canSubmit) return;
    setState(() => _submitting = true);
    _bloc.add(
      AuthLoginRequested(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      ),
    );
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
          // Password was correct; the account just needs a second factor this
          // app cannot present. Say so instead of implying a bad password —
          // otherwise the user keeps retyping credentials that are fine.
          setState(() => _submitting = false);
          getIt<UiFeedbackService>().showSnackBar(
            'This account has two-factor authentication enabled, which this '
            'app does not support yet. Sign in on the web console, or remove '
            '2FA there first.',
            type: FeedbackType.error,
          );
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
        case AuthNeedsPhoneVerification():
          if (!mounted) return;
          setState(() => _submitting = false);
          context.go(AppRoutes.phoneVerification);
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
            SizedBox(height: context.dsH(64)),
            // Brand logo
            Center(
              child: Image.asset(
                'assets/logo/logo.png',
                width: context.dsW(120),
              ),
            ),
            SizedBox(height: context.dsH(36)),
            // Title & subtitle
            Center(
              child: Text(
                'Welcome Back',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: context.dsSp(32),
                ),
              ),
            ),
            SizedBox(height: context.dsH(8)),
            Center(
              child: Text(
                'Sign in to manage your AI finance agents',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white60,
                  fontSize: context.dsSp(15),
                ),
              ),
            ),
            SizedBox(height: context.dsH(36)),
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
            // Don't have an account
            Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      "Don't have an account? ",
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: context.dsSp(14),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => context.go(AppRoutes.register),
                      child: Text(
                        'Sign Up',
                        style: TextStyle(
                          color: Brand.primary,
                          fontSize: context.dsSp(14),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: context.dsH(24)),
          ],
        ),
      ),
    ),
  );
}

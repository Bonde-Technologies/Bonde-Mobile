import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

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

/// Sign-up screen: collects name/email/password + terms acceptance and
/// submits an [AuthRegisterRequested] through [AuthBloc].
///
/// On success the backend emails a 4-digit OTP and the bloc emits
/// [AuthNeedsVerification], which routes the user to `/verify-email`.
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key, this.bloc});

  /// Optional pre-built [AuthBloc]; defaults to a fresh one wired from the
  /// service locator + [SessionCubit]. Injected in tests.
  final AuthBloc? bloc;

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  late final AuthBloc _bloc;
  late final bool _ownsBloc;

  bool _isAgreed = false;
  bool _submitting = false;
  bool _showTermsError = false;

  String? _nameError;
  String? _emailError;
  String? _passwordError;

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
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    if (_ownsBloc) _bloc.close();
    super.dispose();
  }

  void _submit() {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    setState(() {
      _nameError = Validators.required(name, 'Name');
      _emailError = Validators.email(email);
      _passwordError = Validators.password(password);
      _showTermsError = !_isAgreed;
    });

    final hasFieldErrors =
        _nameError != null || _emailError != null || _passwordError != null;
    if (hasFieldErrors || !_isAgreed) return;

    setState(() => _submitting = true);
    _bloc.add(
      AuthRegisterRequested(email: email, password: password, fullName: name),
    );
  }

  @override
  Widget build(BuildContext context) => BlocListener<AuthBloc, AuthState>(
    bloc: _bloc,
    listenWhen: (previous, current) => previous.runtimeType != current.runtimeType,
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
          context.go(AppRoutes.verifyEmail);
        default:
          break;
      }
    },
    child: BondeScaffold(
      showBack: false,
      background: const BondeBlurBackground(),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: context.dsW(24)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: context.dsH(48)),
            // Brand logo
            Center(
              child: Image.asset(
                'assets/logo/logo.png',
                width: context.dsW(120),
              ),
            ),
            SizedBox(height: context.dsH(36)),
            // Title & subtitle
            Text(
              'Sign Up',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: context.dsSp(32),
              ),
            ),
            SizedBox(height: context.dsH(8)),
            Text(
              "Let's Create your account",
              style: TextStyle(
                color: Colors.white60,
                fontSize: context.dsSp(15),
              ),
            ),
            SizedBox(height: context.dsH(36)),
            // Name
            BondeTextField.name(
              controller: _nameController,
              hint: 'Name',
              errorText: _nameError,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.name],
              onChanged: (_) {
                if (_nameError != null) {
                  setState(() => _nameError = null);
                }
              },
            ),
            SizedBox(height: context.dsH(16)),
            // Email
            BondeTextField.emailOrPhone(
              controller: _emailController,
              hint: 'Email',
              errorText: _emailError,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              onChanged: (_) {
                if (_emailError != null) {
                  setState(() => _emailError = null);
                }
              },
            ),
            SizedBox(height: context.dsH(16)),
            // Password
            BondeTextField.password(
              controller: _passwordController,
              hint: 'Password',
              errorText: _passwordError,
              onSubmitted: (_) => _submit(),
              autofillHints: const [AutofillHints.newPassword],
              onChanged: (_) {
                if (_passwordError != null) {
                  setState(() => _passwordError = null);
                }
              },
            ),
            SizedBox(height: context.dsH(20)),
            // Terms & privacy
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: context.dsW(24),
                  height: context.dsH(24),
                  child: Checkbox(
                    value: _isAgreed,
                    activeColor: Brand.primary,
                    checkColor: Colors.white,
                    side: BorderSide(
                      color: _showTermsError ? Brand.error : Brand.primary,
                      width: 1.5,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                    onChanged: (value) {
                      setState(() {
                        _isAgreed = value ?? false;
                        _showTermsError = false;
                      });
                    },
                  ),
                ),
                SizedBox(width: context.dsW(12)),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: context.dsSp(13),
                        height: 1.4,
                      ),
                      children: const [
                        TextSpan(text: 'By tapping here you agree to our '),
                        TextSpan(
                          text: 'Terms and Conditions',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        TextSpan(text: ' & '),
                        TextSpan(
                          text: 'Privacy Policy',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (_showTermsError)
              Padding(
                padding: EdgeInsets.only(top: context.dsH(6), left: context.dsW(36)),
                child: Text(
                  'Please accept the terms to continue',
                  style: TextStyle(color: Brand.error, fontSize: context.dsSp(12)),
                ),
              ),
            SizedBox(height: context.dsH(28)),
            BondeButton.primary(
              onPressed: _submitting ? null : _submit,
              label: 'Sign Up',
              isLoading: _submitting,
            ),
            SizedBox(height: context.dsH(24)),
            // Already have an account
            Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Already an account? ',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: context.dsSp(14),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => context.go(AppRoutes.login),
                      child: Text(
                        'Sign In',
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
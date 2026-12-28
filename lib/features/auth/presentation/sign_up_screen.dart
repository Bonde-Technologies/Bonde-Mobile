import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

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
import 'widgets/auth_website.dart';

/// Sign-up screen: collects name/email/password + terms acceptance and
/// submits an [AuthRegisterRequested] through [AuthBloc].
///
/// On success the backend emails a 4-digit OTP and the bloc emits
/// [AuthNeedsVerification], which routes the user to `/verify-email`.
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key, this.bloc, this.openLegalUrl});

  /// Optional pre-built [AuthBloc]; defaults to a fresh one wired from the
  /// service locator + [SessionCubit]. Injected in tests.
  final AuthBloc? bloc;

  /// Optional launcher for isolated previews and tests.
  final Future<bool> Function(Uri)? openLegalUrl;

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

  bool _nameTouched = false;
  bool _emailTouched = false;
  bool _passwordTouched = false;
  bool _termsTouched = false;

  bool get _nameValid => _nameController.text.trim().isNotEmpty;
  bool get _emailValid =>
      Validators.email(_emailController.text.trim()) == null;
  bool get _passwordValid =>
      Validators.password(_passwordController.text) == null;
  bool get _fieldsValid => _nameValid && _emailValid && _passwordValid;
  bool get _canSubmit => _fieldsValid && _isAgreed;

  String? get _nameError => _nameTouched
      ? Validators.required(_nameController.text.trim(), 'Name')
      : null;
  String? get _emailError =>
      _emailTouched ? Validators.email(_emailController.text.trim()) : null;
  String? get _passwordError =>
      _passwordTouched ? Validators.password(_passwordController.text) : null;
  bool get _termsError => !_isAgreed && (_termsTouched || _fieldsValid);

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
    if (_submitting) return;
    if (!_canSubmit) {
      setState(() {
        _nameTouched = true;
        _emailTouched = true;
        _passwordTouched = true;
        _termsTouched = true;
      });
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    AppGlobals.pendingAutoLogin = null;
    setState(() => _submitting = true);
    _bloc.add(
      AuthRegisterRequested(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        fullName: _nameController.text.trim(),
      ),
    );
  }

  Future<void> _openLegal(Uri url) async {
    try {
      final opened =
          await (widget.openLegalUrl?.call(url) ??
              launchUrl(url, mode: LaunchMode.externalApplication));
      if (opened || !mounted) return;
    } on Exception {
      if (!mounted) return;
    }
    if (!mounted) return;
    getIt<UiFeedbackService>().showSnackBar(
      'Could not open the page. Please try again.',
      type: FeedbackType.error,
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
        case AuthNeedsVerification():
          if (!mounted) return;
          setState(() => _submitting = false);
          final token = state.registrationToken?.trim();
          if (token == null || token.isEmpty) {
            getIt<UiFeedbackService>().showSnackBar(
              'We could not start verification. Please try again.',
              type: FeedbackType.error,
            );
            return;
          }
          // Hold the credentials in memory (never persisted) so the verified
          // user is auto-logged-in without an extra login step.
          AppGlobals.pendingAutoLogin = (
            email: state.email,
            password: _passwordController.text,
          );
          context.go(
            '${AppRoutes.verifyEmail}'
            '?email=${Uri.encodeQueryComponent(state.email)}'
            '&token=${Uri.encodeQueryComponent(token)}',
          );
        default:
          break;
      }
    },
    child: AuthEntryPage(
      title: 'Sign Up',
      subtitle: "Let's Create your account",
      children: [
        AuthEntryField(
          controller: _nameController,
          hint: 'Name',
          iconAsset: 'assets/icons/input/user.png',
          keyboardType: TextInputType.name,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.name],
          enabled: !_submitting,
          errorText: _nameError,
          onChanged: (_) => setState(() => _nameTouched = true),
        ),
        const SizedBox(height: 16),
        AuthEntryField(
          controller: _emailController,
          hint: 'Email',
          iconAsset: 'assets/icons/input/email.png',
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.email],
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
          autofillHints: const [AutofillHints.newPassword],
          enabled: !_submitting,
          errorText: _passwordError,
          onSubmitted: (_) => _submit(),
          onChanged: (_) => setState(() => _passwordTouched = true),
        ),
        const SizedBox(height: 32),
        AuthEntryTerms(
          isAgreed: _isAgreed,
          hasError: _termsError,
          enabled: !_submitting,
          onTerms: () => _openLegal(AuthWebsite.terms),
          onPrivacy: () => _openLegal(AuthWebsite.privacy),
          onChanged: (value) => setState(() {
            _isAgreed = value;
            _termsTouched = true;
          }),
        ),
        if (_termsError)
          const Padding(
            padding: EdgeInsets.only(top: 6, left: 30),
            child: Text(
              'Please accept the terms to continue',
              style: TextStyle(
                fontFamily: 'Geist',
                color: Color(0xFFE53935),
                fontSize: 12,
              ),
            ),
          ),
        const SizedBox(height: 24),
        AuthEntryButton(
          label: 'Sign Up',
          isLoading: _submitting,
          onPressed: _canSubmit ? _submit : null,
        ),
        const SizedBox(height: 20),
        AuthEntryFooter(
          prompt: 'Already have an account? ',
          action: 'Sign In',
          onTap: () => context.go(AppRoutes.login),
        ),
      ],
    ),
  );
}

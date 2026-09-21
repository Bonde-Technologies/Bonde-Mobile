import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/di.dart';
import '../../../core/network/api_client.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/services/ui_feedback_service.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/bonde_button.dart';
import '../../../core/widgets/bonde_scaffold.dart';
import '../../../core/widgets/bonde_screen_background.dart';
import '../../../core/widgets/bonde_snackbar.dart';
import '../../../core/widgets/bonde_text_field.dart';
import '../data/auth_bloc.dart';
import 'session_cubit.dart';

/// Set-new-password screen (final step of the reset flow): collects a new
/// password plus a confirmation and submits an [AuthResetPasswordRequested]
/// through [AuthBloc].
///
/// [resetToken] is the one-time ticket returned by `/auth/verify-reset-otp`
/// and forwarded from the OTP screen. On success the bloc toasts
/// "Password reset. Please sign in." and emits [AuthSuccess], routing the user
/// back to `/login`.
class SetNewPasswordScreen extends StatefulWidget {
  const SetNewPasswordScreen({super.key, required this.resetToken, this.bloc});

  /// One-time `resetToken` used to authorise the password change.
  final String resetToken;

  /// Optional pre-built [AuthBloc]; defaults to a fresh one wired from the
  /// service locator + [SessionCubit]. Injected in tests.
  final AuthBloc? bloc;

  @override
  State<SetNewPasswordScreen> createState() => _SetNewPasswordScreenState();
}

class _SetNewPasswordScreenState extends State<SetNewPasswordScreen> {
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();

  late final AuthBloc _bloc;
  late final bool _ownsBloc;

  bool _submitting = false;

  bool _passwordTouched = false;
  bool _confirmTouched = false;

  bool get _passwordValid =>
      Validators.password(_passwordController.text) == null;
  bool get _passwordsMatch =>
      _confirmController.text == _passwordController.text;
  bool get _canSubmit => _passwordValid && _passwordsMatch;

  String? get _passwordError =>
      _passwordTouched ? Validators.password(_passwordController.text) : null;
  String? get _confirmError => _confirmTouched
      ? Validators.confirmPassword(
          _confirmController.text,
          _passwordController.text,
        )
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
    _passwordController.dispose();
    _confirmController.dispose();
    if (_ownsBloc) _bloc.close();
    super.dispose();
  }

  void _submit() {
    if (!_canSubmit || _submitting) return;
    setState(() => _submitting = true);
    _bloc.add(
      AuthResetPasswordRequested(
        token: widget.resetToken,
        newPassword: _passwordController.text,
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
        case AuthSuccess():
          if (!mounted) return;
          setState(() => _submitting = false);
          context.go(AppRoutes.login);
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
                'Set New Password',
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
                child: Text(
                  'Choose a password with at least 8 characters.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white60,
                    fontSize: context.dsSp(14),
                    height: 1.4,
                  ),
                ),
              ),
            ),
            SizedBox(height: context.dsH(36)),
            BondeTextField.password(
              controller: _passwordController,
              hint: 'New Password',
              errorText: _passwordError,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
              onChanged: (_) => setState(() => _passwordTouched = true),
            ),
            SizedBox(height: context.dsH(16)),
            BondeTextField.password(
              controller: _confirmController,
              hint: 'Confirm Password',
              errorText: _confirmError,
              onSubmitted: (_) => _submit(),
              autofillHints: const [AutofillHints.newPassword],
              onChanged: (_) => setState(() => _confirmTouched = true),
            ),
            SizedBox(height: context.dsH(36)),
            BondeButton.primary(
              onPressed: (_submitting || !_canSubmit) ? null : _submit,
              label: 'Change Password',
              isLoading: _submitting,
            ),
            SizedBox(height: context.dsH(24)),
          ],
        ),
      ),
    ),
  );
}

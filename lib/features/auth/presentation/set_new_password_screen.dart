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
      _validatePassword(_passwordController.text) == null;
  bool get _passwordsMatch =>
      _confirmController.text == _passwordController.text;
  bool get _canSubmit =>
      _passwordValid && _passwordsMatch && widget.resetToken.trim().isNotEmpty;

  String? _validatePassword(String value) {
    final length = value.runes.length;
    if (length > 128) return 'Password must be at most 128 characters';
    if (value.isEmpty) return 'Password is required';
    if (length < 8) return 'Password must be at least 8 characters';
    return null;
  }

  String? get _passwordError =>
      _passwordTouched ? _validatePassword(_passwordController.text) : null;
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
    if (_submitting) return;
    if (!_canSubmit) {
      setState(() {
        _passwordTouched = true;
        _confirmTouched = true;
      });
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _submitting = true);
    _bloc.add(
      AuthResetPasswordRequested(
        token: widget.resetToken.trim(),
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
          AppGlobals.pendingAutoLogin = null;
          context.go(AppRoutes.login);
        default:
          break;
      }
    },
    child: RecoveryBackScope(
      onBack: () => context.go(AppRoutes.login),
      child: AuthEntryPage(
        title: 'Set New Password',
        subtitle: '',
        subtitleWidget: const RecoverySubtitle(
          'Choose a new password with\nat least 8 characters.',
          color: Color(0xFF8E8E93),
        ),
        children: [
          if (widget.resetToken.trim().isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 16),
              child: Text(
                'Your reset link is unavailable. Request a new code to continue.',
                style: TextStyle(
                  fontFamily: 'Geist',
                  fontSize: 14,
                  color: Color(0xFFE53935),
                ),
              ),
            ),
          AuthEntryField(
            controller: _passwordController,
            hint: 'New Password',
            iconAsset: 'assets/icons/input/padlock.png',
            isPassword: true,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.newPassword],
            enabled: !_submitting && widget.resetToken.trim().isNotEmpty,
            errorText: _passwordError,
            onChanged: (_) => setState(() => _passwordTouched = true),
          ),
          const SizedBox(height: 32),
          AuthEntryField(
            controller: _confirmController,
            hint: 'Confirm Password',
            iconAsset: 'assets/icons/input/padlock.png',
            isPassword: true,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.newPassword],
            enabled: !_submitting && widget.resetToken.trim().isNotEmpty,
            errorText: _confirmError,
            onSubmitted: (_) => _submit(),
            onChanged: (_) => setState(() => _confirmTouched = true),
          ),
          const SizedBox(height: 32),
          AuthEntryButton(
            label: 'Change Password',
            onPressed: _canSubmit ? _submit : null,
            isLoading: _submitting,
          ),
          const SizedBox(height: 20),
          AuthEntryFooter(
            prompt: 'Need another code? ',
            action: 'Request a new code',
            onTap: () => context.go(AppRoutes.forgotPassword),
          ),
        ],
      ),
    ),
  );
}

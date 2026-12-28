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
import 'package:bonde/core/widgets/bonde_text_field.dart';
import 'package:bonde/features/auth/data/auth_bloc.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';

/// Collects the user's phone number, saves it to the profile and dispatches a
/// phone OTP. On success the bloc emits [AuthNeedsPhoneVerification] and the
/// user is routed to the phone-OTP screen.
class PhoneVerificationScreen extends StatefulWidget {
  const PhoneVerificationScreen({super.key, this.bloc});

  /// Optional pre-built [AuthBloc]; defaults to a fresh one wired from the
  /// service locator + [SessionCubit]. Injected in tests.
  final AuthBloc? bloc;

  @override
  State<PhoneVerificationScreen> createState() =>
      _PhoneVerificationScreenState();
}

class _PhoneVerificationScreenState extends State<PhoneVerificationScreen> {
  final TextEditingController _phoneController = TextEditingController();

  late final AuthBloc _bloc;
  late final bool _ownsBloc;

  bool _submitting = false;
  bool _touched = false;
  String? _sendError;

  String? get _phoneError =>
      _touched ? Validators.phone(_phoneController.text.trim()) : null;
  bool get _canSubmit => Validators.phone(_phoneController.text.trim()) == null;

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
    _phoneController.dispose();
    if (_ownsBloc) _bloc.close();
    super.dispose();
  }

  void _submit() {
    if (!_canSubmit || _submitting) return;
    setState(() {
      _submitting = true;
      _sendError = null;
    });
    _bloc.add(AuthUpdatePhoneRequested(phone: _phoneController.text.trim()));
  }

  /// Leave verification without verifying. Nothing is remembered: the phone is
  /// still unverified, so the dashboard banner simply reappears next time.
  void _skip() {
    if (_submitting) return;
    context.go(AppRoutes.home);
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
          setState(() {
            _submitting = false;
            _sendError = state.message;
          });
        case AuthNeedsPhoneVerification():
          if (!mounted) return;
          setState(() => _submitting = false);
          context.go(
            '${AppRoutes.phoneOtp}?phone=${Uri.encodeQueryComponent(state.phone)}',
          );
        default:
          break;
      }
    },
    child: PopScope(
      // Cancelling out of verification always lands on the dashboard, whether
      // the user arrived from the banner (`push`) or from registration (`go`).
      // The phone stays unverified, so the banner reappears.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _skip();
      },
      child: BondeScaffold(
        showBack: false,
        background: const BondeBlurBackground(),
        body: Stack(
          children: [
            SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: context.dsW(24),
                vertical: context.dsH(36),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _PhoneVerificationHeader(),
                  SizedBox(height: context.dsH(36)),
                  BondeTextField(
                    controller: _phoneController,
                    hint: 'Phone number',
                    prefixIconAsset: 'assets/icons/verification/phone.png',
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.done,
                    errorText: _phoneError,
                    autofillHints: const [AutofillHints.telephoneNumber],
                    onSubmitted: (_) => _submit(),
                    onChanged: (_) => setState(() {
                      _touched = true;
                      _sendError = null;
                    }),
                  ),
                  if (_sendError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          _sendError!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    ),
                  SizedBox(height: context.dsH(28)),
                  BondeButton.primary(
                    onPressed: (_submitting || !_canSubmit) ? null : _submit,
                    label: 'Send Code',
                    isLoading: _submitting,
                  ),
                  SizedBox(height: context.dsH(24)),
                ],
              ),
            ),
            // Skip the onboarding phone gate for now — top-right corner.
            _SkipButton(onPressed: _skip),
          ],
        ),
      ),
    ),
  );
}

/// Badge, title and subtitle block used at the top of the phone-verification
/// screen.
class _PhoneVerificationHeader extends StatelessWidget {
  const _PhoneVerificationHeader();

  @override
  Widget build(BuildContext context) => Column(
    children: [
      SizedBox(height: context.dsH(64)),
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
      Center(
        child: Text(
          'Verify Your Phone Number',
          textAlign: TextAlign.center,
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
            'We will send you a 6-digit confirmation code\nvia sms',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white60,
              fontSize: context.dsSp(14),
              height: 1.4,
            ),
          ),
        ),
      ),
    ],
  );
}

/// Top-right "Skip" text button used on the phone-verification screen.
class _SkipButton extends StatelessWidget {
  const _SkipButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Positioned(
    top: 0,
    right: context.dsW(4),
    child: TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        padding: EdgeInsets.symmetric(
          horizontal: context.dsW(16),
          vertical: context.dsH(8),
        ),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(
        'Skip',
        style: TextStyle(
          color: Colors.white,
          fontSize: context.dsSp(16),
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
  );
}

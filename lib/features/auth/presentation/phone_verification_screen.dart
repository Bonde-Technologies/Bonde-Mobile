import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../core/di/di.dart';
import '../../../core/network/api_client.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/services/ui_feedback_service.dart';
import '../../../core/utils/validators.dart';
import '../data/auth_bloc.dart';
import 'session_cubit.dart';
import 'widgets/auth_entry_widgets.dart';
import 'widgets/recovery_widgets.dart';
import 'widgets/verification_widgets.dart';

/// Saves an explicit international number and requests its six-digit SMS code.
/// Skip/Back retain the existing optional phone-verification dashboard path.
class PhoneVerificationScreen extends StatefulWidget {
  const PhoneVerificationScreen({super.key, this.bloc, this.initialPhone});
  final AuthBloc? bloc;
  final String? initialPhone;
  @override
  State<PhoneVerificationScreen> createState() =>
      _PhoneVerificationScreenState();
}

class _PhoneVerificationScreenState extends State<PhoneVerificationScreen> {
  final _phoneController = TextEditingController();
  late final AuthBloc _bloc;
  late final bool _ownsBloc;
  bool _submitting = false, _touched = false;
  String? _sendError;
  String get _phone => normalizeVerificationPhone(_phoneController.text);
  String? get _phoneError => _touched ? Validators.phone(_phone) : null;
  bool get _canSubmit => Validators.phone(_phone) == null;
  @override
  void initState() {
    super.initState();
    _phoneController.text = widget.initialPhone ?? '';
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
    if (_submitting) return;
    if (!_canSubmit) {
      setState(() => _touched = true);
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _submitting = true;
      _sendError = null;
    });
    _bloc.add(AuthUpdatePhoneRequested(phone: _phone));
  }

  void _skip() {
    if (!_submitting) context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) => BlocListener<AuthBloc, AuthState>(
    bloc: _bloc,
    listener: (context, state) {
      if (!mounted) return;
      switch (state) {
        case AuthFailure():
          setState(() {
            _submitting = false;
            _sendError = state.message;
          });
        case AuthNeedsPhoneVerification():
          setState(() => _submitting = false);
          context.go(
            '${AppRoutes.phoneOtp}?phone=${Uri.encodeQueryComponent(state.phone)}',
          );
        default:
          break;
      }
    },
    child: RecoveryBackScope(
      onBack: _skip,
      child: VerificationPage(
        title: 'Verify Your Phone',
        icon: 'assets/icons/verification/phone.png',
        trailing: TextButton(
          onPressed: _submitting ? null : _skip,
          style: TextButton.styleFrom(
            minimumSize: const Size(48, 44),
            foregroundColor: Colors.white,
            textStyle: const TextStyle(
              fontFamily: 'Geist',
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          child: const Text('Skip'),
        ),
        subtitle: const Text(
          'We will send you a 6-digit confirmation code\nvia SMS',
          style: verificationBody,
          textAlign: TextAlign.center,
        ),
        children: [
          AuthEntryField(
            controller: _phoneController,
            hint: 'Phone number (+country code)',
            iconAsset: 'assets/icons/verification/phone.png',
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.telephoneNumber],
            enabled: !_submitting,
            errorText: _phoneError,
            onSubmitted: (_) => _submit(),
            onChanged: (_) => setState(() {
              _touched = true;
              _sendError = null;
            }),
          ),
          const SizedBox(height: 8),
          const Text(
            'Include + and your country code.',
            style: verificationBody,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          if (_sendError != null) VerificationFeedback(_sendError!),
          AuthEntryButton(
            label: 'Send Code',
            onPressed: _canSubmit ? _submit : null,
            isLoading: _submitting,
          ),
        ],
      ),
    ),
  );
}

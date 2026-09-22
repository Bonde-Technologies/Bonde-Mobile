import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/di.dart';
import '../../../core/errors/api_failure.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/services/ui_feedback_service.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/bonde_button.dart';
import '../../../core/widgets/bonde_otp_fields.dart';
import '../../../core/widgets/bonde_scaffold.dart';
import '../../../core/widgets/bonde_screen_background.dart';
import '../../../core/widgets/bonde_snackbar.dart';
import '../../auth/presentation/session_cubit.dart';
import '../data/passcode_repository.dart';
import 'widgets/passcode_success_sheet.dart';

/// Step of the one-time passcode setup flow.
enum PasscodeSetupStep { create, confirm }

/// Post-login onboarding screen: collect a 4-digit passcode twice, then
/// persist it to the backend. Reached via the passcode gate in the router once
/// biometrics are done — the shell stays unreachable until a passcode exists.
class PasscodeSetupScreen extends StatefulWidget {
  const PasscodeSetupScreen({super.key});

  @override
  State<PasscodeSetupScreen> createState() => _PasscodeSetupScreenState();
}

class _PasscodeSetupScreenState extends State<PasscodeSetupScreen> {
  final List<TextEditingController> _controllers = List.generate(
    4,
    (_) => TextEditingController(),
  );
  final List<FocusNode> _focusNodes = List.generate(4, (_) => FocusNode());

  late final PasscodeRepository _repository;

  PasscodeSetupStep _step = PasscodeSetupStep.create;
  String _createdPasscode = '';
  bool _isError = false;
  bool _submitting = false;
  Timer? _errorTimer;

  bool get _isConfirmStep => _step == PasscodeSetupStep.confirm;

  String get _entered => _controllers.map((c) => c.text).join();

  @override
  void initState() {
    super.initState();
    _repository = getIt<PasscodeRepository>();
    _requestFocus(0);
  }

  @override
  void dispose() {
    _errorTimer?.cancel();
    for (final controller in _controllers) {
      controller.dispose();
    }
    for (final node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  void _requestFocus(int index) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && index < _focusNodes.length) {
        _focusNodes[index].requestFocus();
      }
    });
  }

  void _handleEntry() {
    final code = _entered;
    if (code.length < 4 || _submitting) return;

    if (!_isConfirmStep) {
      // Create → advance to confirm.
      setState(() {
        _createdPasscode = code;
        _clearFields();
        _step = PasscodeSetupStep.confirm;
        _isError = false;
      });
      _requestFocus(0);
      return;
    }

    if (code == _createdPasscode) {
      _submitPasscode(code);
      return;
    }

    // Mismatch — flag the error, clear, and ask again.
    setState(() => _isError = true);
    _errorTimer?.cancel();
    _errorTimer = Timer(const Duration(milliseconds: 600), () {
      if (!mounted) return;
      setState(() {
        _isError = false;
        _clearFields();
      });
      _requestFocus(0);
    });
  }

  void _clearFields() {
    for (final controller in _controllers) {
      controller.clear();
    }
  }

  Future<void> _submitPasscode(String passcode) async {
    setState(() => _submitting = true);
    try {
      await _repository.create(passcode);
      if (!mounted) return;
      await context.read<SessionCubit>().refreshProfileNow();
      if (!mounted) return;
      // Celebrate, then land home — the sheet always resolves to the passcode
      // gate having released, so any dismissal continues to the shell.
      await PasscodeSuccessSheet.show(context);
      if (!mounted) return;
      context.go(AppRoutes.home);
    } on ApiFailure catch (failure) {
      if (!mounted) return;
      setState(() => _submitting = false);
      // 409 = already set (e.g. another device). Release the gate and land home.
      if (failure.statusCode == 409) {
        await context.read<SessionCubit>().refreshProfileNow();
        if (!mounted) return;
        context.go(AppRoutes.home);
        return;
      }
      getIt<UiFeedbackService>()
          .showSnackBar(failure.message, type: FeedbackType.error);
      setState(() {
        _step = PasscodeSetupStep.create;
        _createdPasscode = '';
        _isError = false;
        _clearFields();
      });
      _requestFocus(0);
    }
  }

  void _handleBack() {
    if (!_isConfirmStep) {
      Navigator.of(context).maybePop();
      return;
    }
    setState(() {
      _step = PasscodeSetupStep.create;
      _createdPasscode = '';
      _isError = false;
      _clearFields();
    });
    _requestFocus(0);
  }

  @override
  Widget build(BuildContext context) => BondeScaffold(
    showBack: true,
    centerTitle: true,
    background: const BondeBlurBackground(),
    leading: IconButton(
      onPressed: _handleBack,
      icon: const Icon(
        Icons.arrow_back_ios_new,
        size: 16,
        color: Colors.white,
      ),
    ),
    body: SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: context.dsW(24),
        vertical: context.dsH(36),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: context.dsH(48)),
          // Shield badge header
          Center(
            child: Container(
              width: context.dsW(72),
              height: context.dsW(72),
              decoration: BoxDecoration(
                color: const Color(0xFF221E1F).withValues(alpha: 0.8),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.06),
                ),
              ),
              child: const Icon(
                Icons.lock_outline_rounded,
                size: 28,
                color: Brand.primary,
              ),
            ),
          ),
          SizedBox(height: context.dsH(32)),
          // Title & subtitle
          Center(
            child: Text(
              _isConfirmStep ? 'Confirm Passcode' : 'Create Passcode',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: context.dsSp(30),
              ),
            ),
          ),
          SizedBox(height: context.dsH(12)),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                _isConfirmStep
                    ? 'Re-enter your 4-digit passcode'
                    : 'Choose a 4-digit passcode to secure your account',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _isError ? Brand.error : Colors.white60,
                  fontSize: context.dsSp(14),
                  height: 1.4,
                ),
              ),
            ),
          ),
          SizedBox(height: context.dsH(36)),
          // 4-digit entry
          BondeOtpFields(
            controllers: _controllers,
            focusNodes: _focusNodes,
            onChanged: (_, _) {
              if (_entered.length >= 4) _handleEntry();
            },
            onSubmittedLast: _handleEntry,
          ),
          SizedBox(height: context.dsH(36)),
          // Manual continue (enabled once all 4 digits are entered)
          BondeButton.primary(
            onPressed: (_submitting || _entered.length < 4) ? null : _handleEntry,
            label: _isConfirmStep ? 'Confirm Passcode' : 'Continue',
            isLoading: _submitting,
          ),
          SizedBox(height: context.dsH(24)),
        ],
      ),
    ),
  );
}
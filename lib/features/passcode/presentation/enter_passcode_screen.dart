import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/di.dart';
import '../../../core/errors/api_failure.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/services/biometric_service.dart';
import '../../../core/services/ui_feedback_service.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/bonde_scaffold.dart';
import '../../../core/widgets/bonde_screen_background.dart';
import '../../../core/widgets/bonde_scrollable_body.dart';
import '../../../core/widgets/bonde_snackbar.dart';
import '../../auth/presentation/session_cubit.dart';
import '../data/passcode_repository.dart';

/// Re-enter the 4-digit passcode to authorise a sensitive action (e.g. before
/// a transaction), or fall back to the saved biometric scan.
///
/// Calls `POST /passcode/validate`; on success (or a passed biometric scan)
/// shows a green confirmation flash before resetting. When used as a session
/// unlock (no [onValidated] provided), the screen navigates to home after
/// success. Repeated failures surface the server's lockout message via
/// [UiFeedbackService].
class EnterPasscodeScreen extends StatefulWidget {
  const EnterPasscodeScreen({
    super.key,
    this.reason = 'Passcode is required to complete the transaction',
    this.onValidated,
  });

  /// Explanatory one-liner shown under the title.
  final String reason;

  /// Hook for the transaction flow. Not wired yet: when omitted the screen
  /// stays put after a successful validation.
  final void Function(String passcode)? onValidated;

  @override
  State<EnterPasscodeScreen> createState() => _EnterPasscodeScreenState();
}

class _EnterPasscodeScreenState extends State<EnterPasscodeScreen> {
  late final PasscodeRepository _repository;
  late final BiometricService _biometric;

  String _entered = '';
  bool _isError = false;
  bool _isSuccess = false;
  bool _submitting = false;
  Timer? _statusTimer;

  @override
  void initState() {
    super.initState();
    _repository = getIt<PasscodeRepository>();
    _biometric = getIt<BiometricService>();
  }

  @override
  void dispose() {
    _statusTimer?.cancel();
    super.dispose();
  }

  void _onKeyPress(String digit) {
    if (_entered.length >= 4 || _submitting) return;
    setState(() => _isError = false);
    setState(() => _entered += digit);
    if (_entered.length == 4) _verifyPasscode();
  }

  void _onDelete() {
    if (_entered.isEmpty || _submitting) return;
    setState(() {
      _isError = false;
      _entered = _entered.substring(0, _entered.length - 1);
    });
  }

  Future<void> _verifyPasscode() async {
    final code = _entered;
    if (code.length < 4 || _submitting) return;
    setState(() => _submitting = true);
    try {
      await _repository.validate(code);
      if (!mounted) return;
      widget.onValidated?.call(code);
      _handleValidateSuccess();
    } on ApiFailure catch (failure) {
      if (!mounted) return;
      _handleFailure(failure.message);
    }
  }

  Future<void> _onScanTap() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    _clearFeedback();
    try {
      // local_auth presents whichever biometric the user registered — face or
      // fingerprint — and treats a pass as an identity confirmation.
      final passed = await _biometric.authenticate(
        reason: 'Confirm your identity to continue',
      );
      if (!mounted) return;
      if (passed) {
        _handleValidateSuccess();
      } else {
        _handleFailure('Biometric authentication failed. Please try again.');
      }
    } catch (_) {
      if (!mounted) return;
      _handleFailure('Biometric authentication failed. Please try again.');
    }
  }

  /// Green confirmation flash (passcode or scan passed), then either releases
  /// the session and lands in the shell, or hands the passcode to the
  /// transaction flow through [EnterPasscodeScreen.onValidated].
  void _handleValidateSuccess() {
    setState(() {
      _isSuccess = true;
      _isError = false;
    });
    _statusTimer?.cancel();
    _statusTimer = Timer(const Duration(milliseconds: 600), () {
      if (!mounted) return;
      // Read before the reset: the transaction flow needs the passcode it just
      // verified, and resetting first handed it an empty string.
      final passcode = _entered;
      final onValidated = widget.onValidated;
      _resetForRetry();

      if (onValidated != null) {
        onValidated(passcode);
        return;
      }

      // No transaction attached, so this is the session unlock gate: unlocking
      // is what a restored session is waiting on before the shell opens.
      context.read<SessionCubit>().unlockPasscode();
      if (mounted) {
        context.go(AppRoutes.home);
      }
    });
  }

  void _handleFailure(String message) {
    setState(() => _isError = true);
    getIt<UiFeedbackService>().showSnackBar(message, type: FeedbackType.error);
    _statusTimer?.cancel();
    _statusTimer = Timer(const Duration(milliseconds: 600), _resetForRetry);
  }

  void _resetForRetry() {
    if (!mounted) return;
    setState(() {
      _entered = '';
      _isError = false;
      _isSuccess = false;
      _submitting = false;
    });
  }

  void _clearFeedback() {
    setState(() {
      _isError = false;
      _isSuccess = false;
    });
  }

  Color _dotColor(int index) {
    if (_isError) return Brand.error;
    if (_isSuccess) return Brand.success;
    return index < _entered.length ? Brand.primary : Colors.transparent;
  }

  Color _dotBorderColor(int index) {
    if (_isError) return Brand.error;
    if (_isSuccess) return Brand.success;
    return index < _entered.length
        ? Brand.primary
        : Colors.white.withValues(alpha: 0.38);
  }

  @override
  Widget build(BuildContext context) => BondeScaffold(
    showBack: true,
    centerTitle: true,
    background: const BondeBlurBackground(),
    leading: IconButton(
      onPressed: () => Navigator.of(context).maybePop(),
      icon: const Icon(Icons.arrow_back_ios_new, size: 16, color: Colors.white),
    ),
    // The keypad is the whole point of this screen, so it is pinned and never
    // scrolls away: [Flexible] lets the header absorb a shortfall and the
    // `Spacer` pushes the keypad to the bottom when there is room to spare.
    //
    // [IntrinsicHeight] is what makes that legal inside a scroll view — a
    // `Flexible` needs a bounded height, which a raw scroll view does not
    // provide. It is affordable here (roughly 25 widgets) and it is also the
    // safety valve: in landscape the keypad alone is taller than the body, so
    // the intrinsic height wins and the page scrolls instead of clipping.
    body: BondeScrollableBody(
      padding: EdgeInsets.symmetric(
        horizontal: context.dsW(24),
        vertical: context.dsH(24),
      ),
      child: IntrinsicHeight(
        child: Column(
          children: [
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(height: context.dsH(12)),
                  Center(
                    child: Text(
                      'Enter Passcode',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: context.dsSp(26),
                          ),
                    ),
                  ),
                  SizedBox(height: context.dsH(8)),
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        widget.reason,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _isError ? Brand.error : Colors.white70,
                          fontSize: context.dsSp(14),
                          height: 1.4,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: context.dsH(36)),
                  // 4-digit indicator dots
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      4,
                      (index) => AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        margin: EdgeInsets.symmetric(
                          horizontal: context.dsW(10),
                        ),
                        width: context.dsW(14),
                        height: context.dsW(14),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _dotColor(index),
                          border: Border.all(
                            color: _dotBorderColor(index),
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: context.dsH(36)),
                ],
              ),
            ),
            // Numeric keypad
            _buildKeypadRow(const ['1', '2', '3']),
            SizedBox(height: context.dsH(16)),
            _buildKeypadRow(const ['4', '5', '6']),
            SizedBox(height: context.dsH(16)),
            _buildKeypadRow(const ['7', '8', '9']),
            SizedBox(height: context.dsH(16)),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildScanButton(),
                _buildKeypadButton('0'),
                _buildDeleteButton(),
              ],
            ),
            SizedBox(height: context.dsH(20)),
          ],
        ),
      ),
    ),
  );

  Widget _buildKeypadRow(List<String> digits) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
    children: digits.map(_buildKeypadButton).toList(),
  );

  Widget _buildKeypadButton(String digit) => InkWell(
    onTap: () => _onKeyPress(digit),
    borderRadius: BorderRadius.circular(context.dsR(38)),
    child: Container(
      width: context.dsW(76),
      height: context.dsW(76),
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: Color(0xFF232122),
        shape: BoxShape.circle,
      ),
      child: Text(
        digit,
        style: TextStyle(
          color: Colors.white,
          fontSize: context.dsSp(28),
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );

  Widget _buildScanButton() => InkWell(
    key: const ValueKey('passcode-scan-button'),
    onTap: _onScanTap,
    borderRadius: BorderRadius.circular(context.dsR(38)),
    child: Container(
      width: context.dsW(76),
      height: context.dsW(76),
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: Color(0xFF232122),
        shape: BoxShape.circle,
      ),
      child: Image.asset(
        'assets/icons/passcode/scan.png',
        width: context.dsW(30),
        height: context.dsW(30),
      ),
    ),
  );

  Widget _buildDeleteButton() => InkWell(
    onTap: _onDelete,
    borderRadius: BorderRadius.circular(context.dsR(38)),
    child: Container(
      width: context.dsW(76),
      height: context.dsW(76),
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: Color(0xFF232122),
        shape: BoxShape.circle,
      ),
      child: Icon(
        Icons.backspace_outlined,
        color: Colors.white,
        size: context.dsSp(22),
      ),
    ),
  );
}

import 'package:flutter/material.dart';

import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/widgets/bonde_result_sheet.dart';

/// Result action sent when the sheet is closed (primary button, close X, or
/// barrier dismiss). Callers use it to decide what happens next.
enum BiometricSheetResult { primary, dismissed }

/// Success/failure bottom sheet shown after a biometric enrollment attempt.
///
/// The success variant is styled with the brand, the failure variant with the
/// danger red from the design. [onPrimaryAction] runs after the primary button
/// is tapped (the sheet is popped first).
class BiometricResultBottomSheet extends StatelessWidget {
  const BiometricResultBottomSheet({
    super.key,
    required this.isSuccess,
    required this.onPrimaryAction,
  });

  final bool isSuccess;
  final VoidCallback onPrimaryAction;

  static Future<BiometricSheetResult?> show(
    BuildContext context, {
    required bool isSuccess,
    required VoidCallback onPrimaryAction,
  }) => showModalBottomSheet<BiometricSheetResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black,
    builder: (context) => BiometricResultBottomSheet(
      isSuccess: isSuccess,
      onPrimaryAction: onPrimaryAction,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final Color primaryColor = isSuccess ? Brand.primary : _kDanger;
    final Color outerGlowColor = isSuccess
        ? const Color(0xFF38150C)
        : const Color(0xFF3B1214);

    return BondeResultSheet(
      closeButtonKey: 'biometric-sheet-close',
      icon: isSuccess ? Icons.check : Icons.close,
      iconColor: primaryColor,
      glowColor: outerGlowColor,
      title: isSuccess ? 'Biometrics Enabled' : 'Biometrics Failed',
      subtitle: isSuccess
          ? 'Bonde biometric verification setup is complete. You can now use biometric authentication to lock your app, confirm transactions, and verify account security.'
          : "We couldn't recognize your biometric profile. Please make sure your camera or sensors are clear of dirt, and that your scanning area has enough ambient light.",
      primaryLabel: isSuccess ? 'Continue' : 'Retry',
      primaryColor: primaryColor,
      securityBadge: isSuccess
          ? 'Biometrics active for secure transactions'
          : null,
      onPrimaryAction: () {
        Navigator.pop(context, BiometricSheetResult.primary);
        onPrimaryAction();
      },
      onClose: () => Navigator.pop(context, BiometricSheetResult.dismissed),
    );
  }
}

/// Danger red used for biometric failure states (from the design).
const Color _kDanger = Color(0xFFE53935);

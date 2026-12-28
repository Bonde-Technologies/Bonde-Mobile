import 'package:flutter/material.dart';

import 'package:bonde/core/theme/app_palette.dart';
import 'package:bonde/core/widgets/bonde_result_sheet.dart';

/// How the success sheet was closed. Callers always proceed to the next step
/// (the passcode is already persisted) regardless of the result.
enum PasscodeSheetResult { continuePressed, dismissed }

/// "You're All Set" bottom sheet shown once the passcode has been created and
/// persisted to the backend.
///
/// Uses the shared result-sheet chrome: a glowing brand check, the celebratory
/// copy, and a full-width primary button.
class PasscodeSuccessSheet extends StatelessWidget {
  const PasscodeSuccessSheet({super.key});

  static Future<PasscodeSheetResult?> show(BuildContext context) =>
      showModalBottomSheet<PasscodeSheetResult>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        barrierColor: Colors.black,
        builder: (context) => const PasscodeSuccessSheet(),
      );

  @override
  Widget build(BuildContext context) => BondeResultSheet(
    closeButtonKey: 'passcode-sheet-close',
    icon: Icons.check,
    iconColor: Brand.primary,
    glowColor: const Color(0xFF38150C),
    title: "You're All Set",
    subtitle:
        'Your passcode has been created. Use it to protect your account '
        'every time you log in, and approve transactions.',
    primaryLabel: 'Continue',
    primaryColor: Brand.primary,
    onPrimaryAction: () =>
        Navigator.pop(context, PasscodeSheetResult.continuePressed),
    onClose: () => Navigator.pop(context, PasscodeSheetResult.dismissed),
  );
}

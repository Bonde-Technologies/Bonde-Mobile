import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/responsive.dart';

/// How the success sheet was closed. Callers always proceed to the next step
/// (the passcode is already persisted) regardless of the result.
enum PasscodeSheetResult { continuePressed, dismissed }

/// "You're All Set" bottom sheet shown once the passcode has been created and
/// persisted to the backend.
///
/// Uses the same layout and design language as the biometric result sheet: a
/// glowing brand check, the celebratory copy, and a full-width primary button.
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
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      color: Color(0xFF1B191A),
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    padding: EdgeInsets.symmetric(
      horizontal: context.dsW(24),
      vertical: context.dsSp(20),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Align(
          alignment: Alignment.centerLeft,
          child: GestureDetector(
            key: const ValueKey('passcode-sheet-close'),
            onTap: () =>
                Navigator.pop(context, PasscodeSheetResult.dismissed),
            child: Container(
              padding: EdgeInsets.all(context.dsSp(8)),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.close,
                size: context.dsSp(18),
                color: Colors.white,
              ),
            ),
          ),
        ),
        SizedBox(height: context.dsH(12)),
        _buildBadge(context),
        SizedBox(height: context.dsH(24)),
        Text(
          "You're All Set",
          style: TextStyle(
            color: Colors.white,
            fontSize: context.dsSp(26),
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: context.dsH(12)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: context.dsW(4)),
          child: Text(
            'Your passcode has been created. Use it to protect your account '
            'every time you log in, and approve transactions.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white60,
              fontSize: context.dsSp(14),
              height: 1.45,
            ),
          ),
        ),
        SizedBox(height: context.dsH(32)),
        _buildPrimaryButton(context),
        SizedBox(height: context.dsH(12)),
      ],
    ),
  );

  Widget _buildBadge(BuildContext context) => Container(
    width: context.dsW(80),
    height: context.dsW(80),
    alignment: Alignment.center,
    decoration: const BoxDecoration(
      shape: BoxShape.circle,
      color: Color(0xFF38150C),
    ),
    child: Container(
      width: context.dsW(56),
      height: context.dsW(56),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Brand.primary,
      ),
      child: Icon(
        Icons.check,
        size: context.dsW(32),
        color: Colors.white,
      ),
    ),
  );

  Widget _buildPrimaryButton(BuildContext context) => SizedBox(
    width: double.infinity,
    height: context.dsH(54),
    child: FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: Brand.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(context.dsR(28)),
        ),
        textStyle: TextStyle(
          color: Colors.white,
          fontSize: context.dsSp(17),
          fontWeight: FontWeight.w600,
        ),
      ),
      onPressed: () =>
          Navigator.pop(context, PasscodeSheetResult.continuePressed),
      child: const Text('Continue'),
    ),
  );
}
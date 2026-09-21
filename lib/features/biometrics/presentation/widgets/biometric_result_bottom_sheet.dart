import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/responsive.dart';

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

    return Container(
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
              key: const ValueKey('biometric-sheet-close'),
              onTap: () =>
                  Navigator.pop(context, BiometricSheetResult.dismissed),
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
          _buildBadge(
            context,
            primaryColor: primaryColor,
            outerGlowColor: outerGlowColor,
          ),
          SizedBox(height: context.dsH(24)),
          Text(
            isSuccess ? 'Biometrics Enabled' : 'Biometrics Failed',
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
              isSuccess
                  ? 'Bonde biometric verification setup is complete. You can now use biometric authentication to lock your app, confirm transactions, and verify account security.'
                  : "We couldn't recognize your biometric profile. Please make sure your camera or sensors are clear of dirt, and that your scanning area has enough ambient light.",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white60,
                fontSize: context.dsSp(14),
                height: 1.45,
              ),
            ),
          ),
          SizedBox(height: context.dsH(24)),
          if (isSuccess) ...<Widget>[
            _buildSecurityBadge(context),
            SizedBox(height: context.dsH(24)),
          ],
          _buildPrimaryButton(context, primaryColor: primaryColor),
          SizedBox(height: context.dsH(12)),
        ],
      ),
    );
  }

  Widget _buildBadge(
    BuildContext context, {
    required Color primaryColor,
    required Color outerGlowColor,
  }) => Container(
    width: context.dsW(80),
    height: context.dsW(80),
    alignment: Alignment.center,
    decoration: BoxDecoration(shape: BoxShape.circle, color: outerGlowColor),
    child: Container(
      width: context.dsW(56),
      height: context.dsW(56),
      decoration: BoxDecoration(shape: BoxShape.circle, color: primaryColor),
      child: Icon(
        isSuccess ? Icons.check : Icons.close,
        size: context.dsW(32),
        color: Colors.white,
      ),
    ),
  );

  Widget _buildSecurityBadge(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(
      horizontal: context.dsW(16),
      vertical: context.dsH(14),
    ),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.05),
      borderRadius: BorderRadius.circular(context.dsR(16)),
      border: Border.all(color: Colors.white.withValues(alpha: 0.05), width: 1),
    ),
    child: Row(
      children: <Widget>[
        const Icon(Icons.lock_outline, color: Brand.primary, size: 20),
        SizedBox(width: context.dsW(12)),
        const Expanded(
          child: Text(
            'Biometrics active for secure transactions',
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _buildPrimaryButton(
    BuildContext context, {
    required Color primaryColor,
  }) => SizedBox(
    width: double.infinity,
    height: context.dsH(54),
    child: FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: primaryColor,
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
      onPressed: () {
        Navigator.pop(context, BiometricSheetResult.primary);
        onPrimaryAction();
      },
      child: Text(isSuccess ? 'Continue' : 'Retry'),
    ),
  );
}

/// Danger red used for biometric failure states (from the design).
const Color _kDanger = Color(0xFFE53935);

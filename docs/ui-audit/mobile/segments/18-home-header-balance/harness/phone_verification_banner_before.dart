import 'package:flutter/material.dart';

import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_button.dart';

/// Nudge shown on the home screen when the user's phone number is not yet verified.
///
/// This banner always appears on the dashboard unless the phone number has been
/// verified. Tapping [onVerifyPressed] navigates the user to the phone
/// verification flow. Tapping [onSkipPressed] or [onCancelPressed] dismisses
/// any modals but does NOT hide the banner — it remains shown on subsequent
/// dashboard visits until phone verification is completed.
///
/// The [onSkipPressed] and [onCancelPressed] callbacks are intentionally
/// no-ops as far as banner persistence is concerned; the banner must keep
/// appearing until the user completes phone verification.
class PhoneVerificationBanner extends StatelessWidget {
  const PhoneVerificationBanner({
    super.key,
    required this.isPhoneVerified,
    required this.onVerifyPressed,
    required this.onSkipPressed,
    required this.onCancelPressed,
  });

  /// True if the user's phone number has been verified (from the profile).
  final bool isPhoneVerified;

  /// Called when the user taps the Verify button.
  final VoidCallback onVerifyPressed;

  /// Called when the user taps Skip. Does not affect banner visibility.
  final VoidCallback onSkipPressed;

  /// Called when the user taps Cancel (back arrow). Does not affect
  /// banner visibility.
  final VoidCallback onCancelPressed;

  @override
  Widget build(BuildContext context) {
    final dsW = context.dsW;
    final dsH = context.dsH;
    final dsR = context.dsR;
    final dsSp = context.dsSp;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: dsW(12), vertical: dsH(12)),
      decoration: BoxDecoration(
        color: const Color(0xFF1B191A),
        borderRadius: BorderRadius.circular(dsR(16)),
      ),
      child: Row(
        children: [
          // Icon container using asset image
          Image.asset(
            'assets/icons/biometrics/security.png',
            width: dsR(44),
            height: dsR(44),
            color: const Color(0xFFFF4500),
            fit: BoxFit.contain,
          ),
          SizedBox(width: dsW(12)),

          // Text column
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Complete phone verification',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: dsSp(12),
                    height: 1.3,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: dsH(2)),
                Text(
                  'Confirm your contact number',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: dsSp(12),
                    height: 1.3,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),

          // Action button
          SizedBox(
            width: dsR(76),
            child: BondeButton.primary(
              label: 'Verify',
              expanded: true,
              onPressed: onVerifyPressed,
            ),
          ),
        ],
      ),
    );
  }
}

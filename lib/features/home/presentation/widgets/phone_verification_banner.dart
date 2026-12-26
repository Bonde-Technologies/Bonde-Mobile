import 'package:flutter/material.dart';

import 'home_verification_reminder.dart';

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
  Widget build(BuildContext context) => HomeVerificationReminder(
    title: 'Complete phone verification',
    subtitle: 'Confirm your contact number',
    onAction: onVerifyPressed,
    icon: Image.asset(
      'assets/icons/biometrics/security.png',
      color: const Color(0xFFFF5500),
    ),
  );
}

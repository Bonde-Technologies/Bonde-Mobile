import 'package:flutter/material.dart';

import 'home_verification_reminder.dart';

/// Nudge shown on the home screen while the account's email is unverified.
///
/// Phone verification is already a hard router gate, so email is the one flag
/// this banner can usefully surface. Callers render it conditionally on
/// `!profile.emailVerified`.
class HomeVerifyBanner extends StatelessWidget {
  const HomeVerifyBanner({
    super.key,
    this.title = 'Verify your email',
    this.subtitle = 'Receive a verification code',
    this.actionLabel = 'Verify',
    this.onAction,
    this.isLoading = false,
  });

  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback? onAction;

  /// Shows an inline spinner and blocks the tap while the request is in flight
  /// — the resend endpoint is rate limited and a double tap would lock it out.
  final bool isLoading;

  @override
  Widget build(BuildContext context) => HomeVerificationReminder(
    title: title,
    subtitle: subtitle,
    actionLabel: actionLabel,
    onAction: onAction,
    isLoading: isLoading,
    icon: const Icon(Icons.shield_outlined, color: Color(0xFFFF5500), size: 20),
  );
}

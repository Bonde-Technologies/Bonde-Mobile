import 'package:flutter/material.dart';
import 'home_verification_reminder.dart';

class KycBanner extends StatelessWidget {
  const KycBanner({super.key, required this.onAction});
  final VoidCallback onAction;
  @override
  Widget build(BuildContext context) => HomeVerificationReminder(
    title: 'Complete your verification',
    subtitle: 'Verify your banking details',
    onAction: onAction,
    icon: Image.asset(
      'assets/icons/kyc/identity.png',
      color: const Color(0xFFFF5500),
    ),
  );
}

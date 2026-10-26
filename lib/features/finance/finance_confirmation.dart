import 'package:flutter/material.dart';
import '../passcode/presentation/enter_passcode_screen.dart';

/// Financial commands require a server-verifiable passcode, not a local scan.
Future<String?> confirmFinance(
  BuildContext context, {
  String reason = 'Enter your passcode to confirm this financial action',
}) => Navigator.of(context).push<String>(
  MaterialPageRoute(
    builder: (routeContext) => EnterPasscodeScreen(
      allowBiometrics: false,
      reason: reason,
      onValidated: (passcode) => Navigator.of(routeContext).pop(passcode),
    ),
  ),
);

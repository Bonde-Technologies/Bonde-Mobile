// ignore_for_file: comment_references

import '../models/session_state.dart';
import 'app_routes.dart';

/// The ordered onboarding requirements that stand between an authenticated
/// user and the shell: email → phone → biometrics → passcode.
enum OnboardingStep { email, phone, biometrics, passcode }

extension OnboardingStepRoutes on OnboardingStep {
  /// Routes the user may legally occupy while this step is outstanding.
  ///
  /// Without these the redirect bounces the user off the very screen that is
  /// supposed to resolve the step.
  Set<String> get ownedRoutes => switch (this) {
    OnboardingStep.email => const {AppRoutes.verifyEmail},
    OnboardingStep.phone => const {
      AppRoutes.phoneVerification,
      AppRoutes.phoneOtp,
    },
    OnboardingStep.biometrics => const {
      AppRoutes.biometrics,
      AppRoutes.faceRecognition,
      AppRoutes.fingerprintScan,
    },
    OnboardingStep.passcode => const {AppRoutes.passcodeSetup},
  };

  /// Destination for this step. Only the email step needs a parameter.
  String location({String? email}) => switch (this) {
    OnboardingStep.email => email == null || email.isEmpty
        ? AppRoutes.verifyEmail
        : '${AppRoutes.verifyEmail}?email=${Uri.encodeQueryComponent(email)}',
    _ => ownedRoutes.first,
  };

  /// Whether [location] belongs to this step, ignoring query and fragment.
  ///
  /// The router compares against `state.matchedLocation` (no query) while
  /// assertions read the full URI (with query), so both forms are accepted.
  bool owns(String location) {
    final path = location.split('?').first.split('#').first;
    return ownedRoutes.any((r) => path == r || path.startsWith('$r/'));
  }
}

/// The first outstanding onboarding step, or `null` when the user may enter the
/// shell.
///
/// Steps are **independent and ordered**, not chained. The previous router
/// guarded each step with `&&` against the previous flag, so declining a single
/// optional step silently disabled every gate after it — skipping biometrics
/// (a local-only, skippable preference) let the user reach the dashboard with no
/// passcode at all, and skipping phone verification skipped biometrics too.
/// Each requirement is now judged solely on its own state.
///
/// The phone and biometrics gates remain skippable; the passcode does not.
OnboardingStep? resolveOnboardingStep({
  required bool emailVerified,
  required bool phoneVerified,
  required bool biometricEnabled,
  required bool passcodeSet,
  bool phoneVerificationSkipped = false,
  bool biometricsSkipped = false,
}) {
  if (!emailVerified) return OnboardingStep.email;
  if (!phoneVerified && !phoneVerificationSkipped) return OnboardingStep.phone;
  if (!biometricEnabled && !biometricsSkipped) return OnboardingStep.biometrics;
  if (!passcodeSet) return OnboardingStep.passcode;
  return null;
}

/// [resolveOnboardingStep] for a hydrated session user.
OnboardingStep? resolveOnboardingStepForUser(
  AuthUserData user, {
  required bool phoneVerificationSkipped,
  required bool biometricsSkipped,
}) => resolveOnboardingStep(
  emailVerified: user.isEmailVerified,
  phoneVerified: user.isPhoneVerified,
  biometricEnabled: user.isBiometricEnabled,
  passcodeSet: user.isPasscodeSet,
  phoneVerificationSkipped: phoneVerificationSkipped,
  biometricsSkipped: biometricsSkipped,
);

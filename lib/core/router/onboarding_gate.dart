// ignore_for_file: comment_references

import '../models/session_state.dart';
import 'app_routes.dart';

/// The ordered onboarding requirements that stand between an authenticated
/// user and the shell: passcode → email → phone.
enum OnboardingStep { passcode, email, phone }

extension OnboardingStepRoutes on OnboardingStep {
  /// Routes the user may legally occupy while this step is outstanding.
  ///
  /// Without these the redirect bounces the user off the very screen that is
  /// supposed to resolve the step.
  Set<String> get ownedRoutes => switch (this) {
    OnboardingStep.passcode => const {AppRoutes.passcodeSetup},
    OnboardingStep.email => const {AppRoutes.verifyEmail},
    OnboardingStep.phone => const {
      AppRoutes.phoneVerification,
      AppRoutes.phoneOtp,
    },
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
/// Steps are **independent and ordered**, not chained.
///
/// Biometrics used to sit between phone and passcode. It is not a gate any
/// more: the passcode is the only local credential the flow collects, and a
/// biometric enrollment prompt is something the user opts into from settings
/// rather than being forced through on a cold start.
OnboardingStep? resolveOnboardingStep({
  required bool emailVerified,
  required bool phoneVerified,
  required bool passcodeSet,
  bool phoneVerificationSkipped = false,
}) {
  if (!passcodeSet) return OnboardingStep.passcode;
  if (!emailVerified) return OnboardingStep.email;
  if (!phoneVerified && !phoneVerificationSkipped) return OnboardingStep.phone;
  return null;
}

/// [resolveOnboardingStep] for a hydrated session user.
OnboardingStep? resolveOnboardingStepForUser(
  AuthUserData user, {
  required bool phoneVerificationSkipped,
}) => resolveOnboardingStep(
  emailVerified: user.isEmailVerified,
  phoneVerified: user.isPhoneVerified,
  passcodeSet: user.isPasscodeSet,
  phoneVerificationSkipped: phoneVerificationSkipped,
);

// ignore_for_file: comment_references

import '../models/session_state.dart';
import 'app_routes.dart';

/// Routes that belong to the phone verification flow.
///
/// Phone verification is **not** an onboarding step: it is only ever requested
/// by registration, and afterwards is surfaced by the home dashboard banner
/// rather than a redirect. These routes are still excluded from the step gate so
/// an outstanding *email* step cannot bounce the user off mid-verification.
const Set<String> kPhoneVerificationRoutes = {
  AppRoutes.phoneVerification,
  AppRoutes.phoneOtp,
};

/// The ordered onboarding requirements that stand between an authenticated
/// user and the shell: passcode → email.
enum OnboardingStep { passcode, email }

extension OnboardingStepRoutes on OnboardingStep {
  /// Routes the user may legally occupy while this step is outstanding.
  ///
  /// Without these the redirect bounces the user off the very screen that is
  /// supposed to resolve the step.
  Set<String> get ownedRoutes => switch (this) {
    OnboardingStep.passcode => const {AppRoutes.passcodeSetup},
    OnboardingStep.email => const {AppRoutes.verifyEmail},
  };

  /// Destination for this step. Only the email step needs a parameter.
  String location({String? email}) => switch (this) {
    OnboardingStep.email =>
      email == null || email.isEmpty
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
/// shell — **or when the data needed to decide has not arrived yet**.
///
/// Steps are **independent and ordered**, not chained: declining the email step
/// must not switch off anything after it.
///
/// Phone verification is deliberately absent from this list. It is requested by
/// registration only; a returning user who has not verified their phone is
/// routed to the shell and nudged by the dashboard banner instead.
///
/// Biometrics is deliberately not a step. It is a one-time prompt fired after a
/// successful passcode setup, not a redirect rule — see `PasscodeSetupScreen`.
/// Gating on it here is what previously made it reappear on every cold start.
///
/// [passcodeSet] and [user] are nullable because the boot hydrates in two
/// stages. `null` means "not known yet", and claiming no step is the only safe
/// reading: treating it as `false` would route a fully-onboarded user into
/// `/passcode-setup` on every launch.
OnboardingStep? resolveOnboardingStep({
  required bool? passcodeSet,
  required bool? emailVerified,
}) {
  if (passcodeSet == false) return OnboardingStep.passcode;
  // Nothing below is trustworthy until the passcode question is answered.
  if (passcodeSet != true) return null;
  // The profile is still in flight. Claiming the email step here would route to
  // `/verify-email` with no address to send a code to.
  if (emailVerified == null) return null;

  if (!emailVerified) return OnboardingStep.email;
  return null;
}

/// [resolveOnboardingStep] for the current shape of the session.
OnboardingStep? resolveOnboardingStepForSession({
  required bool? passcodeSet,
  required AuthUserData? user,
}) => resolveOnboardingStep(
  passcodeSet: passcodeSet,
  emailVerified: user?.isEmailVerified,
);

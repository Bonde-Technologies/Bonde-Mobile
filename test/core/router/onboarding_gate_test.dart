import 'package:bonde/core/models/session_state.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/router/onboarding_gate.dart';
import 'package:flutter_test/flutter_test.dart';

/// Resolves with every requirement already satisfied. Individual tests override
/// exactly the flag they are about so an unrelated change cannot mask it.
///
/// `passcodeSet` is nullable on purpose — see the pending-hydration group below.
OnboardingStep? resolve({
  bool emailVerified = true,
  bool phoneVerified = true,
  bool? passcodeSet = true,
  bool phoneVerificationSkipped = false,
}) => resolveOnboardingStep(
  emailVerified: emailVerified,
  phoneVerified: phoneVerified,
  passcodeSet: passcodeSet,
  phoneVerificationSkipped: phoneVerificationSkipped,
);

void main() {
  group('resolveOnboardingStep', () {
    test('is null once every requirement is met', () {
      expect(resolve(), isNull);
    });

    test('reports each outstanding requirement in canonical order', () {
      expect(resolve(passcodeSet: false), OnboardingStep.passcode);
      expect(resolve(emailVerified: false), OnboardingStep.email);
      expect(resolve(phoneVerified: false), OnboardingStep.phone);
    });

    test('email verification outranks every later step', () {
      expect(
        resolve(
          emailVerified: false,
          phoneVerified: false,
          passcodeSet: true,
        ),
        OnboardingStep.email,
      );
    });

    test('phone verification comes after earlier steps', () {
      expect(
        resolve(
          phoneVerified: false,
          passcodeSet: true,
          emailVerified: true,
        ),
        OnboardingStep.phone,
      );
    });
  });

  // The gate used to be a chain of guards, each `&&`-ed against the previous
  // flag. Declining one optional step therefore switched off every gate after
  // it, which is what let a user reach the dashboard with no passcode at all.
  group('skipping a step does not disable the ones after it', () {
    test('a user with no passcode is sent to setup, not past it', () {
      expect(resolve(passcodeSet: false), OnboardingStep.passcode);
    });

    test('skipping phone verification skips the phone step', () {
      expect(
        resolve(
          phoneVerified: false,
          passcodeSet: true,
          emailVerified: true,
          phoneVerificationSkipped: true,
        ),
        isNull,
      );
    });

    test('skipping the phone step still forces earlier requirements', () {
      expect(
        resolve(
          phoneVerified: false,
          passcodeSet: false,
          phoneVerificationSkipped: true,
        ),
        OnboardingStep.passcode,
      );
    });

    test('a skip cannot suppress the email step', () {
      expect(
        resolve(
          emailVerified: false,
          phoneVerified: false,
          phoneVerificationSkipped: true,
        ),
        OnboardingStep.email,
      );
    });

    test('biometrics are no longer a gate at all', () {
      // Enrollment is an opt-in from settings, so a device without a
      // registered biometric must still resolve a fully-onboarded user to the
      // shell rather than demanding an enrollment screen on a cold start.
      // The offer is driven by the persisted per-device flag in
      // PasscodeSetupScreen, not by anything in the session.
      const user = AuthUserData(
        id: 'u1',
        email: 'a@b.co',
        isEmailVerified: true,
        isPhoneVerified: true,
      );

      expect(
        resolveOnboardingStepForSession(
          passcodeSet: true,
          user: user,
          phoneVerificationSkipped: false,
        ),
        isNull,
      );
    });
  });

  // `null` is not `false`, and it is emphatically not `true` either. These
  // windows open on every single cold start, between the token read and
  // whichever network call is still in flight.
  //
  // The resolver must claim no step while a question is unanswered, because the
  // router's parking behaviour is what holds the user: returning
  // `OnboardingStep.passcode` would push every launching user into
  // `/passcode-setup` for a passcode they already have, and returning `null`
  // *after* defaulting the unknown to `true` is how an unhydrated user used to
  // get waved straight into the shell.
  group('pending hydration is not a satisfied requirement', () {
    test('an unknown passcode state claims no step', () {
      expect(resolve(passcodeSet: null), isNull);
    });

    test('an unknown passcode state does not fall through to email', () {
      expect(resolve(passcodeSet: null, emailVerified: false), isNull);
    });

    test('an unknown passcode state is not repaired by skipping the phone', () {
      expect(
        resolve(passcodeSet: null, phoneVerificationSkipped: true),
        isNull,
      );
    });

    test('an unknown passcode state outranks a known unmet email step', () {
      // Ordering must not leak: while the passcode question is open, nothing
      // below it may be decided.
      expect(
        resolve(passcodeSet: null, emailVerified: false, phoneVerified: false),
        isNull,
      );
    });

    test('a known-unset passcode is still reported without a profile', () {
      // The profile may still be loading, but this answer is already in hand.
      expect(
        resolveOnboardingStepForSession(
          passcodeSet: false,
          user: null,
          phoneVerificationSkipped: false,
        ),
        OnboardingStep.passcode,
      );
    });

    test('the session resolver waits when the passcode state is unknown', () {
      expect(
        resolveOnboardingStepForSession(
          passcodeSet: null,
          user: null,
          phoneVerificationSkipped: false,
        ),
        isNull,
      );
    });

    test('the session resolver waits when only the profile is missing', () {
      expect(
        resolveOnboardingStepForSession(
          passcodeSet: true,
          user: null,
          phoneVerificationSkipped: false,
        ),
        isNull,
      );
    });
  });

  group('OnboardingStep.owns', () {
    test('each step owns its own screens', () {
      expect(OnboardingStep.email.owns(AppRoutes.verifyEmail), isTrue);
      expect(OnboardingStep.phone.owns(AppRoutes.phoneVerification), isTrue);
      expect(OnboardingStep.phone.owns(AppRoutes.phoneOtp), isTrue);

      expect(OnboardingStep.passcode.owns(AppRoutes.passcodeSetup), isTrue);
    });

    test('a step does not claim another step\'s screens', () {
      expect(OnboardingStep.email.owns(AppRoutes.phoneOtp), isFalse);

      expect(OnboardingStep.passcode.owns(AppRoutes.home), isFalse);
    });

    test('ignores query parameters and fragments', () {
      // The router compares `matchedLocation` (no query) while assertions read
      // the full URI, so both forms have to resolve to the same step.
      expect(
        OnboardingStep.phone.owns('${AppRoutes.phoneOtp}?phone=%2B234801'),
        isTrue,
      );
      expect(
        OnboardingStep.email.owns('${AppRoutes.verifyEmail}?email=a@b.com'),
        isTrue,
      );
    });
  });

  group('OnboardingStep.location', () {
    test('passes the address along to email verification', () {
      expect(
        OnboardingStep.email.location(email: 'amina@bonde.app'),
        '${AppRoutes.verifyEmail}?email=amina%40bonde.app',
      );
    });

    test('omits an empty address rather than sending a blank query', () {
      expect(OnboardingStep.email.location(), AppRoutes.verifyEmail);
      expect(OnboardingStep.email.location(email: ''), AppRoutes.verifyEmail);
    });

    test('the remaining steps are parameterless', () {
      expect(OnboardingStep.phone.location(), AppRoutes.phoneVerification);
      expect(OnboardingStep.passcode.location(), AppRoutes.passcodeSetup);
    });
  });
}

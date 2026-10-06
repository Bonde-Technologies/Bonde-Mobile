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
  bool? passcodeSet = true,
}) => resolveOnboardingStep(
  emailVerified: emailVerified,
  passcodeSet: passcodeSet,
);

void main() {
  group('resolveOnboardingStep', () {
    test('is null once every requirement is met', () {
      expect(resolve(), isNull);
    });

    test('reports each outstanding requirement in canonical order', () {
      expect(resolve(passcodeSet: false), OnboardingStep.passcode);
      expect(resolve(emailVerified: false), OnboardingStep.email);
    });

    // Phone verification is not a gate. A returning user whose phone is
    // unverified reaches the shell and is nudged by the dashboard banner; the
    // router must never redirect them back into verification.
    test('an unverified phone never claims a step', () {
      expect(resolve(), isNull);
    });
  });

  // The gate used to be a chain of guards, each `&&`-ed against the previous
  // flag. Declining one optional step therefore switched off every gate after
  // it, which is what let a user reach the dashboard with no passcode at all.
  group('skipping a step does not disable the ones after it', () {
    test('a user with no passcode is sent to setup, not past it', () {
      expect(resolve(passcodeSet: false), OnboardingStep.passcode);
    });

    test('there is no phone step left to skip', () {
      // There is deliberately no skip flag any more. The phone is either
      // verified or it is not, and in the latter case the dashboard banner
      // keeps asking on every visit.
      expect(resolve(passcodeSet: true, emailVerified: true), isNull);
    });

    test('an unverified phone does not suppress the email step', () {
      const unverifiedPhone = AuthUserData(
        id: 'u1',
        email: 'a@b.co',
        isEmailVerified: false,
        isPhoneVerified: false,
      );

      expect(
        resolveOnboardingStepForSession(
          passcodeSet: true,
          user: unverifiedPhone,
        ),
        OnboardingStep.email,
      );
    });

    test('an unverified phone does not suppress the passcode step', () {
      const unverifiedPhone = AuthUserData(
        id: 'u1',
        email: 'a@b.co',
        isEmailVerified: true,
        isPhoneVerified: false,
      );

      expect(
        resolveOnboardingStepForSession(
          passcodeSet: false,
          user: unverifiedPhone,
        ),
        OnboardingStep.passcode,
      );
    });

    test(
      'a verified-email user with an unverified phone reaches the shell',
      () {
        // The whole point: no redirect, no trap. The banner is the only prompt.
        const unverifiedPhone = AuthUserData(
          id: 'u1',
          email: 'a@b.co',
          isEmailVerified: true,
          isPhoneVerified: false,
        );

        expect(
          resolveOnboardingStepForSession(
            passcodeSet: true,
            user: unverifiedPhone,
          ),
          isNull,
        );
      },
    );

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
        resolveOnboardingStepForSession(passcodeSet: true, user: user),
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

    test('an unknown passcode state outranks a known unmet email step', () {
      // Ordering must not leak: while the passcode question is open, nothing
      // below it may be decided.
      expect(resolve(passcodeSet: null, emailVerified: false), isNull);
    });

    test('a known-unset passcode is still reported without a profile', () {
      // The profile may still be loading, but this answer is already in hand.
      expect(
        resolveOnboardingStepForSession(passcodeSet: false, user: null),
        OnboardingStep.passcode,
      );
    });

    test('the session resolver waits when the passcode state is unknown', () {
      expect(
        resolveOnboardingStepForSession(passcodeSet: null, user: null),
        isNull,
      );
    });

    test('the session resolver waits when only the profile is missing', () {
      expect(
        resolveOnboardingStepForSession(passcodeSet: true, user: null),
        isNull,
      );
    });
  });

  group('OnboardingStep.owns', () {
    test('each step owns its own screens', () {
      expect(OnboardingStep.email.owns(AppRoutes.verifyEmail), isTrue);
      expect(OnboardingStep.passcode.owns(AppRoutes.passcodeSetup), isTrue);
    });

    test('a step does not claim another step\'s screens', () {
      expect(OnboardingStep.email.owns(AppRoutes.home), isFalse);
      expect(OnboardingStep.passcode.owns(AppRoutes.home), isFalse);
    });

    test('no step claims the phone verification screens', () {
      // They are not steps any more, so they must not be mistaken for one.
      // `app_router` excludes them from the gate explicitly instead.
      for (final step in OnboardingStep.values) {
        expect(step.owns(AppRoutes.phoneVerification), isFalse);
        expect(step.owns(AppRoutes.phoneOtp), isFalse);
      }
    });

    test('ignores query parameters and fragments', () {
      // The router compares `matchedLocation` (no query) while assertions read
      // the full URI, so both forms have to resolve to the same step.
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

    test('the remaining step is parameterless', () {
      expect(OnboardingStep.passcode.location(), AppRoutes.passcodeSetup);
    });
  });
}

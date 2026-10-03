import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/router/onboarding_gate.dart';
import 'package:flutter_test/flutter_test.dart';

/// Resolves with every requirement already satisfied. Individual tests override
/// exactly the flag they are about so an unrelated change cannot mask it.
OnboardingStep? resolve({
  bool emailVerified = true,
  bool phoneVerified = true,
  bool biometricEnabled = true,
  bool passcodeSet = true,
  bool phoneVerificationSkipped = false,
  bool biometricsSkipped = false,
}) => resolveOnboardingStep(
  emailVerified: emailVerified,
  phoneVerified: phoneVerified,
  biometricEnabled: biometricEnabled,
  passcodeSet: passcodeSet,
  phoneVerificationSkipped: phoneVerificationSkipped,
  biometricsSkipped: biometricsSkipped,
);

void main() {
  group('resolveOnboardingStep', () {
    test('is null once every requirement is met', () {
      expect(resolve(), isNull);
    });

    test('reports each outstanding requirement in canonical order', () {
      expect(resolve(emailVerified: false), OnboardingStep.email);
      expect(resolve(phoneVerified: false), OnboardingStep.phone);
      expect(resolve(biometricEnabled: false), OnboardingStep.biometrics);
      expect(resolve(passcodeSet: false), OnboardingStep.passcode);
    });

    test('email verification outranks every later step', () {
      expect(
        resolve(
          emailVerified: false,
          phoneVerified: false,
          biometricEnabled: false,
          passcodeSet: false,
        ),
        OnboardingStep.email,
      );
    });

    test('phone verification outranks biometrics and passcode', () {
      expect(
        resolve(
          phoneVerified: false,
          biometricEnabled: false,
          passcodeSet: false,
        ),
        OnboardingStep.phone,
      );
    });

    test('biometrics outrank the passcode', () {
      expect(
        resolve(biometricEnabled: false, passcodeSet: false),
        OnboardingStep.biometrics,
      );
    });
  });

  // The gate used to be a chain of guards, each `&&`-ed against the previous
  // flag. Declining one optional step therefore switched off every gate after
  // it, which is what let a user reach the dashboard with no passcode at all.
  group('skipping a step does not disable the ones after it', () {
    test('skipping biometrics still forces the passcode', () {
      expect(
        resolve(
          biometricEnabled: false,
          passcodeSet: false,
          biometricsSkipped: true,
        ),
        OnboardingStep.passcode,
      );
    });

    test('skipping phone verification still forces biometrics', () {
      expect(
        resolve(
          phoneVerified: false,
          biometricEnabled: false,
          passcodeSet: false,
          phoneVerificationSkipped: true,
        ),
        OnboardingStep.biometrics,
      );
    });

    test('skipping both optional steps still forces the passcode', () {
      expect(
        resolve(
          phoneVerified: false,
          biometricEnabled: false,
          passcodeSet: false,
          phoneVerificationSkipped: true,
          biometricsSkipped: true,
        ),
        OnboardingStep.passcode,
      );
    });

    test('a skip only ever suppresses its own step', () {
      // Phone skipped, everything else already done.
      expect(
        resolve(phoneVerified: false, phoneVerificationSkipped: true),
        isNull,
      );
      // Biometrics skipped, everything else already done.
      expect(
        resolve(biometricEnabled: false, biometricsSkipped: true),
        isNull,
      );
    });

    test('a skip cannot suppress the email step', () {
      expect(
        resolve(
          emailVerified: false,
          phoneVerified: false,
          phoneVerificationSkipped: true,
          biometricsSkipped: true,
        ),
        OnboardingStep.email,
      );
    });
  });

  group('OnboardingStep.owns', () {
    test('each step owns its own screens', () {
      expect(OnboardingStep.email.owns(AppRoutes.verifyEmail), isTrue);
      expect(OnboardingStep.phone.owns(AppRoutes.phoneVerification), isTrue);
      expect(OnboardingStep.phone.owns(AppRoutes.phoneOtp), isTrue);
      expect(OnboardingStep.biometrics.owns(AppRoutes.biometrics), isTrue);
      expect(
        OnboardingStep.biometrics.owns(AppRoutes.faceRecognition),
        isTrue,
      );
      expect(
        OnboardingStep.biometrics.owns(AppRoutes.fingerprintScan),
        isTrue,
      );
      expect(OnboardingStep.passcode.owns(AppRoutes.passcodeSetup), isTrue);
    });

    test('a step does not claim another step\'s screens', () {
      expect(OnboardingStep.email.owns(AppRoutes.phoneOtp), isFalse);
      expect(OnboardingStep.phone.owns(AppRoutes.biometrics), isFalse);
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
      expect(OnboardingStep.biometrics.location(), AppRoutes.biometrics);
      expect(OnboardingStep.passcode.location(), AppRoutes.passcodeSetup);
    });
  });
}

/// Platform evidence, never inferred from a user's selected illustration.
enum BiometricModality { face, fingerprint, device }

enum BiometricIssue {
  notReady,
  methodChanged,
  noHardware,
  notEnrolled,
  unavailable,
  canceled,
  temporaryLockout,
  lockedOut,
  busy,
  notRecognized,
  saveFailed,
}

class BiometricCapability {
  const BiometricCapability({this.modalities = const {}, this.issue});
  final Set<BiometricModality> modalities;
  final BiometricIssue? issue;
  bool get ready => issue == null && modalities.isNotEmpty;
}

class BiometricOutcome {
  const BiometricOutcome.success() : issue = null;
  const BiometricOutcome.failure(BiometricIssue failure) : issue = failure;
  final BiometricIssue? issue;
  bool get succeeded => issue == null;
}

extension BiometricIssueGuidance on BiometricIssue {
  bool get retryable => switch (this) {
    BiometricIssue.unavailable ||
    BiometricIssue.canceled ||
    BiometricIssue.busy ||
    BiometricIssue.notRecognized ||
    BiometricIssue.saveFailed => true,
    _ => false,
  };
  bool get neutral =>
      this == BiometricIssue.notReady ||
      this == BiometricIssue.methodChanged ||
      this == BiometricIssue.canceled ||
      this == BiometricIssue.notEnrolled ||
      this == BiometricIssue.noHardware;
  String get title => switch (this) {
    BiometricIssue.notReady => 'Check Device Biometrics',
    BiometricIssue.methodChanged => 'Available Method Changed',
    BiometricIssue.noHardware => 'Biometrics Not Available',
    BiometricIssue.notEnrolled => 'Set Up Device Biometrics',
    BiometricIssue.unavailable => 'Biometrics Unavailable',
    BiometricIssue.canceled => 'Verification Canceled',
    BiometricIssue.temporaryLockout => 'Try Again Later',
    BiometricIssue.lockedOut => 'Biometrics Locked',
    BiometricIssue.busy => 'Verification in Progress',
    BiometricIssue.notRecognized => 'Verification Not Completed',
    BiometricIssue.saveFailed => 'Could Not Finish Setup',
  };
  String get message => switch (this) {
    BiometricIssue.notReady =>
      'Your device is not reporting an available biometric. Add or enable biometrics in device Settings. If they are locked, unlock your device with its PIN or passcode, then return and check again.',
    BiometricIssue.methodChanged =>
      'The selected method is no longer reported by your device. Return to setup to check the available options.',
    BiometricIssue.noHardware =>
      'This device does not currently support biometric verification. You can keep using your Bonde passcode.',
    BiometricIssue.notEnrolled =>
      'Add a face or fingerprint in your device’s Settings, then return to Bonde and check again. Your Bonde passcode remains available.',
    BiometricIssue.unavailable =>
      'Your device’s biometric service is unavailable. Check your device settings and try again when it is available.',
    BiometricIssue.canceled =>
      'Device verification was canceled. Biometrics have not been enabled. You can try again or return to setup.',
    BiometricIssue.temporaryLockout =>
      'Your device has temporarily locked biometric verification after several attempts. Wait before trying again, or use your Bonde passcode.',
    BiometricIssue.lockedOut =>
      'Unlock your device using its PIN, pattern or passcode to restore biometrics, then return to Bonde and check again.',
    BiometricIssue.busy =>
      'A device verification is active or still closing. Finish or dismiss any open prompt, then try again.',
    BiometricIssue.notRecognized =>
      'Your device did not confirm biometric verification. Follow the guidance in your device’s prompt and try again.',
    BiometricIssue.saveFailed =>
      'Device verification completed, but Bonde could not finish saving setup. Check your connection and try again.',
  };
  String get action => retryable
      ? (this == BiometricIssue.canceled ? 'Try Again' : 'Retry')
      : 'Back to Setup';
}

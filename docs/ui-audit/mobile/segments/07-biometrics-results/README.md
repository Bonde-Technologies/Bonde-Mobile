# Biometrics success and failure result sheets

Branch: `feat/mobile-figma-ui-remediation`; baseline: `0368b78`. [Gallery](review.html) · [Exact checks](review.json) · [Next native plan](../../next-fix-biometrics-native.md).

The 416 before findings and archived sheet/scan source are preserved in before/ and harness/. Both success/failure variants are captured over actual synthetic Face/Fingerprint scan states. Baseline repeated-primary reproduction confirms callback duplication and owner-route removal. Shared passcode result chrome is unchanged.

Run from the mobile repository:

```sh
flutter test --no-pub test/features/biometrics test/features/passcode/passcode_setup_screen_test.dart test/core/services/biometric_service_test.dart test/core/router
flutter test --no-pub docs/ui-audit/mobile/segments/07-biometrics-results/harness/before_settlement_test.dart
flutter test --no-pub docs/ui-audit/mobile/segments/07-biometrics-results/harness/captures_test.dart
flutter test --no-pub --dart-define=PHASE=after docs/ui-audit/mobile/segments/07-biometrics-results/harness/captures_test.dart
flutter analyze --no-pub
flutter build apk --debug --flavor dev --target lib/main.dart --no-pub
```

Native target: harness/native_preview.dart; checks: harness/native_checks.py with ADB/ANDROID_SERIAL. Preview preferences are in memory, service results synthetic and the API mock constructs no network client. No actual authentication, secure-store enable, account or server enrollment occurs. Contact sheets arrange actual captures without reconstruction.

Ten representative configurations do not certify every device. Native capability/prompt/error handling, iOS/physical devices and server/local reconciliation remain pending. Review the next-fix details before proceeding.

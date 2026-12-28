# Face and Fingerprint scan review

Branch: `feat/mobile-figma-ui-remediation`; baseline: `0c8f062`. [Gallery](review.html) · [Exact checks](review.json) · [Next result-sheet fix](../../next-fix-biometrics-results.md).

Before source and 410 canonical findings are preserved in harness/ and before/. Figma references/assets and hashes are recorded in review.json. Portrait and fine-line fingerprint were exported from the supplied design, with no generated substitute. Contact sheets arrange actual captures without reconstructing screens.

The shared scan coordinator owns one attempt, visibility, late replies, retry and Back. OS confirmation stays required. Once an authorized server/local commit starts, Back is blocked until settlement; forced disposal prevents subsequent local enable, but report/local compensation remains BIO-034. Result styling and native service/capability code are unchanged. The portrait is an illustration, not a live camera feed.

Run from the mobile repository:

```sh
flutter test --no-pub test/features/biometrics test/features/passcode/passcode_setup_screen_test.dart test/core/services/biometric_service_test.dart test/core/router
flutter test --no-pub docs/ui-audit/mobile/segments/06-biometrics-scans/harness/captures_test.dart
flutter test --no-pub --dart-define=PHASE=after docs/ui-audit/mobile/segments/06-biometrics-scans/harness/captures_test.dart
flutter analyze --no-pub
flutter build apk --debug --flavor dev --target lib/main.dart --no-pub
```

Native preview: harness/native_preview.dart; checks: harness/native_checks.py with ADB/ANDROID_SERIAL set to the isolated emulator. Availability remains pending and authentication/enrollment throw if invoked; no real API client is constructed. Ten representative configurations do not certify every device. Actual OS capability/authentication, account/provider enrollment, physical devices and iOS remain pending.

Review the result-sheet plan before starting it. Further native work includes BIO-020,023–025,034.

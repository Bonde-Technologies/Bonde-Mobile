# Biometrics setup and modality cards

Branch: `feat/mobile-figma-ui-remediation`; baseline: `9bd738c`. [Review gallery](review.html), [exact checks](review.json), [next scan fix](../../next-fix-biometrics-scan.md).

Before source and 407 canonical findings are preserved in harness/ and before/. No global theme, scan/result/native-service code was changed. Existing per-device offered-flag ownership remains in the passcode caller. Selection/Back/decline do not authenticate, enroll, report metadata or write preferences.

Reinspection: plain setup 408-18872; alternate permission 356-10011 deferred. Setup text uses Geist, card title/description/badge use Inter per measured Figma properties. Inter is bundled from Google Fonts under SIL OFL; license and source URLs are recorded in review.json.

Run from the mobile repository:

```sh
flutter test --no-pub test/features/biometrics test/features/passcode/passcode_setup_screen_test.dart test/core/services/biometric_service_test.dart test/core/router
flutter test --no-pub docs/ui-audit/mobile/segments/05-biometrics-setup/harness/captures_test.dart
flutter test --no-pub --dart-define=PHASE=after docs/ui-audit/mobile/segments/05-biometrics-setup/harness/captures_test.dart
flutter analyze --no-pub
flutter build apk --debug --flavor dev --target lib/main.dart --no-pub
```

Native preview target: harness/native_preview.dart; native script: harness/native_checks.py. Set ADB/ANDROID_SERIAL for the isolated emulator. Scan destinations are inert labels; no real biometric prompt/account/API/enrollment is used. Matched contact sheets arrange actual screenshots without reconstructing screens.

Ten representative configurations do not certify every possible device. Actual OS capability/authentication/enrollment, iOS runtime and physical devices remain later checks. Review the next-fix details before starting scan UI.

# Email and Phone Verification review

Implementation and evidence are on `feat/mobile-figma-ui-remediation`. Before snapshots were taken from `814abbf`; earlier findings remain unchanged in `before/master-findings.json`. See [review.html](review.html) for the matched before/after gallery and [review.json](review.json) for exact checks and limitations.

The implementation follows the four Figma verification frames while preserving the actual four-digit email and six-digit SMS contracts, token requirement, MFA and session gates. Existing optional phone Skip remains. New findings VFY-018–025 cover response confirmation, resend state, paste/autofill, safe handoff/exits, formatted international numbers, invalid links and foreground profile-refresh failure.

The capture matrix checks nine representative sizes, notch insets, landscape, foldable widths and large text; focused tests also check small screens with keyboards and 200% text. Widget RichText in before captures can use fallback glyphs because the old styles omitted a font family. Actual Android screenshots show platform typography. Contact sheets arrange original captures without reconstructing screens.

The isolated Android preview uses synthetic data and in-memory responses. It does not construct API/session clients or operate on real accounts, email/SMS delivery or verification. Native keyboard flows, correction, back and Skip are checked in that preview. Real provider delivery/expiry, physical devices and iOS runtime remain unverified.

Run from the mobile repository:

```sh
flutter test --no-pub test/features/auth test/core/router
flutter test --no-pub --dart-define=PHASE=after docs/ui-audit/mobile/segments/04-email-phone-verification/harness/captures_test.dart
flutter analyze --no-pub
flutter build apk --debug --flavor dev --target lib/main.dart --no-pub
```

Native preview: `harness/native_preview.dart`; capture/flow scripts: `harness/verification_native_checks.py` and `harness/verification_native_flow.py`. Set `ADB` and `ANDROID_SERIAL` to the intended isolated emulator.

Next: [Biometrics: all 26 gaps, proposed changes, decisions and acceptance checks](../../next-segment-biometrics.md). No Biometrics changes are included. Review the verification images and next-fix details before proceeding.

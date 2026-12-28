# Forgot Password review

Branch: `feat/mobile-figma-ui-remediation`, based on `main` at `3c33f75`. Earlier UI work and the audit are saved in `27bcb20`; continue future mobile UI work on this branch.

Open `review.html` for native and widget before/after comparisons, every responsive state and the recorded fixes. `review.json` contains exact checks, intentional reference corrections and runtime limits. The master audit preserves all392 earlier records and adds7 recovery findings. AUTH-R01 tracks a related entry-form validation follow-up separately.

- `before/`, `after/`: actual Flutter widget renders with matching configuration and synthetic data.
- `native/`: Android before/after, keyboard, partial-code and simulated-success evidence.
- `harness/`: preserved original screens, responsive capture harness and isolated native preview with in-memory responses.
- `*-comparison.png`: contact sheets of actual screenshots; no app pixels synthesized.

Before OTP widget RichText can show the test renderer's fallback glyphs because the old source omitted a font family. Native pairs show actual Android before/after typography.

No real email, account or credential operation was performed. iOS runtime, physical devices and live OTP delivery/expiry remain unverified.

Run captures from the mobile repo using the commands in `docs/ui-audit/README.md`. The native helpers expect an isolated emulator (`ANDROID_SERIAL`, default `emulator-5554`) and `adb` on PATH or in `ADB`. They launch only the offline preview. Build it with:

```sh
flutter build apk --debug --no-pub --flavor dev --target docs/ui-audit/mobile/segments/03-forgot-password/harness/native_preview.dart
```

After native preview work, restore the normal app artifact with `flutter build apk --debug --no-pub --flavor dev`.

# Next fix: Native Biometrics capability, prompt and enrollment flows

Status: **capability/error-state implementation complete; visual review pending**. [Review this batch](segments/08-biometrics-capability/review.html). [Next: prompt sequence and cancellation](next-fix-biometrics-prompt.md). Later enrollment consistency and platform/device checks remain pending. Original pre-fix scope below is retained for history. Stay on `feat/mobile-figma-ui-remediation`.

Latest: [Prompt timing/cancellation implementation review](segments/09-biometrics-prompt/review.html). [Next: enrollment consistency/recovery](next-fix-biometrics-enrollment.md). Actual OS-window verification remains pending explicit approval for a disposable emulator enrollment setup.

Latest approved status: [Genuine Android timing/cancellation verified, including BIO-039 cleanup fix](segments/09-biometrics-prompt/native-os/review.html). [Next: enrollment consistency/recovery](next-fix-biometrics-enrollment.md). Physical Android/iOS remain pending. Earlier scope notes below are historical.

## Proposed small parts

1. **Start with capability and error states (BIO-023,024):** typed supported/enrolled/outcome information, honest method choices, unavailable/not-enrolled/cancel/lockout guidance and settings-return refresh. This is the recommended next reviewable fix.
2. **Prompt sequence and cancellation (BIO-020,021):** actual OS prompt timing relative to setup/preparation, background/resume/exit behavior and consistent retry. Resolve the conflicting permission variant without drawing a fake system dialog.
3. **Enrollment consistency (BIO-034):** server/local ordering, acknowledgement, failure recovery/compensation, interruption, re-enrollment and reconciliation. Preserve existing session/passcode gates.
4. **Platform wording and device verification (BIO-025):** iOS usage description, OS-owned native copy and actual Android/iOS hardware behavior. Screenshots or mocked success cannot certify these outcomes.

## Recorded gaps and proposed changes

| ID | Current observation | Proposed fix |
|---|---|---|
| BIO-020 | Continue opens the chosen scan first, then a 2800ms animation completes before the OS availability/authentication call. | Reconcile the prototype permission-on-setup sequence and the current 2800ms preparation before OS authentication. Use the genuine OS prompt at the intended user action, with cancellation/background behavior verified; no timed success or fabricated native dialog. |
| BIO-021 | Uses the plain setup variant with shield and Not Right Now. | Keep the reviewed plain setup as the current UI baseline. Compare the conflicting permission variant before choosing the native presentation sequence/copy; do not combine contradictory Skip/Not Right Now/header content. |
| BIO-023 | isBiometricAvailable=false displays the same could-not-recognize message about sensor cleanliness/light and Retry, despite no authentication prompt being attempted. | Replace bool-only loss of outcome detail with typed capability/authentication results. Distinguish no hardware, no enrollment, unavailable/plugin error, user cancellation, lockout and actual recognition failure; choose accurate guidance/retry/return paths. |
| BIO-024 | Both choices are always shown, and both routes call the same generic availability/authenticate interface. Availability only checks that some OS biometric is enrolled; metadata records the chosen FACE/FINGERPRINT label. | Probe actual supported/enrolled capabilities and recheck when returning from settings. Face/Fingerprint choices and recorded metadata must reflect what the platform can establish; Android strength labels must not be guessed into a modality. Use an honest generic device-biometric option where necessary. |
| BIO-025 | iOS Face ID usage string is Use Face ID to unlock Bonde and confirm actions on your account. Custom FilledButton text styles omit fontFamily. | Recheck actual OS-owned prompt/usage text (current iOS string: Use Face ID to unlock Bonde and confirm actions on your account). Custom UI font work is complete; platform/native wording and physical/iOS verification remain. |
| BIO-034 | Before: A successful metadata report followed by a failed local preference write can leave server metadata active while local unlock remains disabled. A forced route disposal during reporting can leave the same split. | Define coherent server/local enrollment ordering and compensation/reconciliation for successful report+failed local write, interruption, re-enrollment and offline/retry. Never hand off success while state is inconsistent; preserve existing gates and actual OS confirmation. |

## Source facts before capability remediation

- `BiometricService` exposes bool availability/authentication only. `LocalAuthBiometricService` catches LocalAuth/Platform/MissingPlugin exceptions and returns false, losing the cause.
- Availability requires some enrolled OS biometric; both setup choices are still offered. A chosen label does not force the OS modality. Current scan metadata records FACE/FINGERPRINT from that preference.
- Actual authentication remains biometricOnly with persistAcrossBackgrounding. Preserve the established confirmation requirement and existing gates while refining outcomes.
- Local enrollment reports device metadata, then writes the local enabled preference. The partial-failure split identified in BIO-034 remains pending; result-sheet presentation introduces no persistence.
- Android USE_BIOMETRIC and iOS NSFaceIDUsageDescription are present. Their presence does not establish runtime compatibility or user permission on a device.

## Acceptance for the first capability/error-state part

- Exercise face-only, fingerprint-only, generic/strength-only reports, no hardware, no enrollment, temporarily unavailable, lockout, cancellation and plugin/platform error fixtures.
- No unsupported method is advertised as available; no modality metadata is inferred from strength-only OS information. Recheck after returning from device settings.
- Cancellation is not described as failed recognition; lack of enrollment offers accurate setup/settings guidance. Retry is offered only where meaningful; Back/decline leaves the optional offer safely.
- Failure/cancel/unavailable states must not enable local preferences, report successful enrollment or hand off Home as a success.
- Keep UI responsive at 320px, standard/notched/foldable widths, landscape and 150%/200% text, with keyboard/system insets where relevant.
- Run focused platform façade/setup/scan/result/router tests, analysis and Android build. Use isolated services for screenshots; record real OS/hardware/iOS checks separately when available.
- Show before/after plus detailed prompt-sequence gaps before proceeding to the second native part.

No native service, capability selection or enrollment implementation is included in the result-sheet change.

## Approved native verification follow-up

The user approved the disposable dummy-PIN/virtual-fingerprint setup. [Genuine Android results](segments/09-biometrics-prompt/native-os/review.html) now verify timing and cancellation. Initial checks reproduced BIO-039, which was corrected and retested. Previous approval-block notes above describe historical evidence only; that blocker is resolved for this emulator. Physical Android/iOS remain unverified.

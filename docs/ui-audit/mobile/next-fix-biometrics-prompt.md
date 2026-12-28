# Next fix: Native Biometrics prompt sequence and cancellation

Status: **Android native verified; visual review and physical/iOS checks pending**. [Review](segments/09-biometrics-prompt/review.html). [Next: enrollment consistency/recovery](next-fix-biometrics-enrollment.md). Original pre-fix scope below is retained for history. Continue on `feat/mobile-figma-ui-remediation`.

## Gaps to address next

| Finding | Current behavior | Proposed change |
|---|---|---|
| BIO-020 | Continue opens a scan route, which runs 2800ms of decorative preparation before checking availability and opening the actual OS prompt. | Trigger the genuine device prompt at the agreed user action without an arbitrary preparation delay. Keep the scan as explanatory/progress UI and never use animation as authentication evidence. |
| BIO-021 | Figma includes a plain setup and a conflicting permission-overlay variant. Current setup keeps the previously reviewed plain layout. | Reconcile both variants against the prototype. Retain the genuine OS-owned permission/prompt; do not reproduce a fake system dialog. Keep one consistent Continue/Back/Not Right Now sequence. |
| Native cancellation follow-up | Back/dispose invalidates late results, but does not call `stopAuthentication`. `persistAcrossBackgrounding` is still true, allowing the plugin to retry when foregrounded. Global prompt ownership prevents duplicates, but the app has not explicitly canceled an abandoned OS prompt. | Define ownership for each attempt, cancel only its active native prompt on exit, settle once, and handle pause/resume/system cancellation without automatic duplicate prompts or late enrollment. |

## Reviewable scope and acceptance

1. Capture the current preparation/prompt sequence before changing it; compare Figma's setup variants and actual platform presentation.
2. Tie native prompt launch to one explicit user intent. Debounce Continue/Retry and keep controls honest while native UI owns interaction.
3. Verify Back during preparation, during prompt, after cancellation and during result dismissal. A disposed/covered route must never report enrollment, enable preferences or navigate from a late OS reply.
4. Exercise foreground/background/resume, a system-canceled prompt, another prompt already active, rapid retries and settings returns. No hidden automatic retry unless explicitly designed and owned.
5. Preserve typed capability/error guidance from this batch, biometric-only authentication, session/passcode gates and existing one-shot result settlement.
6. Check 320px, standard/notched, landscape/foldable widths and 150%/200% text. Show before/after and update the audit before starting enrollment consistency.

## Later parts remain separate

- **BIO-034, enrollment consistency:** metadata report and local enabled preference are separate writes. Define recovery for a successful report followed by local failure, disposal/interruption, offline retry, re-enrollment and reconciliation. Current capability work only prevents inaccurate modality reports and unsuccessful authentication from reaching these writes.
- **BIO-025, platform wording/device verification:** review iOS usage text and OS-native copy. Verify genuine Face ID/fingerprint behavior on physical Android/iOS hardware. Synthetic outcomes and an emulator capability probe cannot certify these paths.

No next-part implementation is included in the capability/error-state batch.

## Approved native verification follow-up

The user approved the disposable dummy-PIN/virtual-fingerprint setup. [Genuine Android results](segments/09-biometrics-prompt/native-os/review.html) now verify timing and cancellation. Initial checks reproduced BIO-039, which was corrected and retested. Previous approval-block notes above describe historical evidence only; that blocker is resolved for this emulator. Physical Android/iOS remain unverified.

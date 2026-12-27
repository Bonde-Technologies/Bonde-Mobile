# Profile media and avatar handoffs

Implemented locally on `feat/mobile-figma-ui-remediation`, from `077dfa5`. No signing verification, publication or deployment. [Full visual gallery](review.html) · [Checks and provenance](review.json) · [Changes](changes.json).

## UI and flow reconciliation

- Preserve the rounded photo and orange edit badge from the owning Personal Information design. The whole avatar is now one semantic button with a minimum 48px target. Empty, loading and failed remote images have an initials fallback.
- Open a source screen explicitly. Gallery selection produces a local square preview with zoom, horizontal/vertical position and Reset. Only **Save photo** requests upload. Native cancellation preserves a previous reviewed photo and never saves it. Cancel/back remains available during upload.
- Bind the editor before navigation to its opening account, enrollment revision, verification and unlock state. Only an outstanding native gallery selection may pause/resume without retirement; it cannot adopt a replacement login. Other background interruptions and route covers discard the local photo. No global auto-lock rule is relaxed.
- Export the exact reviewed crop as a static PNG, without source EXIF metadata. Decode bounds: 5 MiB input, 24 megapixels, longest decoded dimension 1600; export up to 1024px square. These are local checks, not physical-device format/orientation approval.
- Keep an acknowledged storage upload for an explicit profile-link retry. A failed/uncertain PATCH first requires a read-only profile check; failed reads keep that uncertainty. An acknowledged Save followed by a failed read offers **Refresh profile**, never another upload. A failed PUT uses a fresh path on explicit retry because the backend does not enable upsert.
- On owned return, refresh the originating Profile. After a confirmed profile read, refresh Home only if its retained account matches. Retired continuations cannot start another link or write another account's state. A PATCH already sent may still commit; return performs a read-only refresh. Refresh Profile again if an operation settles after that return read.

## Figma reference check

[Edit profile `1761:21684`](https://www.figma.com/design/w7wZnCbK6WARyEf8tmW3mI/BONDE?node-id=1761-21684): 390px width, 847px minimum height, radius 16 and `#141313` background. [Related Edit Profile -2 `1761:22725`](https://www.figma.com/design/w7wZnCbK6WARyEf8tmW3mI/BONDE?node-id=1761-22725) is a name-edit sheet, not a photo editor. Original browser screenshots and inspector text are in [reference](reference/profile-entry-figma.jpg).

The source, crop, permission, progress and recovery screens extend existing Profile patterns. Dedicated photo-editor frames were not identified in this scoped inspection; this is not a claim that none exist elsewhere. Design/user visual acceptance remains pending.

## Responsiveness and evidence

The gallery contains actual archived/current Flutter widgets, bundled Geist/Inter/Material icons, a generated geometric image and fake APIs. No real user image, storage upload or device photo library was accessed. Eleven configurations cover 320–600px portrait widths, landscape, side notches, 100–200% text and a 300px keyboard inset. Controls are scrolled into view and tapped with hit-test warnings treated as failures. Insets are simulated; native keyboards and status bars are not rendered.

The baseline had no source, crop or recovery page. Its full owning Profile page is shown for those comparisons and explicitly labeled **no legacy editor state**. It is not a fabricated counterpart. Baseline assertions reproduce the 26px target, immediate signing request without Save, and rejected same-session picker return after a native pause. Baseline source bodies are archived with import relocation only; their original/archive hashes are retained in [baseline.json](baseline.json).

## Local verification

418 affected Profile/Home/router tests and three baseline reproduction assertions pass. All 110 current and 11 archived-layout captures pass. Static analysis reports no issues; the Android development debug APK builds. These suites overlap and do not establish native or storage acceptance. Exact logs, current source/reference/archive hashes and the debug APK hash are recorded in [review.json](review.json).

## Audit and remaining acceptance

PRF-047–049 add three historical observations, bringing the ledger to **487**; all **484** preceding canonical objects remain exact. PRF-040/041 gain scoped follow-ups. Implementation progress does not close historical observations or global gates. C02 remains partial; C03/C04/C05, user visual approval and INT-009 remain open/deferred.

The backend avatar bucket is public, accepts JPEG/PNG/WebP up to 5 MiB, and signs a PUT before linking a user-owned path. No camera UI, camera permission or native dependency was added. Physical Android/iOS gallery permission behavior, cancellation under device auto-lock policies, actual image orientation/quality, app process restart/lost picker recovery, public storage/auth-metadata delivery and orphan cleanup remain acceptance items. Process-restarted selections are not automatically adopted; reopen Profile and reselect. A cancelled or failed upload may leave an unlinked object; no cleanup endpoint was invented.

Next proposed segment: **Profile appearance and preference handoffs**—Theme, language, currency and notification/security preference ownership, persistence, errors and return, against available Figma Settings patterns. Identify confirmed gaps and native/product exceptions first. This next segment has not been started.

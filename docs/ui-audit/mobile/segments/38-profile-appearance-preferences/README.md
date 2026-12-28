# Profile appearance and preferences

Implemented locally on `feat/mobile-figma-ui-remediation`, from `c6ce70d`. Signing verification and deployment remain deferred. [Full visual gallery](review.html) · [Checks and provenance](review.json) · [Changes](changes.json).

## Confirmed UI and flow changes

Appearance and notification preferences now serialize writes, apply the acknowledged API response and show persistent confirmation. Pending or uncertain writes disable other changes. An uncertain or interrupted update exposes **Check current settings**, which only reads; failed checks never resend the mutation. A confirmed server save followed by cache failure offers **Refresh saved settings**. Requests already sent may still commit after cancellation or interruption; read-only reconciliation is required before another update.

Language & region now saves only changed fields, disables an unchanged/pending Save, preserves other server fields and refreshes the Settings summary on owned return. Open regional choice lists remove options after account/session replacement. Supported time zones include Device, UTC, Lagos, London and New York. The already-installed `timezone` 0.11.1 package is now a direct dependency without a version change; display uses its time-zone data for correct summer/winter offsets. Calendar-day comparisons use date components rather than elapsed local midnight hours.

The UI explains that this app currently displays English and wallet amounts remain in NGN. The device-language preference is retained with an English fallback. Region is a display preference and does not change legal country or convert balances. There is no invented currency-conversion or additional-language integration.

On initial load, device push distinguishes the install preference from blocked/unknown OS permission and unconfirmed registration, without implicitly registering or requesting permission. Explicit enable checks existing OS permission and acknowledged token registration before saving enabled. This screen never requests OS permission automatically. Missing-token/failed initial registration can retry. Local disable is distinguished from unconfirmed server removal, with explicit device-settings guidance. Disabled device push suppresses local Android banners while foreground feed events still arrive. Critical alert policy and the existing server channel preferences are unchanged.

Session preference bootstrap checks enrollment revision, account generation and preference-cache revision. Late startup reads, disk binds and writes cannot replace newer saved settings. Account cache binds before waiting for old push cleanup; old push registration is stopped on session changes. The existing Never (0 seconds) auto-lock choice is now honored on resume as well as in the foreground; positive durations retain their threshold. Defaults and transaction-passcode gates are unchanged.

Theme/language rows expose checked and mutually-exclusive semantics with minimum 48px targets. Toggle labels merge with their switch semantics. Persistent status is announced and brought into view. Bundled Profile row icons now use the light-theme foreground token for readable contrast while retaining the original dark assets. Existing Figma groups, rounded cards, orange selection accents and scrollable Profile layout are retained.

## Reference check

Exact frames inspected in the open Figma file:

| Screen | Node | Frame |
| --- | --- | --- |
| Appearance & display | [1757:41415](https://www.figma.com/design/w7wZnCbK6WARyEf8tmW3mI/BONDE?node-id=1757-41415) | 390 × 847px minimum |
| Language & region | [1757:41645](https://www.figma.com/design/w7wZnCbK6WARyEf8tmW3mI/BONDE?node-id=1757-41645) | 390 × 847px minimum |
| Notifications | [1757:41165](https://www.figma.com/design/w7wZnCbK6WARyEf8tmW3mI/BONDE?node-id=1757-41165) | 390 × 999px, minimum 847px |

All use radius 16 and `#141313`. Original browser screenshots and verbatim inspector text are retained under `reference/`. A reference-only Git attribute preserves whitespace in split Figma text; source and test whitespace checks remain enabled. Dedicated saved, recovery, loading, light and OS-permission variants were not identified in this scoped inspection; these states extend the exact owning patterns and remain subject to design/user visual acceptance. This is not an exhaustive absence claim.

## Responsiveness and evidence

Actual archived/current Flutter screens use bundled Geist/Inter/Material icons, synthetic account data and fake APIs/push services. No real preference, permission, token registration or account was changed. Eleven configurations cover 320–600px portrait widths, landscape, side notches, 100–200% text and a 300px keyboard inset. Stored light mode is included for Settings, language and notifications, plus the live Light selection flow. Insets are simulated; native keyboards, status bars and OS dialogs are not rendered. Hit-test warnings are failures.

Baseline assertions reproduce transient-only save failure, unchanged/full regional-draft submission, falsely enabled push and stale Settings return. Source bodies are archived with import relocation only; original/archive hashes are in [baseline.json](baseline.json). Suite counts overlap and must not be summed as unique end-to-end cases. The full affected suite passed 536 tests;35 focused lifecycle/preference/push regressions also pass, including the final Never-choice correction. Four baseline assertions and 286 responsive captures pass. Exact final logs, capture hashes, source hashes and the development APK hash are in [review.json](review.json).

## Audit and remaining acceptance

PRF-050–054 add five historical observations, bringing the ledger to **492**. All **487** preceding canonical objects remain exact. PRF-007/016/040/041 gain scoped follow-ups. C02 remains partial; user visual approval, C03/C04/C05 and deferred INT-009 remain open.

Physical Android/iOS appearance, native accessibility, actual OS settings/permission transitions, background push delivery, real token reassignment/removal and server persistence still need acceptance. Device-off is an app preference, not proof that an OS/background notification can never arrive after unconfirmed server removal. Disk failure and real network timing also need device validation. No security preference was weakened, no real purchase was made, and no signing or deployment action was taken.

Next proposed segment: **Profile billing and plan/credit handoffs**. Check plans, credit balance, billing breakdown, purchase review/history and return against Figma; verify source entitlements, available payment methods and duplicate/uncertain purchase recovery using synthetic APIs. Identify confirmed gaps and contract/native exceptions before implementing. This next segment has not been started.

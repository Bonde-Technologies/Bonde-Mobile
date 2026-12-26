# Passcode Success sheet — implemented scope

Status: implemented, awaiting visual review on `feat/mobile-figma-ui-remediation`. Original scoped gaps are retained below; see the implementation review at the end.

## Recorded design gaps

- **PSC-013:** Replace the opaque black backdrop with the reference's dimmed underlying setup, retaining the completed state honestly.
- **PSC-014/015:** Align heading/body typography, color/wrapping and the smaller layered glowing check badge. Preserve natural text growth rather than shrinking text.
- **PSC-016/017/021:** Match the sheet surface, top radius/border, spacing and pill CTA; set Geist explicitly. Keep Close and Continue reachable at small heights, keyboard insets and large text.
- **PSC-019:** The reference shows Create with only three filled dots under a success sheet. Keep a truthful completed setup: success requires confirmed server persistence. Do not fabricate partial completion to copy that inconsistent reference.

## Flow and acceptance checks

- Reproduce and fix any duplicate/stale Continue or Close callbacks. One sheet dismissal must produce at most one next-step handoff and must never pop an underlying or covering route.
- Wait for dismissal completion before continuing. Suppress abandoned-owner callbacks across disposal, cover, account change and background; keep the saved passcode distinct from offer/handoff errors.
- Preserve the once-per-device biometrics offer and existing session/email/passcode gates. No duplicate passcode creation from a failed continuation.
- Exercise primary/Close/barrier/drag/system Back, rapid mixed exits, delayed preferences/capability failure, and retrying saved-state continuation using controlled outcomes.
- Show before/after at320px, standard/notched phones, foldable/landscape and150%/200% text, with safe areas and keyboard insets. Inspect artwork, text and action reachability.

Entry's native OS prompt timing/cancellation has controlled tests in this batch. Physical Android/iOS, native accessibility and live account/provider outcomes remain separate verification; no real PIN or financial action should be needed for this sheet's UI review.


## Implementation available for review

Implemented on the existing branch. [Success review and captures](segments/13-passcode-success/review.html). PSC-029/030 added for reproduced settlement and abandoned-handoff defects. All eight original Success/backdrop findings addressed or truthfully reconciled. Visual acceptance and physical/native/live checks remain separate. Next proposed work is [KYC entry/cards](next-fix-kyc-entry.md); not started.

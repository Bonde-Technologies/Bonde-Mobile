# Next proposed fix: Passcode Entry and keypad

Status: implemented, awaiting visual/native review. [Current gallery and checks](segments/12-passcode-entry/review.html). Stay on `feat/mobile-figma-ui-remediation`. Original scope below is retained for traceability.

## Recorded gaps

- **PSC-007/008/011:** Entry still uses compact-scaled keys, smaller digits and a shorter keypad. Align with the reference's 86px circles, #232225 fill, 34.4px Geist700 digits and taller row arrangement. Preserve scrolling at short heights and large text.
- **PSC-009/010/012:** Match the indicator dots, heading/reason typography and filled delete glyph. Session-unlock and transaction reasons must remain accurate rather than copying transaction text into every context.
- **PSC-023:** Callers differ in whether biometrics may replace input. Verify the enabled preference and actual device capability before presenting/using scan; keep passcode-only financial callers passcode-only. Review the native-success callback path, which can currently supply an empty entered PIN to a caller, against the caller's server-authorization requirements. Do not treat a local native result as a server-validated PIN.

## Flow and acceptance checks

- Masked count-only semantics; numeric/delete/keyboard/screen-reader input, exactly one validation request, and clear incorrect/locked/offline states.
- Preserve session lock, account ownership and passcode-required transaction gates. Canceled/late replies and disposed or covered callers must not unlock or hand off stale input.
- Creation-conflict and uncertain-setup recovery must remain locked until the existing unlock flow succeeds. This batch changes that entry presentation/policy; Create/Confirm already prevents automatic unlock on conflict.
- Exercise allowed/disabled/unavailable/canceled biometric fallback and callback contents using controlled outcomes before any live validation.
- Compare before/after at 320px, standard/notched phones, landscape/foldable and150%/200% text. All keys, delete, reason/error copy and navigation must remain reachable.

The Passcode Success sheet remains a separate later part: PSC-013–017/019/021 (backdrop, badge, typography, surface/CTA, truthful completed backdrop and one-shot dismissal). No Entry or Success-sheet redesign is included in the current Create/Confirm batch.

## Implementation outcome

Entry now matches the reference geometry and preserves masked, accessible input. Server validation requires valid:true; every PIN callback receives an actual server-confirmed PIN once. Native fallback is restricted to eligible session unlock and never supplies a PIN callback. Owned requests/prompts and route/session checks suppress abandoned results. PSC-026/027/028 record the reproduced baseline gaps and current fix evidence. Next proposed part is the [Success sheet](next-fix-passcode-success.md), not started.

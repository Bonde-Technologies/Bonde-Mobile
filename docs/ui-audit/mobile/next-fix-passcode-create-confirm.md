# Next proposed fix: Passcode — Create and Confirm

Status: implemented, awaiting visual review. [Current results](segments/11-passcode-create-confirm/review.html). Stay on `feat/mobile-figma-ui-remediation`. The original scoped gap list below is retained for traceability.

## Recorded gaps for this small part

- **PSC-001/002:** Create/Confirm currently use four editable fields and the system keyboard, revealing digits. Figma uses masked indicators and an in-app numeric keypad.
- **PSC-003/004/006:** The extra lock badge, manual action buttons and current body spacing push the content away from the reference arrangement. Align the header, indicators and keypad while preserving automatic advancement/submission after four digits.
- **PSC-005/022:** Match the heading, supporting copy and background treatment to the reference, with natural wrapping and full text size.
- **PSC-020:** A mismatch currently only changes the subtitle color and clears input. Add explicit mismatch guidance, announce it accessibly and provide an obvious retry state.
- **PSC-018:** The reference repeats a keypad digit. Use the correct numeric sequence 1–9 and 0; record this as a deliberate functional correction to the design typo.

## Proposed checks

- Four masked digits, one Create-to-Confirm transition, one save request, and no early success.
- Wrong confirmation, Back/edit/reset, rapid key/delete taps, server rejection/timeouts and recovery without exposing the PIN.
- Keep session/passcode authorization and the once-per-device optional biometrics offer intact.
- Test 320px phones, standard/notched screens, landscape/foldable and 150%/200% text. All keys, delete and navigation must remain reachable with screen-reader/keyboard labels.
- Capture before/after Create, Confirm, mismatch and saving/failure layouts, and update the canonical audit.

Passcode Entry/keypad geometry and the Success sheet are separate later parts (PSC-007–017/019/021/023). Biometrics physical Android/iOS and BIO-025 native wording remain outstanding verification, not certified by the enrollment recovery screenshots.

## Additional flow corrections

PSC-024: an already-existing passcode no longer automatically unlocks the session. PSC-025: saving/uncertain status and post-save offer continuation have separate owned/retryable states. Raw entered values are cleared on failure/background/disposal; they are not a recovery payload. Next proposed part is [Passcode Entry/keypad](next-fix-passcode-entry.md); its existing biometric/caller policy remains separate.

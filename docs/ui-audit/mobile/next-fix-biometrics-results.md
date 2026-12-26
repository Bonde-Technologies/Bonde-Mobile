# Next fix: Biometrics success and failure result sheets

Status: **not started**. Review the completed scan images before proceeding. Remain on `feat/mobile-figma-ui-remediation`.

## Exact gaps and proposed changes

| ID | Current app/source observation | Figma/intended behavior | Proposed fix |
|---|---|---|---|
| BIO-014 | BiometricResultBottomSheet.show uses fully opaque Colors.black as barrierColor, hiding the screen above the sheet. | Underlying scan/result screen remains visible through a dim overlay. | Replace the opaque black barrier with the reference translucent scrim so the current scan remains visible. Measure opacity against the actual frame. |
| BIO-015 | Result headings 23.4px/700; body 12.6px, height 1.45, white at 60% opacity. | Success heading measured at 28px/700; failure body measured at 15px/400, 150% line height, #8E8E93. | Match 28px Geist700 result headings and 15px supporting copy with 150% line height/#8E8E93; preserve accessibility wrapping. |
| BIO-016 | Shared result badge is 112px across with an 80.64px colored core and simplified glow. | Failure badge core measured at 51.92x51.92px with layered concentric glow treatment. | Recheck success and failure badge variants separately; match core sizing and layered glow rather than copying a single simplified 112px badge. |
| BIO-017 | Both Retry and failure badge use #E53935 red. | Retry button #FF4B00 orange; failure badge core #CF142B. | Match failure badge #CF142B and Retry #FF4B00; keep readable text/meaningful error semantics. |
| BIO-018 | Fill #1B191A; 25.2px top corners; no top border. | Overlay-body fill #1B1B1D; 32px top corners; 1px top border #1F1F24. | Match #1B1B1D sheet fill, 32px top corners and 1px #1F1F24 top border, with real system bottom inset. |
| BIO-019 | Failure sheet starts approximately y=454 in the 390x844 widget capture; larger badge and smaller/shorter text alter the internal layout. | Failure Overlay-body measured at y=420.04 with hug height 425.96 in 390x847.36 frame. | Match reference rhythm/height at 390px while allowing content-driven growth and scrolling at large text. |
| BIO-022 | Retains the relevant scan screen and uses success/failure-specific ring and instruction state. | Success/failure frames show a Funding History navigation header; failure background also shows a green success check and verification-complete copy. | Keep the relevant scan visible behind results; reconcile the unrelated Funding History/green-success content in the failure reference. |
| BIO-035 | Before: Source observation: result primary invokes Navigator.pop before its callback and has no one-shot guard. Repeated activation may pop the underlying route after the sheet; reproduce explicitly in the result-sheet part. | Static reference/prototype does not define asynchronous failure, lifecycle, accessibility or persistence settlement. Real device confirmation remains required. | Reproduce repeated primary/close/barrier/system Back activation; add one-shot settlement so a result cannot pop a second route or trigger duplicate Retry/Continue. |

## Flow checks

- Success Continue/close/barrier/system Back must settle once and preserve the existing confirmed-enrollment Home handoff. An animated ring or dismissing a failed result must never grant success.
- Failure Retry must dismiss the current sheet before exactly one new attempt. Close/barrier/system Back must return to a failed scan with the accessible Retry action still available.
- Reproduce BIO-035 using rapid repeated callbacks/taps and mixed dismiss actions; the underlying scan/setup route must not be popped accidentally.
- Check interruptions/disposal and covered/background routes without duplicate sheets, stale callbacks or hidden-route navigation. The shared scan coordinator already owns attempt/visibility guards; preserve them.
- No enrollment or network writes should be introduced by result presentation or dismissal.

## Acceptance and review evidence

1. Reinspect matching success/failure Figma frames, especially the contradictory underlying screen content; capture both current variants before editing.
2. Match scrim, badges/glow, type, action colors and sheet surface/corners/border while retaining the appropriate scan background.
3. Check 320px phones, standard/notched phones, 600px/foldable widths, landscape and 150%/200% text. Content/actions must scroll rather than clip behind system insets.
4. Exercise primary/close/barrier/Back, rapid duplicate activation, retry and disposal using mocked/pending services only.
5. Run focused sheet/scan/setup/router tests, analysis and Android build; show before/after and detailed native-permission/enrollment gaps before proceeding again.

## Later native part remains pending

BIO-020,023–025: native prompt timing, supported/enrolled modality checks, distinct unavailable/no-enrollment/lockout/cancel guidance, accurate metadata and iOS usage copy. BIO-034 additionally needs server/local preference reconciliation after partial failure, interruption and re-enrollment. Real OS/physical-device and iOS checks remain separate from synthetic screenshots.

No result-sheet or native-service implementation is included in the scan change.

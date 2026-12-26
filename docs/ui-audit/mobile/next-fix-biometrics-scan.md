# Next fix: Face and fingerprint scan screens

Status: **not started**. Review setup/card before/after before proceeding. Remain on `feat/mobile-figma-ui-remediation`.

## Exact UI gaps and proposed changes

| ID | Current app | Figma | Proposed fix |
|---|---|---|---|
| BIO-009 | Both scan headings render at 23.4px bold/700. | Face scan heading measured at 18px Geist 600. Fingerprint reference uses the same small centered heading treatment. | Use the measured 18px Geist600 scan headings, preserving readable system scaling. |
| BIO-010 | Stretches assets/icons/biometrics/person.png inside a 225x225px circle. | 280x280px rounded portrait image named Simulated Camera Live Feed Success. | Replace the stretched 225px circle/line icon presentation with the reference 280px portrait viewport; inspect/export the actual reference artwork and preserve its proportions. |
| BIO-011 | 243px ring sits outside the 225px image circle. | 200x200px Progress Active Arc sits inside the 280px portrait. | Move/size the active arc to the reference 200px area within the 280px portrait; align the success/failure states without using animation as proof of authentication. |
| BIO-012 | 189px #1A1819 circle/ring, with a 64.8px Material Icons fingerprint. | Ring Inner Center is 160x160px, #16161F, offset 10px inside the ring (outer geometry approximately 180px); fine line-art fingerprint. | Match approximately 180px outer/160px inner fingerprint geometry,#16161F center and the supplied fine-line fingerprint artwork instead of the current 64.8px Material glyph. |
| BIO-013 | Two Spacers distribute the viewport lower and place instruction near the screen bottom. | Scan viewport and instruction are grouped higher, with instruction beneath the image/ring. | Group viewport and instruction higher using measured gaps; replace distributed Spacers with a scrollable safe-area layout that accommodates 200% text. |
| BIO-026 | Uses the shared single radial background gradient. | Reference glow distribution differs across setup/scanning/background result layers. | Apply the original-alpha supplied glow consistently to both scan screens; setup is already updated. |

## Flow checks included in the next part

- Confirm Face/Fingerprint selection opens its corresponding screen, Back returns to setup with the choice retained, and retry cannot start overlapping animations/prompts or callbacks after disposal.
- Preserve the real OS authentication result as the requirement for enrollment; decorative scan progress never grants success.
- Inspect loading/authentication interruptions and screen-reader instructions; keep controls reachable on short views and with large text.
- Record any newly found flow gaps separately. Permission timing/available modalities/enrollment metadata (BIO-020,023–025) remain the planned native-flow part; do not claim that a selected label forces an OS modality.

## Acceptance and review evidence

1. Reinspect the matching Face Recognition and Fingerprint Scan Figma frames and source assets. Capture current face/fingerprint scan states before editing.
2. Match heading, artwork proportions, rings and instruction placement; use the setup background treatment consistently.
3. Check 320px phones, standard/notched phones, 600px/foldable widths, landscape and 150%/200% text. Images/rings may adapt to the available width; essential text must wrap/scroll.
4. Exercise Back, retry, duplicate taps and disposal with isolated/mock services. Do not invoke real enrollment while capturing synthetic states.
5. Run focused scan/result/router regressions, static analysis and Android build; show matching before/after and the detailed result-sheet fix plan before proceeding again.

## Later parts still pending

- **Success/failure sheets (BIO-014–019,022):** translucent scrim, badge/glow, typography, failure colors, surface/borders/corners and responsive sheet layout. Reconcile unrelated Funding History/success background content in Figma.
- **Native permission/enrollment flows (BIO-020,023–025):** actual prompt timing, available/enrolled modality handling, no-hardware/not-enrolled/lockout/cancel distinctions, retry/skip/return, accurate enrollment metadata and native usage copy. iOS and physical devices require their own runtime verification.

No scan/result/native-flow implementation is included in the setup/card change.

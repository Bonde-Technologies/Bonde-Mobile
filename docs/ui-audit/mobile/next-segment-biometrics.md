# Biometrics remediation register

Setup/cards, scans and result-sheet UI/settlement are implemented, awaiting visual review. [Setup](segments/05-biometrics-setup/review.html) · [Scans](segments/06-biometrics-scans/review.html) · [Result sheets](segments/07-biometrics-results/review.html).

**Current:** [Native prompt timing/cancellation review](segments/09-biometrics-prompt/review.html).

**Next:** [Enrollment consistency and recovery](next-fix-biometrics-enrollment.md). No enrollment-reconciliation changes yet.

39 Biometrics findings are tracked. Earlier observations remain unchanged; implementation/partial progress and visual approval are separate. Remaining implementation: BIO-034. BIO-020/021/038/039 are implemented and Android-native verified, pending visual and physical/iOS review. BIO-023/024 are implemented pending visual/hardware review; BIO-025 platform wording/device verification remains pending. No screenshot/mock result certifies OS authentication/enrollment, physical devices or iOS.

| ID | Area | Progress | Implementation / next action |
|---|---|---|---|
| BIO-001 | Setup heading size | setup_implemented_pending_visual_review | 28px Geist700 heading, 36px line box, with normal system text scaling; no compact global scale. |
| BIO-002 | Supporting/card typography and wrapping | setup_implemented_pending_visual_review | Setup supporting copy is Geist14,18px line box,#C8C8C9. Reinspection corrected the card font assumption: Figma explicitly uses Inter18/700 titles,14/400 descriptions and11/600 badge. Licensed Inter variable font is bundled and scoped to these cards. |
| BIO-003 | Method card dimensions and padding | setup_implemented_pending_visual_review | 357.6px card width at reference390px;48px icon area;20px vertical/16px horizontal padding and approximately170px reference height. Cards grow with wrapped text; column caps at389.6px including32px padding. |
| BIO-004 | Card corners, selected border and shadow | setup_implemented_pending_visual_review | 16px top/24px bottom corners,2px selected#FF4B00 border,1px unselected white8.24% border; shadow offset0/8,blur16,black25.1%. |
| BIO-005 | Card fill | setup_implemented_pending_visual_review | Selected#232225 and unselected#1B1B1D reference surfaces. |
| BIO-006 | Face option icon tile | setup_implemented_pending_visual_review | Use the existing matching outlined face asset without the filled tile; fingerprint retains its48px rounded tile and24px asset. Shield is56px with28px asset. |
| BIO-007 | Custom primary CTA sizing | setup_implemented_pending_visual_review | 56px minimum primary pill,16px explicit Geist600 label,#FF4B00; button grows for system text. Secondary action has at least44px touch height. Global CTAs unchanged. |
| BIO-008 | Bottom actions placement | setup_implemented_pending_visual_review | 12px header gaps,18px heading-to-card/card-to-card gaps,46px cards-to-actions gap and10px action gap. Remove Spacer/IntrinsicHeight; scroll content within safe areas. |
| BIO-009 | Scan heading size and weight | scan_implemented_pending_visual_review | Both headings are explicit 18px Geist600 with 23px line boxes and normal system scaling. Supporting text is 14px Geist with 18px line boxes. |
| BIO-010 | Face viewport artwork | scan_implemented_pending_visual_review | Exported Figma portrait356-8441 is used proportionally in a 280px circular viewport. Visible Illustration label and semantics identify it as artwork; the app does not pretend to show a live feed. |
| BIO-011 | Face progress-ring size and layering | scan_implemented_pending_visual_review | Face arc is 200px inside the 280px viewport, starts at the top and remains partial before confirmation. Success/failure rings and badges reflect actual mocked/OS outcomes only. |
| BIO-012 | Fingerprint viewport, color, and glyph | scan_implemented_pending_visual_review | Fingerprint outer ring 180px, inner 160px #16161F,56px fine-line Figma asset356-8966 exported at 4x; ring uses#FF6B00. Artwork scales proportionally only when constrained by available width. |
| BIO-013 | Viewport and instruction placement | scan_implemented_pending_visual_review | Remove Spacers/IntrinsicHeight and global compact sizing. Safe, centered 389.6px content cap; 44px Back; grouped header/viewport/instructions with 18px/32px gaps, scrolling on short/large-text views. |
| BIO-014 | Modal backdrop | result_implemented_pending_visual_review | Reference content opacity is 25%; map it to a 75% base color #141313 scrim instead of opaque black, retaining the relevant live scan state behind the sheet. This is a modal-overlay interpretation of the Figma content-opacity treatment. |
| BIO-015 | Result typography | result_implemented_pending_visual_review | Explicit 28px Geist700 headings with 36px line boxes; 15px Geist400 body at 150% /#8E8E93. Security card 14px Geist500. System text scaling remains enabled. |
| BIO-016 | Result badge scale and treatment | result_implemented_pending_visual_review | Both variants use measured 84.96px outer/66.08px inner/51.92px core geometry. Outer/inner glow uses 10.2% / 20% #FF4B00 success and #B03737 failure. White reference check/X paths use 3.54px rounded strokes. |
| BIO-017 | Failure colors | result_implemented_pending_visual_review | Retry and Continue are #FF4B00; failure core is #CF142B. The failure icon stays visually distinct from successful confirmation. |
| BIO-018 | Sheet surface, corners and top border | result_implemented_pending_visual_review | Sheet #1B1B1D, 32px top corners and 1px #1F1F24 top border. Pinned accessible Close and real bottom/keyboard insets are explicitly accommodated. |
| BIO-019 | Result-sheet vertical layout | result_implemented_pending_visual_review | Reference 390px heights are approximately 491.96px success/425.96px failure with 34px home inset. Reference badge/message/card/action spacing is retained; content grows/scrolls on short or large-text views. Width is fluid up to 600px with safe side insets. |
| BIO-020 | Native Android verification | android_native_verified_pending_visual_review_ios_physical_pending | Genuine Android native SDK requests and SystemUI BiometricPrompt window events verified over three baseline and three fixed trials. No2800ms preparation gate remains. Timing is emulator-specific and the OS window event is an approximate visibility signal, not a physical display benchmark. |
| BIO-021 | Native Android verification | android_native_verified_pending_visual_review_ios_physical_pending | Canonical plain setup remains; genuine Android SystemUI-owned authentication verified. Secure native dialog capture is blacked out by Android and was not bypassed/reconstructed. iOS Face ID permission placement/native wording and physical hardware remain pending BIO-025. |
| BIO-022 | Result background contains unrelated/success content | intentional_reference_inconsistency_alignment_pending_review | Keep the actual corresponding Face/Fingerprint scan and genuine synthetic/OS success/failure state. Do not copy the unrelated Funding History or green-success content from the failure reference. |
| BIO-023 | Unavailable-device guidance | capability_implemented_pending_visual_review_hardware_pending | Typed availability/auth outcomes, accurate cancellation/enrollment/lockout guidance, meaningful retry/return actions. |
| BIO-024 | Selected method versus supported/used OS modality | capability_implemented_pending_visual_review_hardware_pending | Evidence-based choices, generic Device Biometrics, settings-return/Continue refresh and DEVICE metadata. |
| BIO-025 | Native prompt copy and custom CTA font inheritance | ui_complete_native_usage_capability_checks_pending | All setup, scan and result custom UI now uses explicit measured fonts. iOS usage-description and native modality/prompt behavior remain pending. |
| BIO-026 | Shared glow distribution | result_implemented_pending_visual_review | Reference supplied glow stays visible in the actual scan behind the translucent result overlay; result surfaces/rings match their own Figma layers. Setup/scan/result UI background work is available for visual review. |
| BIO-027 | Duplicate setup Continue navigation | setup_implemented_pending_visual_review | Continue holds one navigation operation until the selected scan returns; cards/actions are disabled during handoff, then re-enabled with the selected method retained. |
| BIO-028 | Shrunk card text and inaccessible selection state | setup_implemented_pending_visual_review | Wrap title/badge naturally; keep text sizes and grow cards. Material/InkWell cards support keyboard activation and expose checked, mutually exclusive labels with full descriptions. |
| BIO-029 | Optional setup system Back exit | setup_implemented_pending_visual_review | System Back follows Not Right Now to Home. Neither path authenticates, enables enrollment, reports metadata or writes preferences; the caller still owns the once-per-device offered flag. |
| BIO-030 | Native Android verification | android_native_verified_pending_visual_review_ios_physical_pending | Genuine native route replacement/cover cancels the owned prompt, ignores replies and produces no mocked enrollment effects. A following native prompt works after confirmed stop. Already-started report/local commits retain current policy; BIO-034 reconciliation remains pending. |
| BIO-031 | Native Android verification | android_native_verified_pending_visual_review_ios_physical_pending | Genuine native UI makes the app inactive without prematurely canceling it. Home/background dismisses the native window, and resume does not reopen it; explicit Try Again starts one genuine new prompt. No enrollment effects from canceled attempts. |
| BIO-032 | Native Android verification | android_native_verified_pending_visual_review_ios_physical_pending | Native Cancel/Back and explicit retry verified; one new real OS prompt per intent. Prior widget checks retain stale retry-intent protection across dismissal/background/cover. |
| BIO-033 | Native prompt timing/cancellation | prompt_implemented_pending_visual_review_native_prompt_verification | A static partial arc and actual checking/prompt/saving/result text replace decorative preparation progress. Existing portrait remains labelled Illustration; no app camera or fabricated system UI. |
| BIO-034 | Server/local enrollment reconciliation after partial failure | pending_native_enrollment_part | Track for the native enrollment part: define report/local ordering, compensation or reconciliation, re-enrollment and offline retry. Current failures do not show success or hand off Home, and late replies cannot enable local unlock. |
| BIO-035 | Result-sheet primary action can pop more than once | result_implemented_pending_visual_review | Confirmed baseline reproduction: two primary callbacks invoked the action twice and popped the underlying owner. A one-shot state and current-route guard now settle primary/close once; stale callbacks cannot pop a covering/underlying route. Mixed system Back is guarded by the scan owner until dismissal completes. |
| BIO-036 | Result control accessibility and system insets | result_implemented_pending_visual_review | Pinned 44px labelled/keyboard Close, a separately scrollable body, natural text/button growth and explicit safe-area/keyboard padding keep actions reachable. |
| BIO-037 | Result callback timing and owner lifetime | result_implemented_pending_visual_review | Wait for route dismissal completion, suppress callbacks from disposed/covered owners and normalize non-primary exits to dismissed. The scan coordinator blocks a second Back while its result is settling. |
| BIO-038 | Native Android verification | android_native_verified_pending_visual_review_ios_physical_pending | Native Android lifecycle/ownership verified. Owned cancellation requests stop once. Release on normal terminal result or positive stop acknowledgement; negative/failed stop retains ownership until actual completion. Cleanup does not retain loading UI/app-lock exemption. Cancel/Back, background/resume and cover/exit verified without enrollment effects; virtual match alone reached mocked commit calls. |
| BIO-039 | Confirmed stop leaves a busy owner | android_native_verified_pending_visual_review_ios_physical_pending | Positive stop acknowledgement now releases ownership once even without the original auth reply; failed stops retain ownership; late old replies cannot affect a new prompt. |

After each part, show matching before/after and detailed next-fix gaps before proceeding.


## Native capability/error-state update

BIO-023 and BIO-024 implementation is complete, pending visual review and physical/iOS verification. See [review](segments/08-biometrics-capability/review.html). The typed service now separates capability, cancellation, lockout and errors; setup offers evidenced methods and generic Device Biometrics; successful local metadata uses DEVICE. All418 historical findings are preserved.

[Next fix details: prompt sequence and cancellation](next-fix-biometrics-prompt.md). BIO-020/021, BIO-034 enrollment consistency and BIO-025 native wording/hardware remain pending.

Capability classification note: empty-list/false probes can also represent denied access or lockout. They now use neutral notReady/unavailable guidance; definite missing hardware/enrollment requires an explicit native error.

## Prompt timing/cancellation update

Historical pre-approval review: BIO-038 brought the register to419 findings. Native testing was then blocked by automatic approval review; no emulator credentials/enrollment had been changed at that point. The approved native verification below supersedes that status and adds BIO-039, bringing the current register to420 findings.

[Next: BIO-034 enrollment consistency and recovery](next-fix-biometrics-enrollment.md).

## Approved genuine Android verification

[Native OS results](segments/09-biometrics-prompt/native-os/review.html):12 scenarios passed with the approved dummy PIN/virtual fingerprint in a disposable read-only emulator. No real account/API/persistent app preference effects. Android secure native-window capture was respected. Added/fixed BIO-039 after reproducing a successful native stop whose missing auth callback retained a busy owner. All419 prior finding objects remain unchanged. Physical Android/iOS remain pending; BIO-034 enrollment consistency is next.

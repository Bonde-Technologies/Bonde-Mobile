# Biometrics remediation register

Setup/cards and Face/Fingerprint scan UI/lifecycle are implemented, awaiting visual review. [Setup gallery](segments/05-biometrics-setup/review.html) · [Scan gallery](segments/06-biometrics-scans/review.html).

**Next, before proceeding:** [Success/failure result sheets: exact gaps and acceptance checks](next-fix-biometrics-results.md).

35 Biometrics findings are tracked. All earlier observations remain unchanged; current implementation/partial progress is separate. A chosen Face/Fingerprint label does not establish OS modality support. Result sheets, native capability/prompt flows and server/local reconciliation remain pending.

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
| BIO-014 | Modal backdrop | pending_later_biometrics_part | See the result-sheet/native fix plans. |
| BIO-015 | Result typography | pending_later_biometrics_part | See the result-sheet/native fix plans. |
| BIO-016 | Result badge scale and treatment | pending_later_biometrics_part | See the result-sheet/native fix plans. |
| BIO-017 | Failure colors | pending_later_biometrics_part | See the result-sheet/native fix plans. |
| BIO-018 | Sheet surface, corners and top border | pending_later_biometrics_part | See the result-sheet/native fix plans. |
| BIO-019 | Result-sheet vertical layout | pending_later_biometrics_part | See the result-sheet/native fix plans. |
| BIO-020 | Permission presentation and timing | pending_later_biometrics_part | See the result-sheet/native fix plans. |
| BIO-021 | Setup/permission reference variants disagree | setup_partial_implemented_remaining_biometrics_parts_pending | Plain Biometric Setup408-18872 is canonical for this part: shield and Not Right Now retained. Alternate356-10011 has different header/copy and a system prompt; its OS interaction remains in the later native-flow review. |
| BIO-022 | Result background contains unrelated/success content | pending_later_biometrics_part | See the result-sheet/native fix plans. |
| BIO-023 | Unavailable-device guidance | pending_later_biometrics_part | See the result-sheet/native fix plans. |
| BIO-024 | Selected method versus supported/used OS modality | pending_later_biometrics_part | See the result-sheet/native fix plans. |
| BIO-025 | Native prompt copy and custom CTA font inheritance | setup_and_scan_partial_implemented_remaining_biometrics_parts_pending | Scan UI and accessible Retry use explicit Geist. Device-prompt copy is generic to avoid promising a particular OS modality; iOS usage-description/native capability work remains pending. |
| BIO-026 | Shared glow distribution | setup_and_scan_partial_implemented_remaining_biometrics_parts_pending | Both scans now use the supplied original-alpha two-bloom background, as setup does. Result-sheet surface/backdrop remains for the next part. |
| BIO-027 | Duplicate setup Continue navigation | setup_implemented_pending_visual_review | Continue holds one navigation operation until the selected scan returns; cards/actions are disabled during handoff, then re-enabled with the selected method retained. |
| BIO-028 | Shrunk card text and inaccessible selection state | setup_implemented_pending_visual_review | Wrap title/badge naturally; keep text sizes and grow cards. Material/InkWell cards support keyboard activation and expose checked, mutually exclusive labels with full descriptions. |
| BIO-029 | Optional setup system Back exit | setup_implemented_pending_visual_review | System Back follows Not Right Now to Home. Neither path authenticates, enables enrollment, reports metadata or writes preferences; the caller still owns the once-per-device offered flag. |
| BIO-030 | Scan attempt ownership and late callbacks | implemented_pending_visual_review | Shared scan attempts invalidate late replies on exit/disposal, guard each persistence handoff, block Back during the in-flight server/local commit, and provide a safe root fallback to setup. |
| BIO-031 | Background/covered-route prompts and result presentation | implemented_pending_visual_review | Pause preparation off-screen. Wait for foreground/current route before prompting and before starting persistence/outcome UI. Once an authorized commit starts, allow it to settle but defer the result/navigation until visible. |
| BIO-032 | Retry ownership and accessible dismissed-failure recovery | implemented_pending_visual_review | Consume the result once after dismissal; a running/sheet guard owns retries. Add a visible keyboard/screen-reader-accessible Retry after failure dismissal. Both Back paths retain pushed setup selection. |
| BIO-033 | Misleading camera/progress and pending-state copy | implemented_pending_visual_review | Use the exported portrait clearly labelled Illustration, actual device-prompt copy, distinct preparation/availability/prompt/saving states and a partial decorative arc until a confirmed result. No app camera or fake authentication is introduced. |
| BIO-034 | Server/local enrollment reconciliation after partial failure | pending_native_enrollment_part | Track for the native enrollment part: define report/local ordering, compensation or reconciliation, re-enrollment and offline retry. Current failures do not show success or hand off Home, and late replies cannot enable local unlock. |
| BIO-035 | Result-sheet primary action can pop more than once | pending_result_sheet_part_source_observation | Add/verify a single-settlement guard for primary, close, barrier and system Back in the next result-sheet fix. Shared scan retry already prevents overlapping attempts; the sheet action itself remains a separate follow-up. |

After each part, show matching before/after and detailed next-fix gaps before proceeding. Synthetic evidence does not certify real OS authentication/enrollment, physical devices or iOS.

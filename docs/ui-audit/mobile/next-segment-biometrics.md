# Biometrics remediation register

**Setup and modality cards:** implemented, awaiting visual review. [Before/after gallery](segments/05-biometrics-setup/review.html).

**Next, before proceeding:** [Face/Fingerprint scan screens: exact gaps, proposed fixes and acceptance checks](next-fix-biometrics-scan.md).

The 29 Biometrics records include the 26 original observations and 3 newly identified setup flow/accessibility gaps. Original observations remain unchanged. The plain setup frame 408-18872 is canonical for this part; the alternate 356-10011 permission layout remains with native-flow review. Reinspection confirms Inter card typography, with Geist page heading/supporting copy/actions.

| ID | Area | Current progress | Implementation / next action |
|---|---|---|---|
| BIO-001 | Setup heading size | setup_implemented_pending_visual_review | 28px Geist700 heading, 36px line box, with normal system text scaling; no compact global scale. |
| BIO-002 | Supporting/card typography and wrapping | setup_implemented_pending_visual_review | Setup supporting copy is Geist14,18px line box,#C8C8C9. Reinspection corrected the card font assumption: Figma explicitly uses Inter18/700 titles,14/400 descriptions and11/600 badge. Licensed Inter variable font is bundled and scoped to these cards. |
| BIO-003 | Method card dimensions and padding | setup_implemented_pending_visual_review | 357.6px card width at reference390px;48px icon area;20px vertical/16px horizontal padding and approximately170px reference height. Cards grow with wrapped text; column caps at389.6px including32px padding. |
| BIO-004 | Card corners, selected border and shadow | setup_implemented_pending_visual_review | 16px top/24px bottom corners,2px selected#FF4B00 border,1px unselected white8.24% border; shadow offset0/8,blur16,black25.1%. |
| BIO-005 | Card fill | setup_implemented_pending_visual_review | Selected#232225 and unselected#1B1B1D reference surfaces. |
| BIO-006 | Face option icon tile | setup_implemented_pending_visual_review | Use the existing matching outlined face asset without the filled tile; fingerprint retains its48px rounded tile and24px asset. Shield is56px with28px asset. |
| BIO-007 | Custom primary CTA sizing | setup_implemented_pending_visual_review | 56px minimum primary pill,16px explicit Geist600 label,#FF4B00; button grows for system text. Secondary action has at least44px touch height. Global CTAs unchanged. |
| BIO-008 | Bottom actions placement | setup_implemented_pending_visual_review | 12px header gaps,18px heading-to-card/card-to-card gaps,46px cards-to-actions gap and10px action gap. Remove Spacer/IntrinsicHeight; scroll content within safe areas. |
| BIO-009 | Scan heading size and weight | pending_later_biometrics_part | See the next scan fix plan or later result/native-flow parts. |
| BIO-010 | Face viewport artwork | pending_later_biometrics_part | See the next scan fix plan or later result/native-flow parts. |
| BIO-011 | Face progress-ring size and layering | pending_later_biometrics_part | See the next scan fix plan or later result/native-flow parts. |
| BIO-012 | Fingerprint viewport, color, and glyph | pending_later_biometrics_part | See the next scan fix plan or later result/native-flow parts. |
| BIO-013 | Viewport and instruction placement | pending_later_biometrics_part | See the next scan fix plan or later result/native-flow parts. |
| BIO-014 | Modal backdrop | pending_later_biometrics_part | See the next scan fix plan or later result/native-flow parts. |
| BIO-015 | Result typography | pending_later_biometrics_part | See the next scan fix plan or later result/native-flow parts. |
| BIO-016 | Result badge scale and treatment | pending_later_biometrics_part | See the next scan fix plan or later result/native-flow parts. |
| BIO-017 | Failure colors | pending_later_biometrics_part | See the next scan fix plan or later result/native-flow parts. |
| BIO-018 | Sheet surface, corners and top border | pending_later_biometrics_part | See the next scan fix plan or later result/native-flow parts. |
| BIO-019 | Result-sheet vertical layout | pending_later_biometrics_part | See the next scan fix plan or later result/native-flow parts. |
| BIO-020 | Permission presentation and timing | pending_later_biometrics_part | See the next scan fix plan or later result/native-flow parts. |
| BIO-021 | Setup/permission reference variants disagree | setup_partial_implemented_remaining_biometrics_parts_pending | Plain Biometric Setup408-18872 is canonical for this part: shield and Not Right Now retained. Alternate356-10011 has different header/copy and a system prompt; its OS interaction remains in the later native-flow review. |
| BIO-022 | Result background contains unrelated/success content | pending_later_biometrics_part | See the next scan fix plan or later result/native-flow parts. |
| BIO-023 | Unavailable-device guidance | pending_later_biometrics_part | See the next scan fix plan or later result/native-flow parts. |
| BIO-024 | Selected method versus supported/used OS modality | pending_later_biometrics_part | See the next scan fix plan or later result/native-flow parts. |
| BIO-025 | Native prompt copy and custom CTA font inheritance | setup_partial_implemented_remaining_biometrics_parts_pending | Setup primary/secondary CTA fonts are explicit Geist. Scan/result CTA typography and iOS native usage prompt remain for later parts. |
| BIO-026 | Shared glow distribution | setup_partial_implemented_remaining_biometrics_parts_pending | Setup now uses the supplied original-alpha two-bloom artwork on#141313, behind a transparent Scaffold. Scan/result backgrounds remain pending. |
| BIO-027 | Duplicate setup Continue navigation | setup_implemented_pending_visual_review | Continue holds one navigation operation until the selected scan returns; cards/actions are disabled during handoff, then re-enabled with the selected method retained. |
| BIO-028 | Shrunk card text and inaccessible selection state | setup_implemented_pending_visual_review | Wrap title/badge naturally; keep text sizes and grow cards. Material/InkWell cards support keyboard activation and expose checked, mutually exclusive labels with full descriptions. |
| BIO-029 | Optional setup system Back exit | setup_implemented_pending_visual_review | System Back follows Not Right Now to Home. Neither path authenticates, enables enrollment, reports metadata or writes preferences; the caller still owns the once-per-device offered flag. |

Remaining order: scan UI, then success/failure sheets, then native permissions/capability/enrollment flows. BIO-021,025,026 have setup-only progress and retain their remaining platform/scan/result work. A chosen Face/Fingerprint label does not establish device support or force the OS authentication modality.

After every part, show before/after and detailed next-fix gaps before proceeding. No real authentication or enrollment was performed for setup captures.

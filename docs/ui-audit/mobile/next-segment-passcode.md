# Passcode remediation register

**Current:** [Create/Confirm review](segments/11-passcode-create-confirm/review.html), implemented awaiting visual review.

**Next proposed:** [Entry/keypad and caller authorization policy](next-fix-passcode-entry.md), not started. Success sheet is a later separate part.

25 Passcode findings are tracked. All prior observations remain unchanged; progress and visual approval are separate.

| ID | Area | Progress |
|---|---|---|
| PSC-001 | Input architecture | create_confirm_implemented_pending_visual_review |
| PSC-002 | Digit masking | create_confirm_implemented_pending_visual_review |
| PSC-003 | Additional header badge | create_confirm_implemented_pending_visual_review |
| PSC-004 | Additional manual action buttons | create_confirm_implemented_pending_visual_review |
| PSC-005 | Heading and supporting typography | create_confirm_implemented_pending_visual_review |
| PSC-006 | Vertical arrangement | create_confirm_implemented_pending_visual_review |
| PSC-007 | Key size and fill | pending_entry_or_success_part |
| PSC-008 | Keypad digit typography | pending_entry_or_success_part |
| PSC-009 | Indicator dot size and outline | pending_entry_or_success_part |
| PSC-010 | Heading/subtitle scale and wrapping | pending_entry_or_success_part |
| PSC-011 | Keypad layout and vertical span | pending_entry_or_success_part |
| PSC-012 | Delete icon style | pending_entry_or_success_part |
| PSC-013 | Modal backdrop | pending_entry_or_success_part |
| PSC-014 | Result typography and wrapping | pending_entry_or_success_part |
| PSC-015 | Result badge scale | pending_entry_or_success_part |
| PSC-016 | Sheet surface, corners and placement | pending_entry_or_success_part |
| PSC-017 | Continue button geometry | pending_entry_or_success_part |
| PSC-018 | Duplicate keypad digit in Create/Confirm | create_confirm_implemented_pending_visual_review |
| PSC-019 | Success background step and completion state | pending_entry_or_success_part |
| PSC-020 | Mismatch feedback clarity | create_confirm_implemented_pending_visual_review |
| PSC-021 | Success Continue label font inheritance | pending_entry_or_success_part |
| PSC-022 | Background glow construction | create_confirm_background_implemented_entry_success_pending |
| PSC-023 | Biometric action policy differs by caller | pending_entry_or_success_part |
| PSC-024 | Already-existing passcode response releases the session without verification | create_confirm_implemented_pending_visual_review |
| PSC-025 | Uncertain saving, input ownership and post-save continuation recovery | create_confirm_implemented_pending_visual_review |

PSC-018 deliberately uses the correct7,8,9 row. PSC-022 is partial: only Create/Confirm background treatment changed. Error/saving/recovery layouts are functional extensions to static references.

The existing unlock flow is still the subject of PSC-023 and the next part. Current creation conflict handling requires that flow instead of automatically granting access. Physical/native and live account checks remain unverified.

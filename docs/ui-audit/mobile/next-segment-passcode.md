# Passcode remediation register

**Current:** [Entry/keypad review](segments/12-passcode-entry/review.html), implemented awaiting visual/native review.

**Earlier:** [Create/Confirm review](segments/11-passcode-create-confirm/review.html).

**Next proposed:** [Success sheet](next-fix-passcode-success.md), not started.

28 Passcode findings are tracked. Original observations and implementation/visual acceptance remain separate.

| ID | Area | Progress |
|---|---|---|
| PSC-001 | Input architecture | create_confirm_implemented_pending_visual_review |
| PSC-002 | Digit masking | create_confirm_implemented_pending_visual_review |
| PSC-003 | Additional header badge | create_confirm_implemented_pending_visual_review |
| PSC-004 | Additional manual action buttons | create_confirm_implemented_pending_visual_review |
| PSC-005 | Heading and supporting typography | create_confirm_implemented_pending_visual_review |
| PSC-006 | Vertical arrangement | create_confirm_implemented_pending_visual_review |
| PSC-007 | Key size and fill | entry_implemented_pending_visual_native_review |
| PSC-008 | Keypad digit typography | entry_implemented_pending_visual_native_review |
| PSC-009 | Indicator dot size and outline | entry_implemented_pending_visual_native_review |
| PSC-010 | Heading/subtitle scale and wrapping | entry_implemented_pending_visual_native_review |
| PSC-011 | Keypad layout and vertical span | entry_implemented_pending_visual_native_review |
| PSC-012 | Delete icon style | entry_implemented_pending_visual_native_review |
| PSC-013 | Modal backdrop | pending_success_part |
| PSC-014 | Result typography and wrapping | pending_success_part |
| PSC-015 | Result badge scale | pending_success_part |
| PSC-016 | Sheet surface, corners and placement | pending_success_part |
| PSC-017 | Continue button geometry | pending_success_part |
| PSC-018 | Duplicate keypad digit in Create/Confirm | create_confirm_implemented_pending_visual_review |
| PSC-019 | Success background step and completion state | pending_success_part |
| PSC-020 | Mismatch feedback clarity | create_confirm_implemented_pending_visual_review |
| PSC-021 | Success Continue label font inheritance | pending_success_part |
| PSC-022 | Background glow construction | create_entry_background_implemented_success_pending |
| PSC-023 | Biometric action policy differs by caller | entry_implemented_pending_visual_native_review |
| PSC-024 | Already-existing passcode response releases the session without verification | create_confirm_implemented_pending_visual_review |
| PSC-025 | Uncertain saving, input ownership and post-save continuation recovery | create_confirm_implemented_pending_visual_review |
| PSC-026 | Native fallback ignores enrollment policy and can hand off an empty PIN | entry_implemented_pending_visual_native_review |
| PSC-027 | Mounted but abandoned Entry results retain unlock/callback authority | entry_implemented_pending_visual_native_review |
| PSC-028 | PIN validation infers success from HTTP completion without confirmation body | entry_implemented_pending_visual_native_review |

PSC-018 deliberately uses7,8,9. PSC-022 remains partial only for the Success-sheet backdrop. Session and transaction copy differ truthfully. Native/device/live account outcomes are not certified by widget captures.

# Passcode remediation register

**Current:** [Success sheet and handoff review](segments/13-passcode-success/review.html), implemented awaiting visual review.

**Earlier:** [Create/Confirm](segments/11-passcode-create-confirm/review.html) · [Entry/keypad](segments/12-passcode-entry/review.html).

**Next proposed:** [KYC entry/cards](next-fix-kyc-entry.md), not started.

30 Passcode findings tracked. Original observations and implementation/visual acceptance remain separate.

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
| PSC-013 | Modal backdrop | success_implemented_pending_visual_review |
| PSC-014 | Result typography and wrapping | success_implemented_pending_visual_review |
| PSC-015 | Result badge scale | success_implemented_pending_visual_review |
| PSC-016 | Sheet surface, corners and placement | success_implemented_pending_visual_review |
| PSC-017 | Continue button geometry | success_implemented_pending_visual_review |
| PSC-018 | Duplicate keypad digit in Create/Confirm | create_confirm_implemented_pending_visual_review |
| PSC-019 | Success background step and completion state | success_implemented_pending_visual_review |
| PSC-020 | Mismatch feedback clarity | create_confirm_implemented_pending_visual_review |
| PSC-021 | Success Continue label font inheritance | success_implemented_pending_visual_review |
| PSC-022 | Background glow construction | success_implemented_pending_visual_review |
| PSC-023 | Biometric action policy differs by caller | entry_implemented_pending_visual_native_review |
| PSC-024 | Already-existing passcode response releases the session without verification | create_confirm_implemented_pending_visual_review |
| PSC-025 | Uncertain saving, input ownership and post-save continuation recovery | create_confirm_implemented_pending_visual_review |
| PSC-026 | Native fallback ignores enrollment policy and can hand off an empty PIN | entry_implemented_pending_visual_native_review |
| PSC-027 | Mounted but abandoned Entry results retain unlock/callback authority | entry_implemented_pending_visual_native_review |
| PSC-028 | PIN validation infers success from HTTP completion without confirmation body | entry_implemented_pending_visual_native_review |
| PSC-029 | Success dismissal can pop its presenter and completes before reverse transition | success_implemented_pending_visual_review |
| PSC-030 | Post-save handoff resumes after visibility loss and consumes capability errors | success_implemented_pending_visual_review |

PSC-018 keeps7,8,9. PSC-019 retains the confirmed four-dot Confirm background. PSC-022 now includes Success dimming. Physical/native/live validation remains pending.

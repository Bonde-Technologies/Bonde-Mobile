# Home — consolidated screen segment

Home is one segment covering all30 Home findings, including UI, behavior, state handling, accessibility and responsiveness. Component tasks are tracked inside this segment; they do not require moving to a new segment.

## Existing implementation evidence

- [Header, balance and verification reminders](segments/18-home-header-balance/review.html).
- [Quick actions and destination handoffs](segments/19-home-quick-actions/review.html).

These galleries remain historical evidence. User visual approval, native/device and live checks remain pending as recorded.

## Remaining work in this same segment

- HOM-012–017: Insight/Talk proportions, styling, composer activation and owned chat handoffs; remove excess layout space. [Detailed component scope](next-fix-home-insight-talk.md).
- HOM-018/019: recent transaction presentation and correct positive/negative meaning and icons.
- HOM-023/024: bottom navigation styling and center-action destination, including the effects on other tabs.
- Whole-screen acceptance: loading, empty, error/stale states; safe areas, keyboard, narrow/large screens, large text, focus order and return/session ownership. Combine before/after evidence for the entire Home screen.
- Explicit decisions: authoritative spending metric/period, unavailable daily-change data, and peach-promotion eligibility/deadline. Keep truthful data and existing approved behavior while decisions remain unresolved.

Complete and review this Home scope before moving to AI. No remaining Home implementation is included in this documentation consolidation.

## Full finding register

Canonical observations remain unchanged. Progress below distinguishes implemented work from acceptance and unresolved decisions.

| ID | Area | Progress |
|---|---|---|
| HOM-001 | Profile avatar shape and size | home_header_balance_implemented_pending_visual_native_live_review |
| HOM-002 | Greeting text and typography | home_header_balance_implemented_pending_visual_native_live_review |
| HOM-003 | Home horizontal insets | home_header_balance_implemented_pending_visual_native_live_review |
| HOM-004 | Balance card geometry | home_header_balance_implemented_pending_visual_native_live_review |
| HOM-005 | Balance typography | home_header_balance_implemented_pending_visual_native_live_review |
| HOM-006 | Balance gradient and grain | home_header_balance_implemented_pending_visual_native_live_review |
| HOM-007 | Missing daily balance change | verified_api_delta_unavailable_design_decision_pending |
| HOM-008 | ACTIVE badge placement and empty state | home_header_balance_implemented_pending_visual_native_live_review |
| HOM-009 | Visibility-toggle icon convention | home_header_balance_implemented_pending_visual_native_live_review |
| HOM-010 | Dashboard currency specification | home_header_balance_implemented_pending_visual_native_live_review |
| HOM-011 | Quick-action scale, fill and border | home_quick_actions_implemented_pending_visual_native_live_review |
| HOM-012 | Bonde Insight content | not_started |
| HOM-013 | Insight/Talk composition proportions | not_started |
| HOM-014 | Talk card styling | not_started |
| HOM-015 | Home composer shape, outline and typeface | not_started |
| HOM-016 | Inactive Home chat entry and controls | not_started |
| HOM-017 | Excess gap before recent transactions | not_started |
| HOM-018 | Home transaction card visual treatment | not_started |
| HOM-019 | Transaction icon and positive/negative meaning | not_started |
| HOM-020 | Compact verification banner | home_header_balance_implemented_pending_visual_native_live_review |
| HOM-021 | Alternate peach KYC promotion | open_design_data_decision |
| HOM-022 | Multiple verification reminder policy | home_header_balance_implemented_pending_visual_native_live_review |
| HOM-023 | Bottom navigation styling | not_started |
| HOM-024 | Center navigation action destination | not_started |
| HOM-025 | Loading, stale data and failure states | home_header_balance_implemented_pending_visual_native_live_review |
| HOM-026 | Meaning of empty Home and below-fold content | home_header_balance_implemented_pending_visual_native_live_review |
| HOM-027 | Header and reminder continuations outlive their original Home intent | home_quick_actions_implemented_pending_visual_native_live_review |
| HOM-028 | Disposed Home requests can still publish into the shared feed | home_header_balance_implemented_pending_visual_native_live_review |
| HOM-029 | Activity bypasses owned navigation and shortcut callbacks can outlive Home | home_quick_actions_implemented_pending_visual_native_live_review |
| HOM-030 | Labelled quick-action semantics omit the button role | home_quick_actions_implemented_pending_visual_native_live_review |

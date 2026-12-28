# Home — consolidated screen review

Implementation is complete for the supported Home scope, pending user visual/native/live review. [Full-screen before/after and checks](segments/20-home-complete/review.html). No AI segment redesign has started.

The screen combines header/balance/reminders,quick actions,Insight/Talk and active chat entry,recent transactions,navigation,and loading/empty/stale/failure states. [Earlier header evidence](segments/18-home-header-balance/review.html) and [quick-action evidence](segments/19-home-quick-actions/review.html) remain supporting history.

## Explicit upstream exceptions

- HOM-007: no authoritative daily balance-change field;the sample delta remains omitted.
- HOM-021: no promotion eligibility/deadline contract;the approved compact reminder and phone-first priority remain.

These are not fabricated or marked visually accepted. Physical-device/native typography,keyboard/picker/recorder behavior,live data/provider behavior and user visual approval remain pending. Widget captures include the real app shell but do not render OS status/keyboard chrome.

## Full finding register

All canonical observations are preserved. Implementation progress and acceptance remain separate.

| ID | Area | Progress |
|---|---|---|
| HOM-001 | Profile avatar shape and size | home_screen_implemented_pending_visual_native_live_review |
| HOM-002 | Greeting text and typography | home_screen_implemented_pending_visual_native_live_review |
| HOM-003 | Home horizontal insets | home_screen_implemented_pending_visual_native_live_review |
| HOM-004 | Balance card geometry | home_screen_implemented_pending_visual_native_live_review |
| HOM-005 | Balance typography | home_screen_implemented_pending_visual_native_live_review |
| HOM-006 | Balance gradient and grain | home_screen_implemented_pending_visual_native_live_review |
| HOM-007 | Missing daily balance change | upstream_data_exception_daily_delta_omitted |
| HOM-008 | ACTIVE badge placement and empty state | home_screen_implemented_pending_visual_native_live_review |
| HOM-009 | Visibility-toggle icon convention | home_screen_implemented_pending_visual_native_live_review |
| HOM-010 | Dashboard currency specification | home_screen_implemented_pending_visual_native_live_review |
| HOM-011 | Quick-action scale, fill and border | home_screen_implemented_pending_visual_native_live_review |
| HOM-012 | Bonde Insight content | home_screen_implemented_pending_visual_native_live_review |
| HOM-013 | Insight/Talk composition proportions | home_screen_implemented_pending_visual_native_live_review |
| HOM-014 | Talk card styling | home_screen_implemented_pending_visual_native_live_review |
| HOM-015 | Home composer shape, outline and typeface | home_screen_implemented_pending_visual_native_live_review |
| HOM-016 | Inactive Home chat entry and controls | home_screen_implemented_pending_visual_native_live_review |
| HOM-017 | Excess gap before recent transactions | home_screen_implemented_pending_visual_native_live_review |
| HOM-018 | Home transaction card visual treatment | home_screen_implemented_pending_visual_native_live_review |
| HOM-019 | Transaction icon and positive/negative meaning | home_screen_implemented_pending_visual_native_live_review |
| HOM-020 | Compact verification banner | home_screen_implemented_pending_visual_native_live_review |
| HOM-021 | Alternate peach KYC promotion | upstream_data_exception_compact_reminder_retained |
| HOM-022 | Multiple verification reminder policy | home_screen_implemented_pending_visual_native_live_review |
| HOM-023 | Bottom navigation styling | home_screen_implemented_pending_visual_native_live_review |
| HOM-024 | Center navigation action destination | home_screen_implemented_pending_visual_native_live_review |
| HOM-025 | Loading, stale data and failure states | home_screen_implemented_pending_visual_native_live_review |
| HOM-026 | Meaning of empty Home and below-fold content | home_screen_implemented_pending_visual_native_live_review |
| HOM-027 | Header and reminder continuations outlive their original Home intent | home_screen_implemented_pending_visual_native_live_review |
| HOM-028 | Disposed Home requests can still publish into the shared feed | home_screen_implemented_pending_visual_native_live_review |
| HOM-029 | Activity bypasses owned navigation and shortcut callbacks can outlive Home | home_screen_implemented_pending_visual_native_live_review |
| HOM-030 | Labelled quick-action semantics omit the button role | home_screen_implemented_pending_visual_native_live_review |
| HOM-031 | Recent activity handoffs bypass the live Home owner | home_screen_implemented_pending_visual_native_live_review |
| HOM-032 | Deferred Home media-entry intention lacks route/session ownership | home_screen_implemented_pending_visual_native_live_review |

## Next segment

[AI—complete supported implementation and39 finding updates](next-segment-ai.md) is now implemented. Its full review is the current review unit;[Agent Cards](next-segment-agent-cards.md) is next and not started.

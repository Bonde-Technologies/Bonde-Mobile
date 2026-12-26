> Historical component proposal,now implemented inside the consolidated [Home screen review](next-segment-home.md). The authoritative existing wallet-budget contract resolved the ratio/period question;unsupported daily-change/promotion data remains explicit. Original proposal follows for traceability.

# Next proposed fix: Home Insight/Talk composition and chat entry

Status: proposed component task within the consolidated [Home screen segment](next-segment-home.md), not started. Review [Home quick-action before/after](segments/19-home-quick-actions/review.html) first. Continue on `feat/mobile-figma-ui-remediation`.

## Recorded gaps and bounded changes

| Finding | Gap | Proposed work |
|---|---|---|
| HOM-012 | Figma shows monthly-limit percentage and days remaining; the app shows purchase totals and budgets. | Establish an authoritative reporting period and matching metric before deriving a percentage. Current spend covers all cards, while the budget denominator covers active budgeted cards: these are not automatically the same cohort. Retain truthful totals if unsupported. Never copy the sample 64%/12 days. |
| HOM-013 | Combined reference is about 357.6×256px; oversized headings, dashed border, a reserved 60px spacer and raw −54px translation make the app taller. | Reinspect reference geometry and build a naturally sized composition that grows with real copy and text scaling. |
| HOM-014 | Talk uses 18px padding, 21.6px corners, no outline, heavy shadow and a 19.8px title. | Match the compact outlined dark surface, title hierarchy and internal spacing. |
| HOM-015 | Composer differs in shape, border, padding and font. | Reinspect the 325×54px reference: radius24, #232225 fill, 1px white8.24% outline, 10px padding, Inter14 regular hint #C8C8C9. Preserve accessible targets and natural growth. |
| HOM-016 | Home sets interactive:false with no callbacks; text, add, microphone and send are inactive. | Connect an owned handoff to existing ChatScreen initialQuery/initialAction support. Send only on explicit user intent; prevent duplicate chat entry. Route attachment/voice intentions through existing chat flows and normal permissions. Preserve draft/selection where appropriate and handle Back, cancellation, background and session replacement. Opening chat performs no financial operation. Exact Figma tap destinations still require confirmation during inspection. |
| HOM-017 | Translation retains allocated space, leaving roughly 80px before recent transactions versus about28px in the reference. | Correct the composition's layout bounds and following gap. Recent-row styling is another task in the same Home segment. |

Prefer a Home-specific composition or opt-in shared styles so the later AI segment is not silently redesigned. Inspect existing chat contracts before selecting the smallest handoff implementation; no Chat implementation is included in the quick-action batch.

## Checks and review

Capture before/after across 320–600px, foldable and notched landscape, 150%/200% text, long copy and keyboard insets. Check loading, stale and error data, currency glyph readability, draft preservation, single send, attachment/microphone cancellation, route return and session ownership. Use controlled data and permissions. Record any newly demonstrated gaps separately, update the audit and show images before proceeding.

HOM-018/019 recent transaction rows and bottom navigation remain pending tasks in the same Home segment. The spending metric definition is an unresolved data decision, not permission to invent statistics. Native/device fidelity and live provider behavior remain separate validation.

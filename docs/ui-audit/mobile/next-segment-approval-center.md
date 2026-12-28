Current implementation: [Approval Center complete review](segments/23-approval-center-complete/review.html),pending visual/native/live approval with explicit contract exceptions. The original planning scope below is retained as history. Next: [Notifications](next-segment-notifications.md).

# Next proposed segment: Approval Center — complete screen and decision flows

Status: not started. Remain on `feat/mobile-figma-ui-remediation`. Review the complete Agent Cards gallery before starting. All31 original Approval Center findings belong to one segment.

## What needs fixing

1. **Approval feed (APR-001–006,019–020,027,031):** tabs, date/age grouping, merchant glyphs, chips, card surfaces, inline button order and security context. A decision must remove an item from Pending and refresh the feed after returning from detail.
2. **Detail and context (APR-007–013,015,021–026,030):** summary container, amount/period, subtitle and frequency, AI recommendation/context, recurring estimate, payment metadata and risk guidance. Decided details must not invite another decision. Reconcile ambiguous titles, standalone transfer fragment and conflicting reference examples by node ID.
3. **Decision flow (APR-014,016–018,028–029):** Modify/Modify Budget support, passcode/biometric entry, authorization for approve and decline, outcome versus merchant retry, CTA geometry and loading/empty/error/verification states.

## Implementation order and acceptance

Reinspect Figma and current API first, archive actual before screens, then implement the supported complete feed/detail/decision flows. Verify compact and large phones, 200% text, landscape/notches, keyboard and tablet. Test duplicate decisions, route/account changes during auth, returning from detail, failed/pending decisions and truthful outcome labels. Show the complete before/after and next Notifications scope before moving on.

## Contract questions to check before implementation

The API must establish whether budget modification, AI explanation/risk metadata and biometric authorization are supported. Do not invent merchant logos, currency/frequency/risk facts, completed payment status or a merchant retry from a decision response. Any unresolved gap becomes an explicit integration exception or a concrete product question.

## All31 canonical findings

| ID | Area | Classification |
|---|---|---|
| APR-001 | Filter-tab visual treatment | confirmed_difference |
| APR-002 | Feed grouping and age labels | confirmed_difference |
| APR-003 | Merchant/approval avatar colors and glyphs | visual_difference |
| APR-004 | Additional status chip and billing-tag layout | confirmed_difference |
| APR-005 | Approval card surfaces, divider and typography | visual_difference |
| APR-006 | Inline decision-button order and appearance | confirmed_difference |
| APR-007 | Detail summary-card container | confirmed_difference |
| APR-008 | Detail amount typography and period suffix | confirmed_difference |
| APR-009 | Header subtitle and frequency-tag treatment | confirmed_difference |
| APR-010 | Missing AI context/recommendation panel | confirmed_difference |
| APR-011 | Recurring-estimate banner placement and scope | confirmed_difference |
| APR-012 | Payment-details rows and spacing | visual_difference |
| APR-013 | Payment metadata source and meaning | design_question |
| APR-014 | Missing Modify and Modify Budget flow | implementation_flow_gap |
| APR-015 | Unusual-activity banner and risk panel | design_question |
| APR-016 | Passcode versus biometric approval | implementation_flow_gap |
| APR-017 | Authentication on both decisions | design_question |
| APR-018 | Approval outcome and merchant-retry contract | design_question |
| APR-019 | Pending-filter membership after inline decision | implementation_flow_gap |
| APR-020 | Stale list after deciding in detail and returning | implementation_flow_gap |
| APR-021 | Contradictory copy on decided approvals | implementation_flow_gap |
| APR-022 | Detail titles and reference navigation ambiguity | design_question |
| APR-023 | Standalone transfer-confirmation fragment | design_question |
| APR-024 | Reference filter and risk-example inconsistencies | design_question |
| APR-025 | Verification-state outcomes are underspecified | design_question |
| APR-026 | Reference currency versus supported approval data | design_question |
| APR-027 | Page glow strength and composition | visual_estimate |
| APR-028 | Detail CTA dimensions, shape and icons | visual_difference |
| APR-029 | Unspecified empty, loading, failure and decided-detail designs | design_question |
| APR-030 | Deriving approval subtype from generic transaction fields | design_question |
| APR-031 | Security-review context for inline list decisions | design_question |

> Implemented as one complete segment on2026-12-27. [Current review](segments/24-notifications-complete/review.html). Native/runtime and intentional flow exceptions remain explicit. The proposal below is historical. Next: [Wallet](next-segment-wallet.md).

# Next proposed segment: Notifications — complete screen and related flows

Status: not started. Continue on `feat/mobile-figma-ui-remediation` after reviewing the Approval Center comparisons. All23 original notification findings belong to one segment.

## What needs fixing

1. **Permission introduction (NTF-001–007):** heading/copy,bell illustration,composition,CTA spacing,when the system prompt is requested,and denial recovery. Confirm the OS-owned prompt separately from the app-designed introduction.
2. **Notification feed (NTF-008–016,021–023):** title,filters/unread badge,card geometry,unread marker,glyph mapping,timestamps,wrapping,glow and loading/empty/error states. Unread totals must not be inferred from a single loaded page.
3. **Actions and delivery (NTF-017–020):** read-on-open versus inline approval controls,authentication/outcome,destination ownership and native lock-screen/push delivery.

Inspect Figma and the actual notification payloads first. Reconcile populated/empty feed,filter tabs,unread/read surfaces,category/avatar glyphs,age/date grouping,type/spacing and action placement. Verify mark-read/mark-all-read behavior,unread counts,pagination,pull-to-refresh and returning from a notification destination.

Check every supported notification destination against its real payload: correct approval,transaction,card or support target;missing/retired targets must recover cleanly. Notification delivery and push/deep-link behavior need their own native checks. Do not invent destinations or mark an action complete from a toast alone.

## Planned order and acceptance

Archive real before screens;implement the complete supported notification screen and related states as one segment. Check compact/large phones,200% text,notched landscape,keyboard insets and tablet. Verify duplicate read actions,stale reads after account changes,errors/retry,back navigation and the owned return refresh. Update the same audit,show full-screen before/after and present the next Wallet scope before starting it.

## Decisions and limits to resolve

Reconfirm notification categories,read-count semantics,per-item destinations and native push permissions/delivery against current contracts. Unspecified Figma states and absent server metadata remain explicit questions or integration exceptions;no live push/account mutation is implied by the UI work.

## All23 canonical findings

| ID | Area | Classification |
|---|---|---|
| NTF-001 | Permission introduction composition | confirmed_difference |
| NTF-002 | Permission heading and explanatory copy | confirmed_difference |
| NTF-003 | Permission bell illustration | visual_difference |
| NTF-004 | Permission actions and spacing | visual_difference |
| NTF-005 | Permission request sequence | implementation_flow_gap |
| NTF-006 | Native system prompt text and appearance | design_question |
| NTF-007 | Permission denial recovery | design_question |
| NTF-008 | Feed page title | confirmed_difference |
| NTF-009 | Filter control shape, position and badge | visual_difference |
| NTF-010 | Notification card surface and geometry | confirmed_difference |
| NTF-011 | Card unread indicator | confirmed_difference |
| NTF-012 | Icon containers and event mapping | confirmed_difference |
| NTF-013 | Feed timestamp precision | confirmed_difference |
| NTF-014 | Card text hierarchy and wrapping | visual_difference |
| NTF-015 | Approval action order and Decline styling | confirmed_difference |
| NTF-016 | Unread badge uses loaded-page count | implementation_flow_gap |
| NTF-017 | Opening a pending approval removes inline decisions | implementation_flow_gap |
| NTF-018 | Read-on-open and destination contract | design_question |
| NTF-019 | Inline approval authentication and outcome | design_question |
| NTF-020 | Lock screen reference and native delivery | design_question |
| NTF-021 | Empty, loading and failure references | design_question |
| NTF-022 | Reference sample content consistency | design_question |
| NTF-023 | Background glow | visual_estimate |

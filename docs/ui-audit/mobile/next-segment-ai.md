# Next proposed segment: AI

Status: not started. Continue on feat/mobile-figma-ui-remediation after the consolidated [Home review](next-segment-home.md). Treat this entire screen and its related states/flows as one segment,not separate approvals for each component.

## Proposed complete scope

- AI-001–011: welcome copy/type/branding,real supported suggestions,typing state,toolbar/title,background,composer,bubble alignment,timestamps and thinking/error indicators.
- AI-012–018: history metadata/layout,multiple options,single-item previews,review/detail surfaces,available fare/specification information and existing approval authentication.
- AI-019–029: assisted versus automatic checkout,payment methods/saved cards,delivery addresses,execution timeline,outcomes/reopened cards,unable-to-complete recovery,and merchant browser/connection/consent. Preserve server authorization,real fees,explicit commitment and current financial gates. A visual fix must not imply an unsupported purchase capability.
- AI-030–035: low/exhausted credits,usage panel,real Free/Premium entitlements and navigation,reference-data inconsistencies,and media/billing/error states without dedicated Figma designs.
- Reinspect Figma and current contracts before implementing. Home now forwards drafts and media entry safely;continue auditing ongoing picker/upload/record/transcript lifetimes,permission denials,cancellation,session changes and route return in the complete AI flow. Home handoff tests are not sign-off for all AI behavior.

## Decisions and checks before acceptance

Use authoritative catalogue,price,fare rules,merchant integration,payment/approval status and plan data. Resolve product-scope,authentication and merchant-consent ambiguities;record supported fallbacks where a reference capability is absent. Never copy conflicting sample amounts or imply completion from an HTTP response alone.

Capture the entire screen/flow at320–600px,foldable/notched landscape,large text and keyboard states. Verify suggestion/send/media intent,Back and cancellation,loading/thinking/retry,credit gating,duplicate submission,and session/route ownership using controlled APIs and permissions. Show consolidated before/after and the following Agent Cards segment scope before moving on. Native/provider/live validation remains explicitly separate.

## All35 canonical AI findings

| ID | Area | Classification |
|---|---|---|
| AI-001 | Welcome message | confirmed_difference |
| AI-002 | Welcome typography | confirmed_difference |
| AI-003 | Assistant branding | confirmed_difference |
| AI-004 | Suggestion set and product scope | design_question |
| AI-005 | Typing state suggestion layout | confirmed_difference |
| AI-006 | Chat toolbar and conversation title | confirmed_difference |
| AI-007 | Welcome background | confirmed_difference |
| AI-008 | Composer styling | confirmed_difference |
| AI-009 | Conversation vertical alignment | confirmed_difference |
| AI-010 | Reopened message timestamps | confirmed_difference |
| AI-011 | Thinking indicator and bubbles | visual_difference |
| AI-012 | Chat-history status metadata | confirmed_difference |
| AI-013 | History visual layout | visual_difference |
| AI-014 | Multiple-option list density | visual_difference |
| AI-015 | Product review surfaces and action styling | visual_difference |
| AI-016 | Single-item preview presentation | confirmed_difference |
| AI-017 | Item-specific detail presentation and fare rules | design_question |
| AI-018 | Approval authentication step | design_question |
| AI-019 | Assisted versus automatic checkout | implementation_flow_gap |
| AI-020 | Payment-method choice screen | confirmed_difference |
| AI-021 | Saved-card selection and commitment | confirmed_difference |
| AI-022 | Delivery-address chooser | confirmed_difference |
| AI-023 | Address form and footer presentation | visual_difference |
| AI-024 | Checkout execution timeline | implementation_flow_gap |
| AI-025 | Purchase-success result sheets | implementation_flow_gap |
| AI-026 | Reopened purchase outcome cards | implementation_flow_gap |
| AI-027 | Unable-to-complete fallback | implementation_flow_gap |
| AI-028 | Merchant browser chrome and return actions | confirmed_difference |
| AI-029 | Merchant connection, account confirmation and consent | design_question |
| AI-030 | Low-credit header treatment | confirmed_difference |
| AI-031 | Credit-usage panel | implementation_flow_gap |
| AI-032 | Exhausted-credit explanation and composer | confirmed_difference |
| AI-033 | Free versus Premium plan policy and navigation | design_question |
| AI-034 | Reference data inconsistencies | design_question |
| AI-035 | Additional media, billing and error states without reference designs | design_question |

The master audit retains the full Figma-versus-mobile observations and evidence for each ID. No original finding was removed or reclassified.

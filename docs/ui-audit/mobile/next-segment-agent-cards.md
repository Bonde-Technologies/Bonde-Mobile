Current implementation: [complete Agent Cards review](segments/22-agent-cards-complete/review.html), pending visual/native/live validation with documented contract exceptions. The original planning scope below is retained as history. Next: [Approval Center](next-segment-approval-center.md).

# Next proposed segment: Agent Cards — complete screen and related flows

Status: not started. Continue on `feat/mobile-figma-ui-remediation` only after the complete AI before/after review. All37 existing findings belong to one segment,including empty/populated lists,card details,creation,rules,security and lifecycle states.

## What needs fixing

1. **Card list and details (CARD-001–015):** empty illustration/copy,search,stack arrangement,card proportions/type/pattern/shadow,copy feedback and secure reveal entry. Reconcile the extra balance panel,spend-limit versus progress meaning,merchant allowlists,rule/status panels,transaction rows,filter geometry and supported menu actions.
2. **Create and review (CARD-016–028,CARD-037):** titles,step header,type tiles,input/container geometry,verified merchant picker,category search,budget scope/notifications,switches,review layout and pill CTAs. Confirm real issuance network,currency,fees,KYC,authorization and pending-issuance behavior. Existing server policy and security gates remain authoritative.
3. **Edit and lifecycle (CARD-029–036):** shared rule-form behavior,Pause/Destroy sheets,activity/history,capacity/downgrade sheets,funding/error states and inconsistent reference samples. Reconcile Destroy versus permanent deletion with backend retention requirements;financial history must not disappear because a mockup omits it.

## Planned internal order

Reinspect the Figma Agent Cards group and current API/models;archive real before screens;implement list/details and all related creation/edit/lifecycle states together;verify the complete flow;then present one consolidated full-screen before/after gallery. These are implementation steps within one segment,not separate partial-screen approvals.

## Acceptance checks

- Actual Flutter captures at compact/standard/large phones,large text,keyboard,foldable/tablet and notched landscape sizes. Scrollable content and44px targets must stay reachable.
- Real card type,network,currency,balance,limits,merchant metadata,fees,capacity and provider status;no invented PAN,CVV,merchant logo,progress or successful issuance.
- Explicit consent and authorization for create/fund/rule/pause/destroy actions;secure reveal/copy requires the established gates. Testing uses mocks/disposable fixtures and does not issue,fund,delete or expose a live card.
- Duplicate-submit prevention,stale request/session cancellation,Back/return refresh,pending/error recovery and correct settings/activity handoffs.
- Update the same master audit,preserve prior findings,and show the next Approval Center scope before starting it.

## Decisions to resolve during inspection

Figma sample network/currency/fees may differ from the issuer. Merchant enrollment eligibility,budget periods/thresholds,card-capacity rules and destructive wording must be checked against supported behavior. Bring any unresolved product choice back with concrete evidence;do not silently substitute sample values or remove retained history.

## All37 canonical findings

| ID | Area | Classification |
|---|---|---|
| CARD-001 | Empty-card panel, illustration and copy | confirmed_difference |
| CARD-002 | Card-list search | visual_difference |
| CARD-003 | Populated card-stack layout | confirmed_difference |
| CARD-004 | Card-face proportions and typography | visual_difference |
| CARD-005 | Card pattern and shadow | visual_difference |
| CARD-006 | Sensitive card-data presentation | design_question |
| CARD-007 | Card-copy affordances and success feedback | implementation_flow_gap |
| CARD-008 | Two-tap entry into secure reveal | implementation_flow_gap |
| CARD-009 | Extra card balance panel | confirmed_difference |
| CARD-010 | Limit amount versus spending-progress meaning | design_question |
| CARD-011 | Merchant allowlist display | confirmed_difference |
| CARD-012 | Rule-panel spacing and status treatment | visual_difference |
| CARD-013 | Card transaction-row visuals | visual_difference |
| CARD-014 | Additional card-menu financial actions | design_question |
| CARD-015 | Card-filter sheet geometry | visual_difference |
| CARD-016 | Creation title and step-header sizing | visual_difference |
| CARD-017 | Card-type tiles | visual_difference |
| CARD-018 | Issuance network, currency and fee requirements | design_question |
| CARD-019 | Rule form inputs and containers | visual_difference |
| CARD-020 | Self-destruct usage controls and review value | design_question |
| CARD-021 | Verified merchant picker presentation | confirmed_difference |
| CARD-022 | Merchant enrollment and unknown-merchant handling | design_question |
| CARD-023 | Category chooser search, options and header | confirmed_difference |
| CARD-024 | Budget time scope and exhaustion behavior | design_question |
| CARD-025 | Low-budget notification threshold | design_question |
| CARD-026 | Switch styling and review interactivity | visual_difference |
| CARD-027 | Review composition | visual_difference |
| CARD-028 | Create authorization, KYC and pending issuance states | design_question |
| CARD-029 | Edit Rules field order and form reuse | confirmed_difference |
| CARD-030 | Pause/Destroy confirmation-sheet styling | visual_difference |
| CARD-031 | Destroy meaning and retained financial history | design_question |
| CARD-032 | Permanent-delete screen and action | design_question |
| CARD-033 | Card activity/history presentation | visual_difference |
| CARD-034 | Capacity and downgrade-sheet proportions | visual_difference |
| CARD-035 | Unspecified availability, funding and failure states | design_question |
| CARD-036 | Reference copy and sample inconsistencies | design_question |
| CARD-037 | Primary CTA dimensions and corner shape | visual_difference |

No Agent Cards implementation has started in this AI batch.

> Implementation now available: [complete Wallet review](segments/25-wallet-complete/review.html). Original37 plus4 current flow findings;visual/native/provider sign-off remains pending. This is the historical proposed scope.

# Next proposed segment: Wallet — complete screen and related flows

Status: not started. Same branch `feat/mobile-figma-ui-remediation`. Review Notifications before starting Wallet. All37 canonical Wallet findings are one review unit; current classifications are preserved.

## What needs fixing

1. **Wallet overview:** currency selector,balances,account/bank card,copy/reveal affordances,actions,spacing,typography,icons and history layout against each Figma state.
2. **Add money and bank transfer:** correct currency/account selection,bank/beneficiary details,copy feedback,instructions,amount validation and honest pending/error/success outcomes. Confirm actual backend/provider support first.
3. **Withdraw and transfer:** recipient selection,bank/account/name lookup,amount/fee/available-balance handling,confirmation and passcode ownership. Never infer successful money movement from navigation or a toast.
4. **Conversion:** supported currency pair,quote/rate/fee/expiry,review/confirmation and confirmed receipt. Missing rails,limits or conversion APIs stay explicit integration exceptions.
5. **Recovery and handoffs:** KYC/banking readiness,transaction/detail links,refresh on owned return,single-flight commands,late callbacks,account changes,background/route cancellation and ambiguous outcomes.
6. **Responsiveness and evidence:** compact/large phones,200% text,notched landscape,keyboard insets and tablet; preserve real baseline and produce full-screen before/after for the complete Wallet segment.

Do not start a live transfer,withdrawal,conversion,beneficiary mutation or provider setup during fixture verification. API availability and field semantics must be checked before choosing a faithful supported flow. No Wallet source changes were made in the Notifications segment.

## All37 canonical findings

| ID | Area | Classification |
|---|---|---|
| WAL-001 | Dashboard balance-card hierarchy | confirmed_difference |
| WAL-002 | Additional banking-verification panel | confirmed_difference |
| WAL-003 | Dashboard spacing, actions and overall surfaces | visual_difference |
| WAL-004 | Available/Pending/Reserved meaning | design_question |
| WAL-005 | Spending-limit panel proportions | visual_difference |
| WAL-006 | Recent transaction icons, dates and statuses | confirmed_difference |
| WAL-007 | Transaction rows do not open details | implementation_flow_gap |
| WAL-008 | Successful label while approval is pending | implementation_flow_gap |
| WAL-009 | View all destinations | design_question |
| WAL-010 | Currency scope and symbol formatting | design_question |
| WAL-011 | Amount entry and keypad | visual_difference |
| WAL-012 | Deposit fee contract | design_question |
| WAL-013 | Funding instructions visual hierarchy and actions | confirmed_difference |
| WAL-014 | Funding progress/status meaning | design_question |
| WAL-015 | Withdrawal saved-account cards | visual_difference |
| WAL-016 | Bank-picker presentation | visual_difference |
| WAL-017 | Bank form layout and action position | visual_difference |
| WAL-018 | Bank-resolution error persistence | implementation_flow_gap |
| WAL-019 | Withdrawal review sheet | visual_difference |
| WAL-020 | Withdrawal biometric option | implementation_flow_gap |
| WAL-021 | Withdrawal processing presentation | confirmed_difference |
| WAL-022 | Withdrawal result sheet layout | visual_difference |
| WAL-023 | Withdrawal description is omitted from request command | implementation_flow_gap |
| WAL-024 | Repeated Continue while fee lookup is pending | implementation_flow_gap |
| WAL-025 | Wallet-specific receipt destination | design_question |
| WAL-026 | Budget hero amount hierarchy | confirmed_difference |
| WAL-027 | Budget reset banner and allocation cards | visual_difference |
| WAL-028 | Allocation spent/remaining arrangement | confirmed_difference |
| WAL-029 | Budget editing keyboard and field presentation | design_question |
| WAL-030 | Budget-updated sheet | visual_difference |
| WAL-031 | Analytics header, controls and chart typography | visual_difference |
| WAL-032 | Analytics comparison indicator colors | visual_difference |
| WAL-033 | Donut geometry and category palette | visual_difference |
| WAL-034 | Category management navigation and defaults | design_question |
| WAL-035 | Category chooser content, ordering and styling | visual_difference |
| WAL-036 | Reference labels and arithmetic inconsistencies | design_question |
| WAL-037 | Unspecified operational states | design_question |

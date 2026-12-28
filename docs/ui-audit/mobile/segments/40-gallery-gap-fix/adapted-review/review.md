# Fourteen adapted mobile UI groups — visual review

Reviewed 2026-12-27 on `feat/mobile-figma-ui-remediation`; implementation commit `7841f768`. Review-only: no app, native configuration, signing or deployment changes.

This is the last planned mobile UI review, including confirmation of the eight implemented fixes. All 14 groups remain unapproved until you confirm them. APP-014 still includes an open compact-density decision. Any corrections stay in this single checklist. Six native/provider acceptance groups and three release gates remain deferred.

[Open the screen review](index.html) · [Single live checklist](../../../remaining-mobile-checklist.md) · [Full comparison gallery](../review.html)

## Reference and coverage limits

Owning Figma browser screenshots retained from earlier scoped inspections. The live design was opened and Settings/reference styling inspected this turn; subsequent node navigation remained loading. This is not a claim of fourteen fresh live frame exports or an exhaustive search for all alternate frames.

All fourteen groups reviewed through representative current captures and their owning references. Full-resolution and action/lower captures are linked. Not a pixel certification of every gallery variant; current captures use synthetic fixtures, not live provider results.

## What still needs a decision

APP-001–013 need visual acceptance of their added/adapted states. APP-014 additionally retains an unresolved normal-text density exception and responsive interaction choices. Prior product decisions listed below remain settled. No user approval is inferred from passing tests.

## APP-001 — Biometrics

[Figma](https://www.figma.com/design/w7wZnCbK6WARyEf8tmW3mI/BONDE?node-id=356-10113) · [Screen review](index.html#APP-001)

**Still differs / added:** The owning Figma failure sheet says “Biometrics Failed”. The app says “Verification Not Completed” and adds device-authoritative guidance. Capability, cancellation and recovery states extend that sheet. At 200% text it becomes a scrollable sheet instead of a fixed-height composition.

**Your approval:** Accept the neutral result wording, unavailable/cancelled guidance, Retry/close hierarchy and large-text sheet.

**Recommendation:** Keep the factual device wording and existing success/failure icon treatment; confirm the sheet visually.

Screens: [face-failure-top-390x844](../sweep/after/07-biometrics-results/after/face-failure-top-390x844.png) · [face-failure-top-320x568-text200](../sweep/after/07-biometrics-results/after/face-failure-top-320x568-text200.png) · [face-failure-action-320x568-text200](../sweep/after/07-biometrics-results/after/face-failure-action-320x568-text200.png)

## APP-002 — Auth, passcode and security recovery

[Figma](https://www.figma.com/design/w7wZnCbK6WARyEf8tmW3mI/BONDE?node-id=1759-48629) · [Screen review](index.html#APP-002)

**Still differs / added:** The app adds inline “passcode is saved / could not continue setup” feedback and a Continue retry above the keypad. Figma’s normal passcode frame has no such handoff-error block. Error/lockout/OTP feedback and session states add content to the owning Auth patterns.

**Your approval:** Accept inline retry/error copy, its position above the keypad, and the scrolled action view.

**Recommendation:** Keep the normal Auth sizes. Confirm the extra feedback and action hierarchy; do not reopen email-only login or OTP contracts.

**Already settled:** Email-only login and website Terms/Privacy remain settled.

Screens: [handoff-retry-top-390x844](../sweep/after/13-passcode-success/after/handoff-retry-top-390x844.png) · [handoff-retry-action-390x844](../sweep/after/13-passcode-success/after/handoff-retry-action-390x844.png) · [success-top-390x844](../sweep/after/13-passcode-success/after/success-top-390x844.png)

## APP-003 — BVN/NIN and banking timeline

[Figma](https://www.figma.com/design/w7wZnCbK6WARyEf8tmW3mI/BONDE?node-id=787-8664) · [Screen review](index.html#APP-003)

**Still differs / added:** Figma presents BVN and NIN as two editable identifiers. The approved app journey uses active BVN and explanatory NIN, then required prefilled legal details and consent. The receipt adds a three-step banking/provider/setup timeline with consent and refresh controls; submitting details is not labelled completed verification.

**Your approval:** Confirm identifier card appearance, required-detail/consent presentation and the pending/recorded timeline with Continue consent, Refresh status and Back to home.

**Recommendation:** Keep the already-approved banking adaptation. Review its appearance and status wording only.

**Already settled:** Active BVN, explanatory NIN, required legal fields and consent were approved earlier.

Screens: [identifiers-top-390x844](../sweep/after/14-kyc-entry/after/identifiers-top-390x844.png) · [details-top-390x844](../sweep/after/14-kyc-entry/after/details-top-390x844.png) · [accepted-top-390x844](../sweep/after/15-kyc-submission/after/accepted-top-390x844.png)

## APP-004 — Home and Wallet operational states

[Figma](https://www.figma.com/design/w7wZnCbK6WARyEf8tmW3mI/BONDE?node-id=334-13949) · [Screen review](index.html#APP-004)

**Still differs / added:** Unavailable/stale/error panels and queued/failed/reversed operation states extend the populated Figma dashboard. The withdrawal receipt now shares the dark jagged paper and Bonde wordmark, but includes operation ID, processing status and refresh rather than implying settlement. Fixture currency/amounts and rows reflect source data.

**Your approval:** Accept the extra status panels, operation receipt information and dashboard recovery controls.

**Recommendation:** Keep the dark receipt treatment and clear “in progress / not proof of payment” wording.

Screens: [390x844-1.0-k0-dashboard](../sweep/after/25-wallet-complete/after/390x844-1.0-k0-dashboard.png) · [390x844-1.0-k0-operation-receipt](../sweep/after/25-wallet-complete/after/390x844-1.0-k0-operation-receipt.png) · [390x844-1.0-k0-wallet-error](../sweep/after/25-wallet-complete/after/390x844-1.0-k0-wallet-error.png)

## APP-005 — AI, service orders and subscription assistance

[Figma](https://www.figma.com/design/w7wZnCbK6WARyEf8tmW3mI/BONDE?node-id=1223-16500) · [Screen review](index.html#APP-005)

**Still differs / added:** Figma shows automatic retail purchase/account-linking scenarios. The supported app uses assisted service review, an external official-service handoff, activation-not-verified copy and renewal reminders. Service-order receipts and reminder confirmations are additional patterns, not exact copies of the AI welcome frame.

**Your approval:** Accept the assistance panel, official-service action, reminder controls and order status/receipt presentation.

**Recommendation:** Keep the already-approved supported assistance scope and Inter heading substitute. Confirm the added states visually.

**Already settled:** Assisted flow and Inter Medium heading substitute were already approved; automatic checkout/account linking remains outside this implementation.

Screens: [390-assistance-new-top](../sweep/after/33-service-orders-subscription-assistance/after/390-assistance-new-top.png) · [390-receipt-pending-top](../sweep/after/33-service-orders-subscription-assistance/after/390-receipt-pending-top.png) · [390-bill-reminder-confirmation](../sweep/after/33-service-orders-subscription-assistance/after/390-bill-reminder-confirmation.png)

## APP-006 — Cards, merchant setup and protected display

[Figma](https://www.figma.com/design/w7wZnCbK6WARyEf8tmW3mI/BONDE?node-id=631-51892) · [Screen review](index.html#APP-006)

**Still differs / added:** Figma’s list overlaps cards and displays sample PAN/CVV. The app separates cards by 12px, masks sensitive values and shows actual type/status labels. The two red cards in this fixture are both Standard; color is mapped by type, not randomized to reproduce Figma’s mixed-type sample. Merchant review and hidden/timeout provider screens add supported handoff states.

**Your approval:** Confirm separated masked cards, type/status badges, merchant confirmation and protected-display loading/hidden/error/return layouts.

**Recommendation:** Keep separated cards per your preference and masked sensitive data. Confirm the additional handoff surfaces.

**Already settled:** Card separation and protected/masked details are retained; this is not a request to expose PAN/CVV.

Screens: [390x844-1.0-k0-cards-list-filled](../sweep/after/22-agent-cards-complete/after/390x844-1.0-k0-cards-list-filled.png) · [390-review-top](../sweep/after/35-merchant-setup-confirmation/after/390-review-top.png) · [390-hidden-top](../sweep/after/36-secure-card-display-return/after/390-hidden-top.png)

## APP-007 — Approval Center

[Figma](https://www.figma.com/design/w7wZnCbK6WARyEf8tmW3mI/BONDE?node-id=334-13420) · [Screen review](index.html#APP-007)

**Still differs / added:** The Figma feed gives direct Approve/Decline controls. The supported flagged-request detail adds a security banner, request context, rule disclosure and passcode verification. Its copy explains that approval permits one matching retry, rather than completing a payment. Failure/pending/current-review states extend the feed.

**Your approval:** Accept the longer Security Review detail, disclosure panels, action placement and retry wording.

**Recommendation:** Keep review-before-authorization and truthful retry wording; visually confirm the denser detail.

Screens: [390x844-1.0-k0-approval-list-all](../sweep/after/23-approval-center-complete/after/390x844-1.0-k0-approval-list-all.png) · [390x844-1.0-k0-approval-actual-authorization-detail](../sweep/after/23-approval-center-complete/after/390x844-1.0-k0-approval-actual-authorization-detail.png) · [390x844-1.0-k0-approval-actual-authorization-actions](../sweep/after/23-approval-center-complete/after/390x844-1.0-k0-approval-actual-authorization-actions.png)

## APP-008 — Notifications

[Figma](https://www.figma.com/design/w7wZnCbK6WARyEf8tmW3mI/BONDE?node-id=405-17483) · [Screen review](index.html#APP-008)

**Still differs / added:** The app adds unavailable-count/retry feedback, read failures and an OS-permission explanation. At 200% text the All Notifications / Unread controls become stacked full-width choices, instead of Figma’s single horizontal strip. Some rows navigate to the current approval instead of acting on stale notification data.

**Your approval:** Accept unavailable-count feedback, permission/recovery panels, detail handoffs and vertically stacked large-text tabs.

**Recommendation:** Keep full labels and the distinction between app preference and OS permission/delivery.

Screens: [390x844-1.0-k0-count-unavailable](../sweep/after/24-notifications-complete/after/390x844-1.0-k0-count-unavailable.png) · [320x568-2.0-k0-count-unavailable](../sweep/after/24-notifications-complete/after/320x568-2.0-k0-count-unavailable.png) · [390x844-1.0-k0-permission](../sweep/after/24-notifications-complete/after/390x844-1.0-k0-permission.png)

## APP-009 — Transactions and receipts

[Figma](https://www.figma.com/design/w7wZnCbK6WARyEf8tmW3mI/BONDE?node-id=873-26999) · [Screen review](index.html#APP-009)

**Still differs / added:** The populated Figma list is extended with type-specific receipt fields, source currency/status/fees, pending/missing/error states and image/PDF/help actions. The receipt uses dark jagged paper and the exact Bonde wordmark. Very long scaled amounts scroll on screen; exports render the complete amount.

**Your approval:** Accept type-specific receipt rows, pending/failure labels, share/help actions and the large-amount presentation.

**Recommendation:** Keep source-accurate fields and status. Confirm the receipt variants rather than copying Figma’s sample values.

Screens: [390x844-1.0-k0-receipt-ai_credit_purchase](../sweep/after/26-transactions-receipts-complete/after/390x844-1.0-k0-receipt-ai_credit_purchase.png) · [390x844-1.0-k0-receipt-pending](../sweep/after/26-transactions-receipts-complete/after/390x844-1.0-k0-receipt-pending.png) · [390x844-1.0-k0-receipt-ai_credit_purchase-actions](../sweep/after/26-transactions-receipts-complete/after/390x844-1.0-k0-receipt-ai_credit_purchase-actions.png)

## APP-010 — Profile and Support

[Figma](https://www.figma.com/design/w7wZnCbK6WARyEf8tmW3mI/BONDE?node-id=1754-27760) · [Screen review](index.html#APP-010)

**Still differs / added:** Help/FAQ uses the owning Figma pattern; in-app ticket details add request metadata, conversation cards, reply controls and closed/error states. Settings/Security also contain supported identity, card-limit, saved-address and approval entries. A dedicated ticket conversation frame was not identified in the scoped Figma review.

**Your approval:** Accept the ticket conversation/reply design, metadata density, contact handoffs and additional Settings/Security entries.

**Recommendation:** Use the existing Profile groups and actions for these extensions; confirm that the ticket detail feels consistent.

Screens: [390-help-top](../sweep/after/34-support-ticket-contact-handoffs/after/390-help-top.png) · [390-ticket-open-top](../sweep/after/34-support-ticket-contact-handoffs/after/390-ticket-open-top.png) · [390-ticket-open-lower](../sweep/after/34-support-ticket-contact-handoffs/after/390-ticket-open-lower.png)

## APP-011 — Avatar and media

[Figma](https://www.figma.com/design/w7wZnCbK6WARyEf8tmW3mI/BONDE?node-id=1761-21684) · [Screen review](index.html#APP-011)

**Still differs / added:** Edit Profile provides the related entry pattern, but the app adds a dedicated square photo preview, Zoom/Horizontal/Vertical sliders, chooser action and explicit Save/Cancel with uncertain-upload recovery. This full crop/upload flow is an app extension.

**Your approval:** Accept the square crop UI, slider controls, action order and saved/uncertain/error feedback.

**Recommendation:** Keep explicit Save/Cancel and preview before upload. Confirm the slider-based crop interaction.

Screens: [390-preview](../sweep/after/37-profile-media-avatar/after/390-preview.png) · [390-controls](../sweep/after/37-profile-media-avatar/after/390-controls.png) · [390-uncertain](../sweep/after/37-profile-media-avatar/after/390-uncertain.png)

## APP-012 — Appearance and preferences

[Figma](https://www.figma.com/design/w7wZnCbK6WARyEf8tmW3mI/BONDE?node-id=1757-41415) · [Screen review](index.html#APP-012)

**Still differs / added:** Figma shows the dark Appearance selector with System/Light/Dark options. The app adds the complete light palette: pale background, peach-tinted grouped surfaces and dark text. Regional/English/fixed-NGN explanations, save-uncertain feedback and denied/unregistered push states extend the reference. The full light palette is still a design choice.

**Your approval:** Accept light-mode background/group/icon/selection colors, regional feedback and permission/save-status explanations.

**Recommendation:** Review the light palette explicitly; do not infer approval from the presence of a Light option in Figma.

Screens: [390-appearance](../sweep/after/38-profile-appearance-preferences/after/390-appearance.png) · [390-settings-light](../sweep/after/38-profile-appearance-preferences/after/390-settings-light.png) · [390-push-denied](../sweep/after/38-profile-appearance-preferences/after/390-push-denied.png)

## APP-013 — Billing, plan and credit variants

[Figma](https://www.figma.com/design/w7wZnCbK6WARyEf8tmW3mI/BONDE?node-id=1805-24204) · [Screen review](index.html#APP-013)

**Still differs / added:** The measured pack heading/action/radius/padding/selection color now follow Figma, including selected 127px versus unselected 147px minima. The app uses source prices and correct per-credit arithmetic, plus manual-renewal, order-history and hosted-checkout recovery states. Figma’s saved/new-card collection is unavailable in the supported flow.

**Your approval:** Accept actual entitlement/fee/payment-method presentation, manual-renewal/history/pending feedback and unsupported saved-card guidance.

**Recommendation:** Keep calibrated pack geometry and correct arithmetic. Confirm the additional purchase/recovery states.

Screens: [390-packs](../billing/after/390-packs.png) · [390-manual-renewal](../billing/after/390-manual-renewal.png) · [390-legacy-card](../billing/after/390-legacy-card.png)

## APP-014 — Density, responsive reflow and navigation

[Figma](https://www.figma.com/design/w7wZnCbK6WARyEf8tmW3mI/BONDE?node-id=259-5511) · [Screen review](index.html#APP-014)

**Still differs / added:** At large text the app uses horizontal amount scrolling, a scrollable bottom navigation with a visible scrollbar and automatic reveal of the selected destination, plus stacked actions/tabs and wider/taller content. These are responsive adaptations absent from the normal Figma frame. Separately, BondeMetrics.compactScale=0.9 still affects components outside calibrated Auth/Home/pack/Profile values; exact reference density across those components is not established or approved.

**Your approval:** Decide whether to retain the remaining compact density or restore component values to their owning Figma tokens. Separately confirm large-text amount/nav scrolling, reflow and the 600px wide-content cap.

**Recommendation:** Hold blanket density sign-off. Prefer owning Figma values at normal text wherever a measured difference remains; retain accessible growth/reflow. Any resulting corrections belong in this same checklist, not another reconciliation series.

Screens: [390x844-1.0-k0-home](../sweep/after/28-mobile-integration-signoff/after/390x844-1.0-k0-home.png) · [320x568-2.0-k0-home](../sweep/after/28-mobile-integration-signoff/after/320x568-2.0-k0-home.png) · [320x568-2.0-k0-transactions](../sweep/after/28-mobile-integration-signoff/after/320x568-2.0-k0-transactions.png) · [320x568-2.0-k0-wallet](../sweep/after/28-mobile-integration-signoff/after/320x568-2.0-k0-wallet.png)

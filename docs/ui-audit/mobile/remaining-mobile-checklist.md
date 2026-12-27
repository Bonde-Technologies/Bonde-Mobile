# One remaining mobile UI checklist

Updated 2026-12-27 on `feat/mobile-figma-ui-remediation`. [One consolidated segment: changes, checks and all before/after images](segments/40-gallery-gap-fix/README.md) · [Full comparison gallery](segments/40-gallery-gap-fix/review.html).

**Eight confirmed gaps are implemented. Fourteen adapted-state groups are ready for your visual confirmation.** [Focused 14-group screen review](segments/40-gallery-gap-fix/adapted-review/index.html) · [Differences and approval details](segments/40-gallery-gap-fix/adapted-review/review.md). These are one combined UI segment. Unchecked APP items below ask for visual acceptance of the linked screens; they do not mean fourteen new implementation segments are being proposed.

You requested UI confirmation and explicitly asked to skip live/provider acceptance because no sandbox account is available. The six VAL groups remain deferred by that instruction and do not block this UI review. Signing, public association publication, deployment and stores remain deferred.

The 499 historical audit findings remain unchanged. The [original dated gallery review](final-gallery-review/review.json) is preserved; the current checkbox list below is the single live checklist. Its pre-fix version is retained in this segment’s `before-source` folder.

## Confirmed fixes — implemented, pending your image review

- [x] **FGR-001 — Separate Agent Cards consistently and correct the earlier separation claim.** Removed the portrait Stack. Every Agent Card is fully visible with a 12px gap; each keeps its own navigation and masked details. [Before/after](segments/40-gallery-gap-fix/comparisons/cards-separated.png).

- [x] **FGR-002 — Calibrate typography against measured Figma tokens.** Restored pack headings to 28px/700 with a 1.0 line-height. Profile headers/rows now use their authored type without the extra compact factor. Auth 30/14px and Home 34px remain intact. [Before/after](segments/40-gallery-gap-fix/comparisons/credit-packs.png).

- [x] **FGR-003 — Match primary-action height, label size and shape.** Primary/outlined actions use a 56px baseline, 16px/600 Geist labels and 28px default corners. OS text scaling grows the controls; long labels wrap instead of shrinking. Text-only actions retain a 48px minimum tap target. [Before/after](segments/40-gallery-gap-fix/comparisons/credit-packs.png).

- [x] **FGR-004 — Correct compacted surface geometry and rhythm.** Pack padding/radius are 20px/16px at every phone height. Selected and unselected packs follow the measured 127px/147px minima and 6px/16px gaps; content can grow at large text. Profile groups, rows, headers, icons and spacing use their authored reference units. Page edges are 16px. [Before/after](segments/40-gallery-gap-fix/comparisons/credit-packs.png).

- [x] **FGR-005 — Use the correct selected-pack outline token.** Selected pack borders and pack labels use Brand.primary (#FF4B00). The approved splash gradient remains intact. [Before/after](segments/40-gallery-gap-fix/comparisons/credit-packs.png).

- [x] **FGR-006 — Repair unreadable checkout evidence and verify the actual return route.** The FilledButton theme now declares Geist/Inter and 16px/600 text, and checkout recovery uses BondeButton. New captures open the real PurchaseScreen, submit a synthetic passcode/confirmation, push checkout, then return and reconcile the same order without reporting success. [Before/after](segments/40-gallery-gap-fix/comparisons/checkout-return.png).

- [x] **FGR-007 — Remove isolated-letter breaks in compact large-text layouts.** Phone heading base sizes adapt at narrow widths while keeping the OS TextScaler. Biometric words stay whole at 320px/200%; transaction empty states get more content width, notification tabs stack, Wallet actions reflow by available word width, and Profile toggle rows move controls below labels at large text. [Before/after](segments/40-gallery-gap-fix/comparisons/biometrics-compact.png).

- [x] **FGR-008 — Keep monetary values readable at large text.** Home, Wallet, transaction details and receipt amounts stay on one line with unchanged precision and OS font scaling. Oversized values have a visible horizontal scrollbar and the entire amount in semantics. Receipt exports render the complete amount independently of UI scroll position. [Before/after](segments/40-gallery-gap-fix/comparisons/home-amount.png).

## Measured density at 390px / 100% text

| Component | Figma | Before | After |
| --- | --- | --- | --- |
| Signup heading / copy | 30px / 14px | 30px / 14px | 30px / 14px |
| Signup action | 56px | 56px | 56px |
| Home balance / active card | 34px / 144px | 34px / 144px | 34px / 144px |
| Pack heading | 28px / 700 | 21.6px / 700 | 28px / 700 |
| Pack primary label / height | 16px / 56px | 14.4px / 48px | 16px / 56px |
| Pack radius / padding | 16px / 20px | 14.4px / 18px | 16px / 20px |
| Selected pack border | #FF4B00 | #FF5722 | #FF4B00 |

At 320px / 200% text, the pack primary action grows to 72px and surface radius/padding stay 16px/20px. The OS text scale is preserved. Large monetary values scroll horizontally rather than split inside number groups. The shared compact helpers remain for components outside these reference-calibrated widgets; this is not a claim that every app-only variant has an exact Figma frame.

## Adapted states — your visual confirmation

Each group follows its owning Figma component patterns while keeping the supported API/product behavior. Related Figma references and all state variants remain in the [dated review](final-gallery-review/review.json) and [new full gallery](segments/40-gallery-gap-fix/review.html). User approval is not inferred from completing implementation or passing tests.

- [ ] **APP-001 — Biometric setup, capability and result states.** Kept the established setup/result surface and native-authoritative copy; corrected compact headings and inherited action typography. [Updated screen](segments/40-gallery-gap-fix/sweep/after/07-biometrics-results/after/face-failure-top-320x568-text200.png).

- [ ] **APP-002 — Authentication, passcode and security recovery.** Retained matching Auth geometry, email-only login, supported OTP contracts and passcode/security copy. Shared recovery actions now wrap at full OS scale. [Updated screen](segments/40-gallery-gap-fix/sweep/after/13-passcode-success/after/handoff-retry-top-390x844.png).

- [ ] **APP-003 — BVN/NIN banking adaptation and timeline.** Retained the approved active-BVN/explanatory-NIN banking journey, required prefilled legal fields and consent. Used the common reference-sized actions and panel treatment across receipt/timeline/recovery states. [Updated screen](segments/40-gallery-gap-fix/sweep/after/15-kyc-submission/after/accepted-top-390x844.png).

- [ ] **APP-004 — Home and Wallet operational states.** Kept accurate unavailable/stale/operational states; corrected balance display and large-text quick-action wrapping, and replaced the operation receipt’s white card/typed logo with dark receipt paper and the exported Bonde wordmark. It remains an operation record, not invented settlement proof. [Updated screen](segments/40-gallery-gap-fix/sweep/after/25-wallet-complete/after/390x844-1.0-k0-operation-receipt.png).

- [ ] **APP-005 — AI, service orders and subscription assistance.** Kept the approved assisted AI journey and Inter heading substitute; applied shared action geometry and readable labels to service/subscription/reminder recovery. No unsupported integration is represented as available. [Updated screen](segments/40-gallery-gap-fix/sweep/after/33-service-orders-subscription-assistance/after/390-assistance-new-top.png).

- [ ] **APP-006 — Card availability, merchant setup and protected display.** Separated Agent Cards consistently. Retained capacity, merchant confirmation and secure display concealment/ownership states; shared recovery actions use the same readable button contract. [Updated screen](segments/40-gallery-gap-fix/sweep/after/22-agent-cards-complete/after/390x844-1.0-k0-cards-list-filled.png).

- [ ] **APP-007 — Approval Center decision and retry states.** Retained current-review, context/rule disclosure and passcode retry semantics. Pending/approved/declined/error action layouts inherit the consistent action sizing and font fallback. [Updated screen](segments/40-gallery-gap-fix/sweep/after/23-approval-center-complete/after/390x844-1.0-k0-approval-actual-authorization-detail.png).

- [ ] **APP-008 — Notification permission, counts and recovery.** Reflowed large-text tabs into full-width choices; retained honest unavailable counts, read failures and permission status. Shared filled actions now have bundled fonts. [Updated screen](segments/40-gallery-gap-fix/sweep/after/24-notifications-complete/after/320x568-2.0-k0-count-unavailable.png).

- [ ] **APP-009 — Transactions, receipt variants and share/help flows.** Kept the dark transaction receipt and exact wordmark. Made detail/receipt amounts unbroken on screen and complete in exports; retained source status, fees, IDs and help/share ownership. [Updated screen](segments/40-gallery-gap-fix/sweep/after/26-transactions-receipts-complete/after/390x844-1.0-k0-receipt-ai_credit_purchase.png).

- [ ] **APP-010 — Profile additions and Support.** Restored Profile/Support group, row, icon, title and spacing tokens. Long actions wrap and large-text trailing controls move below labels; ticket states retain their real status and reply/contact behavior. [Updated screen](segments/40-gallery-gap-fix/sweep/after/34-support-ticket-contact-handoffs/after/390-ticket-open-top.png).

- [ ] **APP-011 — Avatar selection and upload recovery.** Kept the existing preview/crop/Save/Cancel and uncertain-upload hierarchy. Applied shared action sizing and Profile geometry without adding a new picker design or auto-saving media. [Updated screen](segments/40-gallery-gap-fix/sweep/after/37-profile-media-avatar/after/390-preview.png).

- [ ] **APP-012 — Light/System appearance and preference feedback.** Used the same component geometry for dark/light/System settings and regional/preference feedback; reflowed large-text toggle rows. Kept denied/unregistered push and uncertain-save explanations truthful. [Updated screen](segments/40-gallery-gap-fix/sweep/after/38-profile-appearance-preferences/after/390-settings-light.png).

- [ ] **APP-013 — Billing, plan and credit variants.** Matched measured pack tokens, selected/unselected minima and spacing; preserved actual entitlement/fee data and per-credit arithmetic. Pending/history/manual-renewal/unsupported-card states retain the established billing feedback pattern. [Updated screen](segments/40-gallery-gap-fix/billing/after/390-packs.png).

- [ ] **APP-014 — Large-text navigation, reflow and final family sign-off.** Added visible navigation scrollbars at large text and automatically reveals the selected destination on open/change. Kept complete labels, actual OS scaling and normal Figma navigation at standard text; rechecked short, notched, keyboard and wide layouts. [Updated screen](segments/40-gallery-gap-fix/sweep/after/28-mobile-integration-signoff/after/320x568-2.0-k0-home.png).

## Final adapted-state review — 2026-12-27

This is the last planned UI review, together with confirmation of the eight implemented FGR fixes. No additional reconciliation segments are proposed. Review corrections remain in this checklist. The six VAL and three DEF groups remain deferred; UI approval will not close them.

The focused review contains **43 current full-screen views and 14 owning Figma references**. The reference images come from the earlier scoped Figma inspections; current node navigation remained loading after the live Settings inspection. No user approval is recorded. A family reference does not establish an exact frame for every added state.

**APP-014 remains an explicit open design decision:** `BondeMetrics.compactScale=0.9` still affects components outside the calibrated Auth/Home/pack/Profile values. A blanket exact-density claim is not justified. Recommend owning Figma values at normal text wherever a measured difference remains, while retaining accessible reflow. Review this separately from the horizontal large-text amount/navigation interactions.

| Group | Still needs visual acceptance |
| --- | --- |
| [APP-001 — Biometrics](segments/40-gallery-gap-fix/adapted-review/index.html#APP-001) | Accept the neutral result wording, unavailable/cancelled guidance, Retry/close hierarchy and large-text sheet. |
| [APP-002 — Auth, passcode and security recovery](segments/40-gallery-gap-fix/adapted-review/index.html#APP-002) | Accept inline retry/error copy, its position above the keypad, and the scrolled action view. |
| [APP-003 — BVN/NIN and banking timeline](segments/40-gallery-gap-fix/adapted-review/index.html#APP-003) | Confirm identifier card appearance, required-detail/consent presentation and the pending/recorded timeline with Continue consent, Refresh status and Back to home. |
| [APP-004 — Home and Wallet operational states](segments/40-gallery-gap-fix/adapted-review/index.html#APP-004) | Accept the extra status panels, operation receipt information and dashboard recovery controls. |
| [APP-005 — AI, service orders and subscription assistance](segments/40-gallery-gap-fix/adapted-review/index.html#APP-005) | Accept the assistance panel, official-service action, reminder controls and order status/receipt presentation. |
| [APP-006 — Cards, merchant setup and protected display](segments/40-gallery-gap-fix/adapted-review/index.html#APP-006) | Confirm separated masked cards, type/status badges, merchant confirmation and protected-display loading/hidden/error/return layouts. |
| [APP-007 — Approval Center](segments/40-gallery-gap-fix/adapted-review/index.html#APP-007) | Accept the longer Security Review detail, disclosure panels, action placement and retry wording. |
| [APP-008 — Notifications](segments/40-gallery-gap-fix/adapted-review/index.html#APP-008) | Accept unavailable-count feedback, permission/recovery panels, detail handoffs and vertically stacked large-text tabs. |
| [APP-009 — Transactions and receipts](segments/40-gallery-gap-fix/adapted-review/index.html#APP-009) | Accept type-specific receipt rows, pending/failure labels, share/help actions and the large-amount presentation. |
| [APP-010 — Profile and Support](segments/40-gallery-gap-fix/adapted-review/index.html#APP-010) | Accept the ticket conversation/reply design, metadata density, contact handoffs and additional Settings/Security entries. |
| [APP-011 — Avatar and media](segments/40-gallery-gap-fix/adapted-review/index.html#APP-011) | Accept the square crop UI, slider controls, action order and saved/uncertain/error feedback. |
| [APP-012 — Appearance and preferences](segments/40-gallery-gap-fix/adapted-review/index.html#APP-012) | Accept light-mode background/group/icon/selection colors, regional feedback and permission/save-status explanations. |
| [APP-013 — Billing, plan and credit variants](segments/40-gallery-gap-fix/adapted-review/index.html#APP-013) | Accept actual entitlement/fee/payment-method presentation, manual-renewal/history/pending feedback and unsupported saved-card guidance. |
| [APP-014 — Density, responsive reflow and navigation](segments/40-gallery-gap-fix/adapted-review/index.html#APP-014) | Decide whether to retain the remaining compact density or restore component values to their owning Figma tokens. Separately confirm large-text amount/nav scrolling, reflow and the 600px wide-content cap. |

## Native/provider checks — deferred by your UI-only instruction

These are not outstanding UI implementation tasks and will not be silently marked as passed. Local regression fixtures verify flow behavior without proving live delivery or real provider outcomes.

- [ ] **VAL-001 — Deferred: Native visual and accessibility acceptance.** Physical Android and iOS: actual safe areas, keyboards, font/glyph fallback, text scaling, TalkBack/VoiceOver order and labels, contrast/focus/tap targets, photo/microphone/notification/biometric prompts and share destinations. Widget fixtures cannot close this gate. No live/provider acceptance is being requested for this UI review.

- [ ] **VAL-002 — Deferred: Native navigation and session recovery.** Verify forward/back/cancel, tab restoration, lock/unlock, background/cover/return, app kill/relaunch, account replacement and read-only destination recovery with actual device persistence. Keep mutation replay blocked. Signed public OS-link delivery remains deferred under DEF-003. No live/provider acceptance is being requested for this UI review.

- [ ] **VAL-003 — Deferred: Identity and security provider acceptance.** Using authorized test accounts, confirm real OTP delivery/expiry/resend, phone/email change handling, native enrollment consistency and server persistence. Do not grant permissions, enroll a physical biometric or mutate a real account as part of this review. No live/provider acceptance is being requested for this UI review.

- [ ] **VAL-004 — Deferred: KYC, banking, cards and protected provider surfaces.** Verify the approved consent/banking/card setup, observed merchant identity and binding evidence, provider display readiness/concealment/timeout and correct return with authorized sandbox fixtures/accounts. Current screenshots do not establish real provider success or chosen-candidate identity metadata. No live/provider acceptance is being requested for this UI review.

- [ ] **VAL-005 — Deferred: Authoritative billing and money outcomes.** With explicit authorization and suitable sandbox accounts, validate catalogue entitlements, disabled methods, fees/accepted amount, idempotent retry, pending/unknown/status/cancel races, paid-through/cancelled renewal, refund/reversal and exact receipt ownership. No real or consequential financial transaction is authorized by this checklist. No live/provider acceptance is being requested for this UI review.

- [ ] **VAL-006 — Deferred: Persistence, push delivery, media and Support acceptance.** Verify saved preferences and disk/network failures across account changes, actual push registration/removal/delivery, avatar upload/link/cache recovery, service/reminder scheduling and Support create/reply/status persistence. Simulated acknowledgments and local toggle values are not delivery/persistence proof. No live/provider acceptance is being requested for this UI review.

## Signing and deployment — deferred

- [ ] **DEF-001 — Release signing identities and verification.** Android release signing fingerprint and Apple team/app prefix/provisioning identity remain deferred. Do not create, inspect or publish release identities in this review.

- [ ] **DEF-002 — Association hosting and deployment.** Publication of assetlinks/AASA and website/app changes or deployment remain deferred. Retain the prepared www.usebonde.com read-only routes and website fallback.

- [ ] **DEF-003 — Signed OS links, stores and release.** Signed-device app-link acceptance, store setup/publication and production rollout remain deferred, dependent on DEF-001/002 and explicit future instruction. A dev/debug build is not release sign-off.

## Settled constraints

Orange splash, email-only login, website Terms/Privacy, the approved BVN/NIN banking adaptation, assisted AI scope, the Inter heading substitute, masked card details, accurate money/fees/status and supported payment methods remain intact. Card separation now matches the recorded preference. No website, release signing or deployment change is included.

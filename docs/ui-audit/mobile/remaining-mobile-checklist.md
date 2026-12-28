# Mobile integration — local checks and staging/main promotion

Updated **28 December 2026** on `feat/mobile-figma-ui-remediation`, application baseline `573d9a63`. The user explicitly authorizes mobile branch integration through staging into main using local checks while GitHub Actions is suspended. **Signing and deployment stay deferred.**

[Current local checks and integration scope](integration/2026-12-28/local-checks.json) · [Integration evidence and verification](integration/2026-12-28/README.md) · [Preserved density before/after gallery](segments/40-gallery-gap-fix/density/index.html).

- [x] **Local quality checks:** Flutter 3.44.1 / Dart 3.12.1, cached dependencies, code generation with identical tracked outputs, clean static analysis (exit 0), **2153 Flutter tests passed / 2 conditional skips**, **3 focused session-override/passcode tests passed**, **26 environment/build-command tests passed**, and an unsigned debug Flutter bundle compiled. Every acceptance command has a completed result; no GitHub CI success is claimed.
- [x] **Source/evidence preservation:** no application, assets, Android/iOS, signing, provider or release changes. Quality-only changes sort imports in a test helper and align the existing CI passcode selector with its renamed test. Workflow triggers, gates and native build steps are unchanged. The 499 canonical findings remain unchanged; all 13,232 frozen density/gallery hashes passed before audit metadata updates. The integration verifier preserves that evidence and its baseline checklist.
- [x] **Actions exception:** owner explicitly requested local checks instead of suspended Actions. Workflow triggers/gates and branch protections are preserved; no status spoofing or release authorization is implied.
- **Integration:** mobile feature → staging → main via pull requests. GitHub merge events/checks are the authoritative outcome; the linked local record preserves source/check scope and the staging PR when available.
- **Still deferred:** all six VAL groups and three DEF gates below. No native packages, signing identities, installation, store upload, deployment or new live-provider acceptance. Original environment files were never overwritten; tests/bundle used a disposable source copy with placeholder endpoints.

**Integration review:** [Staging pull request #20](https://github.com/pappycoder/Bonde-Mobile/pull/20). Subsequent main promotion is recorded by GitHub merge events; no release is implied.

## Historical UI checklist and approvals

The density correction, eight prior fixes, fourteen adapted-state approvals and six/three deferred group statuses below are retained. This integration adds verification evidence, not a new UI reconciliation segment.

<details>
<summary>Show the preserved mobile UI checklist</summary>

# Mobile UI final checklist

Updated 2026-12-27 on `feat/mobile-figma-ui-remediation`.

**The eight prior fixes and fourteen adapted UI groups are approved.** Your remaining request is to remove the global compact-density reduction while keeping responsive reflow. [Current density before/after gallery](segments/40-gallery-gap-fix/density/index.html) · [Changes and verification](segments/40-gallery-gap-fix/density/README.md) · [Approval record](segments/40-gallery-gap-fix/density/approval.json).

This remains one consolidated mobile UI segment. There are no additional planned reconciliation segments. The density correction is implemented and verified; its new before/after images are supplied separately from the approval already given to the previous review. Only the six VAL and three DEF groups below remain deferred.

The six native/provider acceptance groups and three release gates remain deferred. Signing and deployment are not authorized by visual approval. All 499 historical audit findings remain unchanged; they are historical observations, not a new unfixed-defect count. This file is the single current checklist.

## Final density correction — implemented and verified

- [x] **DENS-001 — Restore authored Figma density at 390×844.** Removed the global 0.9 layout/font reduction and the theme text multiplier. Dimensions, radii and typography now use their authored values at the reference viewport. Standard page titles explicitly use the live Figma Top Section value, Geist 16px/500 with 100% line height, rather than inherited Material titleLarge sizing. Preserve narrow-screen scaling, OS TextScaler, scrolling, large-text reflow, tap targets, selected-tab reveal and the 600px content cap. The already calibrated Auth 30/14px, Home 34px balance / 144px card and credit-pack 28px / 56px action / 16px radius / 20px padding remain unchanged. [Before/after gallery](segments/40-gallery-gap-fix/density/index.html).

| Shared reference token at 390×844 | Before | After |
| --- | --- | --- |
| Horizontal/vertical 16px spacing | 14.4px | 16px |
| 16px radius | 14.4px | 16px |
| 24px authored type | 21.6px | 24px |
| Theme body-large type | 14.4px | 16px |
| Standard page title (Figma: 16px / 500) | 19.8px inherited | 16px / 500 explicit |

## Confirmed fixes — implemented and approved

- [x] **FGR-001 — Separate Agent Cards consistently and correct the earlier separation claim.** Removed the portrait Stack. Every Agent Card is fully visible with a 12px gap; each keeps its own navigation and masked details. [Before/after](segments/40-gallery-gap-fix/comparisons/cards-separated.png).

- [x] **FGR-002 — Calibrate typography against measured Figma tokens.** Restored pack headings to 28px/700 with a 1.0 line-height. Profile headers/rows now use their authored type without the extra compact factor. Auth 30/14px and Home 34px remain intact. [Before/after](segments/40-gallery-gap-fix/comparisons/credit-packs.png).

- [x] **FGR-003 — Match primary-action height, label size and shape.** Primary/outlined actions use a 56px baseline, 16px/600 Geist labels and 28px default corners. OS text scaling grows the controls; long labels wrap instead of shrinking. Text-only actions retain a 48px minimum tap target. [Before/after](segments/40-gallery-gap-fix/comparisons/credit-packs.png).

- [x] **FGR-004 — Correct compacted surface geometry and rhythm.** Pack padding/radius are 20px/16px at every phone height. Selected and unselected packs follow the measured 127px/147px minima and 6px/16px gaps; content can grow at large text. Profile groups, rows, headers, icons and spacing use their authored reference units. Page edges are 16px. [Before/after](segments/40-gallery-gap-fix/comparisons/credit-packs.png).

- [x] **FGR-005 — Use the correct selected-pack outline token.** Selected pack borders and pack labels use Brand.primary (#FF4B00). The approved splash gradient remains intact. [Before/after](segments/40-gallery-gap-fix/comparisons/credit-packs.png).

- [x] **FGR-006 — Repair unreadable checkout evidence and verify the actual return route.** The FilledButton theme now declares Geist/Inter and 16px/600 text, and checkout recovery uses BondeButton. New captures open the real PurchaseScreen, submit a synthetic passcode/confirmation, push checkout, then return and reconcile the same order without reporting success. [Before/after](segments/40-gallery-gap-fix/comparisons/checkout-return.png).

- [x] **FGR-007 — Remove isolated-letter breaks in compact large-text layouts.** Phone heading base sizes adapt at narrow widths while keeping the OS TextScaler. Biometric words stay whole at 320px/200%; transaction empty states get more content width, notification tabs stack, Wallet actions reflow by available word width, and Profile toggle rows move controls below labels at large text. [Before/after](segments/40-gallery-gap-fix/comparisons/biometrics-compact.png).

- [x] **FGR-008 — Keep monetary values readable at large text.** Home, Wallet, transaction details and receipt amounts stay on one line with unchanged precision and OS font scaling. Oversized values have a visible horizontal scrollbar and the entire amount in semantics. Receipt exports render the complete amount independently of UI scroll position. [Before/after](segments/40-gallery-gap-fix/comparisons/home-amount.png).

## Earlier eight-fix measurements — retained record

| Component | Figma | Before | After |
| --- | --- | --- | --- |
| Signup heading / copy | 30px / 14px | 30px / 14px | 30px / 14px |
| Signup action | 56px | 56px | 56px |
| Home balance / active card | 34px / 144px | 34px / 144px | 34px / 144px |
| Pack heading | 28px / 700 | 21.6px / 700 | 28px / 700 |
| Pack primary label / height | 16px / 56px | 14.4px / 48px | 16px / 56px |
| Pack radius / padding | 16px / 20px | 14.4px / 18px | 16px / 20px |
| Selected pack border | #FF4B00 | #FF5722 | #FF4B00 |

At 320px / 200% text, the pack primary action grows to 72px and surface radius/padding stay 16px/20px. The OS text scale is preserved. Large monetary values scroll horizontally rather than split inside number groups. The global compact reduction has now been removed. This does not turn app-only states into exact dedicated Figma frames; those adapted treatments were approved in the review.

## Adapted states — approved

Your message “I approve all that needs approval” accepts the reviewed adapted UI states and the prior eight implemented fixes. The [approval record](segments/40-gallery-gap-fix/density/approval.json) preserves that scope. The [earlier review](segments/40-gallery-gap-fix/adapted-review/index.html) is a dated snapshot; its unapproved labels are historical and are superseded here. Your request replaces the remaining compact-density exception with the correction below.

- [x] **APP-001 — Biometric setup, capability and result states.** Kept the established setup/result surface and native-authoritative copy; corrected compact headings and inherited action typography. [Updated screen](segments/40-gallery-gap-fix/density/sweep/after/07-biometrics-results/after/face-failure-top-320x568-text200.png).

- [x] **APP-002 — Authentication, passcode and security recovery.** Retained matching Auth geometry, email-only login, supported OTP contracts and passcode/security copy. Shared recovery actions now wrap at full OS scale. [Updated screen](segments/40-gallery-gap-fix/density/sweep/after/13-passcode-success/after/handoff-retry-top-390x844.png).

- [x] **APP-003 — BVN/NIN banking adaptation and timeline.** Retained the approved active-BVN/explanatory-NIN banking journey, required prefilled legal fields and consent. Used the common reference-sized actions and panel treatment across receipt/timeline/recovery states. [Updated screen](segments/40-gallery-gap-fix/density/sweep/after/15-kyc-submission/after/accepted-top-390x844.png).

- [x] **APP-004 — Home and Wallet operational states.** Kept accurate unavailable/stale/operational states; corrected balance display and large-text quick-action wrapping, and replaced the operation receipt’s white card/typed logo with dark receipt paper and the exported Bonde wordmark. It remains an operation record, not invented settlement proof. [Updated screen](segments/40-gallery-gap-fix/density/sweep/after/25-wallet-complete/after/390x844-1.0-k0-operation-receipt.png).

- [x] **APP-005 — AI, service orders and subscription assistance.** Kept the approved assisted AI journey and Inter heading substitute; applied shared action geometry and readable labels to service/subscription/reminder recovery. No unsupported integration is represented as available. [Updated screen](segments/40-gallery-gap-fix/density/sweep/after/33-service-orders-subscription-assistance/after/390-assistance-new-top.png).

- [x] **APP-006 — Card availability, merchant setup and protected display.** Separated Agent Cards consistently. Retained capacity, merchant confirmation and secure display concealment/ownership states; shared recovery actions use the same readable button contract. [Updated screen](segments/40-gallery-gap-fix/density/sweep/after/22-agent-cards-complete/after/390x844-1.0-k0-cards-list-filled.png).

- [x] **APP-007 — Approval Center decision and retry states.** Retained current-review, context/rule disclosure and passcode retry semantics. Pending/approved/declined/error action layouts inherit the consistent action sizing and font fallback. [Updated screen](segments/40-gallery-gap-fix/density/sweep/after/23-approval-center-complete/after/390x844-1.0-k0-approval-actual-authorization-detail.png).

- [x] **APP-008 — Notification permission, counts and recovery.** Reflowed large-text tabs into full-width choices; retained honest unavailable counts, read failures and permission status. Shared filled actions now have bundled fonts. [Updated screen](segments/40-gallery-gap-fix/density/sweep/after/24-notifications-complete/after/320x568-2.0-k0-count-unavailable.png).

- [x] **APP-009 — Transactions, receipt variants and share/help flows.** Kept the dark transaction receipt and exact wordmark. Made detail/receipt amounts unbroken on screen and complete in exports; retained source status, fees, IDs and help/share ownership. [Updated screen](segments/40-gallery-gap-fix/density/sweep/after/26-transactions-receipts-complete/after/390x844-1.0-k0-receipt-ai_credit_purchase.png).

- [x] **APP-010 — Profile additions and Support.** Restored Profile/Support group, row, icon, title and spacing tokens. Long actions wrap and large-text trailing controls move below labels; ticket states retain their real status and reply/contact behavior. [Updated screen](segments/40-gallery-gap-fix/density/sweep/after/34-support-ticket-contact-handoffs/after/390-ticket-open-top.png).

- [x] **APP-011 — Avatar selection and upload recovery.** Kept the existing preview/crop/Save/Cancel and uncertain-upload hierarchy. Applied shared action sizing and Profile geometry without adding a new picker design or auto-saving media. [Updated screen](segments/40-gallery-gap-fix/density/sweep/after/37-profile-media-avatar/after/390-preview.png).

- [x] **APP-012 — Light/System appearance and preference feedback.** Used the same component geometry for dark/light/System settings and regional/preference feedback; reflowed large-text toggle rows. Kept denied/unregistered push and uncertain-save explanations truthful. [Updated screen](segments/40-gallery-gap-fix/density/sweep/after/38-profile-appearance-preferences/after/390-settings-light.png).

- [x] **APP-013 — Billing, plan and credit variants.** Matched measured pack tokens, selected/unselected minima and spacing; preserved actual entitlement/fee data and per-credit arithmetic. Pending/history/manual-renewal/unsupported-card states retain the established billing feedback pattern. [Updated screen](segments/40-gallery-gap-fix/density/billing/after/390-packs.png).

- [x] **APP-014 — Approved responsive adaptation; density correction.** Added visible navigation scrollbars at large text and automatically reveals the selected destination on open/change. Kept complete labels, actual OS scaling and normal Figma navigation at standard text; rechecked short, notched, keyboard and wide layouts. [Updated screen](segments/40-gallery-gap-fix/density/sweep/after/28-mobile-integration-signoff/after/320x568-2.0-k0-home.png).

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

</details>

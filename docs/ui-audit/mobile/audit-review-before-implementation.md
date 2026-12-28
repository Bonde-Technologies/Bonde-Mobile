# Mobile audit review and fix groups

Reviewed 26 December 2026 (Africa/Lagos). Planning only; no app changes.

All16 planned main mobile segments have a recorded first-pass audit. Full mobile sign-off is pending standalone-frame reconciliation, app-only surfaces, exact/native/full-shell and live-provider verification. Marketing Landing page(Mobile), Website(Desktop) and email templates are outside the mobile app audit.

## Coverage by segment

| Segment | Open records | First-pass status |
|---|---:|---|
| Splash | 7 | Recorded; limitations retained |
| Onboarding | 11 | Recorded; limitations retained |
| Login & Signup | 14 | Recorded; limitations retained |
| Forgot Password | 15 | Recorded; limitations retained |
| Email/Phone Verification | 17 | Recorded; limitations retained |
| Biometrics | 26 | Recorded; limitations retained |
| Passcode | 23 | Recorded; limitations retained |
| KYC | 17 | Recorded; limitations retained |
| Home | 26 | Recorded; limitations retained |
| AI | 35 | Recorded; limitations retained |
| Agent Cards | 37 | Recorded; limitations retained |
| Approval Center | 31 | Recorded; limitations retained |
| Notifications | 23 | Recorded; limitations retained |
| Wallet | 37 | Recorded; limitations retained |
| Transactions and Receipts | 29 | Recorded; limitations retained |
| Profile and Settings | 39 | Recorded; limitations retained |

Total: **387 open records**. Counts include related observations and decision/verification items; they do not mean387 independent defects.

## Evidence and certainty

| Category | Records |
|---|---:|
| Observed UI/content/feature differences | 231 |
| Implementation flow gaps | 33 |
| Design/product/reference questions | 104 |
| Visual estimates needing measurement | 11 |
| Native/device verification | 7 |
| Observation; no fix presumed | 1 |

Confirmed differences can still require a product decision: for example the app may follow the supported provider contract while Figma proposes a different feature. Visual estimates are not measured defects.

## Remaining coverage checks

### C01 — Standalone Figma frame reconciliation

Status: `pending`. Top-level layers include Transaction detail · In progress, Home(Filled open), Streaming purchase and AI multi option scenerio. Some names also occur in audited inventories, but identity/canonical status must be reconciled by node ID; do not assume every standalone frame was covered. The in-progress standalone transaction frame is absent from the recorded20-frame inventory.

### C02 — App-only and provider surfaces

Status: `partial_source_review`. Dedicated service-order route /app/services/:orderId, subscription-assistance/media states, merchant setup, secure card display, support ticket details and added settings do not all have dedicated Figma comparisons. Several are already logged as extra/unspecified states. Decide whether to design and audit each as a separate extension.

### C03 — Native mobile and full-shell end-to-end pass

Status: `pending`. Device keyboards/safe areas/font fallback, biometric and notification prompts, gallery/microphone, push deep links across app states, real navigation/session resume and native share sheets remain unverified.

### C04 — Live backend/provider validation

Status: `pending`. Real OTP delivery/expiry, hosted KYC, banking/card lifecycle, entitlements, money movement/payment reconciliation and support/account mutations were not executed. Mocked checks do not establish these live outcomes.

### C05 — Missing designs and exact measurements

Status: `partial`. 104 design questions remain open. Some frames were inspected at overview scale, several reference samples are internally inconsistent, and loading/empty/error/light-mode/pending/permission variants are incomplete.

## Proposed sequence

1. Resolve the blocking product/reference choices alongside planning; no feature expansion is assumed.
2. Take small functional batches F01, F02 and F03 first, split into their listed IDs; continue F04–F06 once their intended behavior is agreed.
3. Treat F08 as conditional robustness work, and hold F07 for explicit scope decisions.
4. Align shared components U01–U03, each in a separate batch with affected-consumer checks.
5. Work through local segment batches in the original journey order, from Splash/Onboarding through Profile/Settings.
6. Complete V01 and C01–C05, then perform a full journey regression before sign-off.

Suggested first tiny batch: **PRF-005 + VFY-015**, covering replacement-phone verification and the email-verification dead end. This is a recommendation only.

## Product decisions and dependencies

### Identity/identifier scope

Email versus phone login/recovery, OTP lengths/format and provider-backed BVN/NIN scope.

Related IDs: AUTH-012, FGP-001, VFY-006, VFY-009, KYC-003, KYC-009, KYC-013.

### Authentication policy

Supported OS modalities, optional biometric entry, passcode fallback and authorization policy per action.

Related IDs: BIO-020, BIO-024, PSC-023, APR-016, APR-017, WAL-020, PRF-010.

### Provider and financial semantics

Currency/networks/fees, actual funds versus spending caps, approval versus execution, retained history and receipt policy.

Related IDs: HOM-010, WAL-004, WAL-010, WAL-012, WAL-014, WAL-025, CARD-018, CARD-024, CARD-031, CARD-032, APR-018, APR-026.

### AI execution scope

Assisted versus automatic purchase, merchant consent and persisted order results/usage UI; keep service purchases distinct from generic retail checkout.

Related IDs: AI-004, AI-019, AI-024, AI-025, AI-026, AI-027, AI-029, AI-031, AI-033.

### Subscription catalogue/payment scope

Welcome/Premium credit values, deposit disclosure, wallet renewal/bank-transfer periods and availability of new/saved-card payments; correct reference arithmetic/sample totals.

Related IDs: PRF-021, PRF-022, PRF-023, PRF-025, PRF-027, PRF-028, PRF-032.

## Batch overview

Every original finding has exactly one primary batch. Secondary product dependencies may refer to a finding in another batch.

| Batch | Scope | Records |
|---|---|---:|
| F01 | Account and verification feedback | 5 |
| F02 | Approval and notification state consistency | 5 |
| F03 | Wallet commands and transaction navigation | 7 |
| F04 | Card reveal and copy entry | 2 |
| F05 | Notification permission timing | 1 |
| F06 | Home assistant entry | 1 |
| F07 | Missing designed capabilities requiring scope decisions | 10 |
| F08 | Conditional catalogue consistency | 2 |
| D01 | Product decisions and incomplete Figma states | 104 |
| U01 | Shared typography, controls and spacing | 42 |
| U02 | Brand assets, icons, surfaces and glow | 15 |
| U03 | Shared result sheets, tabs and activity rows | 29 |
| V01 | Measurement and native/live verification | 16 |
| O01 | Parked observations | 1 |
| S02 | Onboarding — local UI/content | 5 |
| S03 | Login & Signup — local UI/content | 1 |
| S04 | Forgot Password — local UI/content | 1 |
| S05 | Email/Phone Verification — local UI/content | 4 |
| S06 | Biometrics — local UI/content | 9 |
| S07 | Passcode — local UI/content | 5 |
| S08 | KYC — local UI/content | 10 |
| S09 | Home — local UI/content | 13 |
| S10 | AI — local UI/content | 19 |
| S11 | Agent Cards — local UI/content | 17 |
| S12 | Approval Center — local UI/content | 11 |
| S13 | Notifications — local UI/content | 10 |
| S14 | Wallet — local UI/content | 18 |
| S15 | Transactions and Receipts — local UI/content | 6 |
| S16 | Profile and Settings — local UI/content | 18 |

## Full grouped finding index

Each row links to the canonical record by ID in [audit.json](audit.json); original evidence and Figma/mobile comparisons remain there. All statuses are **open**.

### F01 — Account and verification feedback

Legal links, unusable verification-token state, unavailable-biometric guidance, passcode mismatch message and verification of replacement phone.

Before implementation: Confirm legal destinations; preserve existing verification and authorization requirements.

| ID | Segment | Area | Classification |
|---|---|---|---|
| AUTH-013 | Login & Signup | Legal document access | implementation_flow_gap |
| VFY-015 | Email/Phone Verification | Enabled Verify without a usable verification token | implementation_flow_gap |
| BIO-023 | Biometrics | Unavailable-device guidance | implementation_flow_gap |
| PSC-020 | Passcode | Mismatch feedback clarity | implementation_flow_gap |
| PRF-005 | Profile and Settings | Changed verified phone skips verification | implementation_flow_gap |

Validation: Targeted mocked regression cases for the recorded issue; Check matching reference and adjacent entry/return path; Re-check affected shared consumers before marking any finding resolved.

### F02 — Approval and notification state consistency

Refresh/filter decided approvals; correct decided-state copy, unread total and pending decision visibility.

Before implementation: Keep request state independent from notification read state.

| ID | Segment | Area | Classification |
|---|---|---|---|
| APR-019 | Approval Center | Pending-filter membership after inline decision | implementation_flow_gap |
| APR-020 | Approval Center | Stale list after deciding in detail and returning | implementation_flow_gap |
| APR-021 | Approval Center | Contradictory copy on decided approvals | implementation_flow_gap |
| NTF-016 | Notifications | Unread badge uses loaded-page count | implementation_flow_gap |
| NTF-017 | Notifications | Opening a pending approval removes inline decisions | implementation_flow_gap |

Validation: Targeted mocked regression cases for the recorded issue; Check matching reference and adjacent entry/return path; Re-check affected shared consumers before marking any finding resolved.

### F03 — Wallet commands and transaction navigation

Prevent repeat submission, retain narration, keep bank errors visible, reconcile pending statuses and wire detail destinations/date filtering.

Before implementation: Confirm the intended Make a transfer destination before changing navigation.

| ID | Segment | Area | Classification |
|---|---|---|---|
| TXN-012 | Transactions and Receipts | Empty-state Make a transfer destination | implementation_flow_gap |
| TXN-024 | Transactions and Receipts | Date-filter timezone differs from display timezone | implementation_flow_gap |
| WAL-007 | Wallet | Transaction rows do not open details | implementation_flow_gap |
| WAL-008 | Wallet | Successful label while approval is pending | implementation_flow_gap |
| WAL-018 | Wallet | Bank-resolution error persistence | implementation_flow_gap |
| WAL-023 | Wallet | Withdrawal description is omitted from request command | implementation_flow_gap |
| WAL-024 | Wallet | Repeated Continue while fee lookup is pending | implementation_flow_gap |

Validation: Targeted mocked regression cases for the recorded issue; Check matching reference and adjacent entry/return path; Re-check affected shared consumers before marking any finding resolved.

### F04 — Card reveal and copy entry

Resolve disabled face-copy affordances and two-tap reveal while retaining scoped secure display.

Before implementation: Agree whether face copy should authenticate/open secure display or be removed; never expose card secrets to match a static frame.

| ID | Segment | Area | Classification |
|---|---|---|---|
| CARD-007 | Agent Cards | Card-copy affordances and success feedback | implementation_flow_gap |
| CARD-008 | Agent Cards | Two-tap entry into secure reveal | implementation_flow_gap |

Validation: Targeted mocked regression cases for the recorded issue; Check matching reference and adjacent entry/return path; Re-check affected shared consumers before marking any finding resolved.

### F05 — Notification permission timing

Place the introduction before the intended first OS permission request.

Before implementation: Agree first-request entry point and device-denial recovery, then verify on device.

| ID | Segment | Area | Classification |
|---|---|---|---|
| NTF-005 | Notifications | Permission request sequence | implementation_flow_gap |

Validation: Targeted mocked regression cases for the recorded issue; Check matching reference and adjacent entry/return path; Re-check affected shared consumers before marking any finding resolved.

### F06 — Home assistant entry

Define and wire the intended Home composer entry behavior.

Before implementation: Confirm which composer controls should start chat/attachment/voice and the center-tab destination.

| ID | Segment | Area | Classification |
|---|---|---|---|
| HOM-016 | Home | Inactive Home chat entry and controls | implementation_flow_gap |

Validation: Targeted mocked regression cases for the recorded issue; Check matching reference and adjacent entry/return path; Re-check affected shared consumers before marking any finding resolved.

### F07 — Missing designed capabilities requiring scope decisions

Automatic retail checkout, execution/outcome/fallback states, AI usage panel, approval modification/biometrics and subscription detail support.

Before implementation: Blocked on product/backend/provider/authentication policy decisions; not a cosmetic fix batch.

| ID | Segment | Area | Classification |
|---|---|---|---|
| AI-019 | AI | Assisted versus automatic checkout | implementation_flow_gap |
| AI-024 | AI | Checkout execution timeline | implementation_flow_gap |
| AI-025 | AI | Purchase-success result sheets | implementation_flow_gap |
| AI-026 | AI | Reopened purchase outcome cards | implementation_flow_gap |
| AI-027 | AI | Unable-to-complete fallback | implementation_flow_gap |
| AI-031 | AI | Credit-usage panel | implementation_flow_gap |
| APR-014 | Approval Center | Missing Modify and Modify Budget flow | implementation_flow_gap |
| APR-016 | Approval Center | Passcode versus biometric approval | implementation_flow_gap |
| TXN-013 | Transactions and Receipts | New subscription detail support | implementation_flow_gap |
| WAL-020 | Wallet | Withdrawal biometric option | implementation_flow_gap |

Validation: Targeted mocked regression cases for the recorded issue; Check matching reference and adjacent entry/return path; Re-check affected shared consumers before marking any finding resolved.

### F08 — Conditional catalogue consistency

Remove hardcoded annual allowance inconsistency and keep unavailable-payment copy consistent with actions.

Before implementation: Conditional mocked cases: current catalogue uses100 monthly credits; backend does not emit billingEnabled=false with enabled methods. Reproduce supported scenarios before implementation.

| ID | Segment | Area | Classification |
|---|---|---|---|
| PRF-024 | Profile and Settings | Annual plan hardcoded allowance copy | implementation_flow_gap |
| PRF-030 | Profile and Settings | Disabled-billing defensive consistency | implementation_flow_gap |

Validation: Targeted mocked regression cases for the recorded issue; Check matching reference and adjacent entry/return path; Re-check affected shared consumers before marking any finding resolved.

### D01 — Product decisions and incomplete Figma states

Resolve reference contradictions, provider scope, extra/missing states and authoritative data meaning before implementing the dependent differences.

Before implementation: Decision queue, not an implementation batch. Existing reference mistakes must not be copied into the app.

**Splash**

| ID | Area |
|---|---|
| SPL-005 | Orange splash variant |
| SPL-006 | Entrance timing |

**Forgot Password**

| ID | Area |
|---|---|
| FGP-011 | New-password supporting copy |
| FGP-012 | Verify enabled with partial OTP |

**Email/Phone Verification**

| ID | Area |
|---|---|
| VFY-006 | Phone code length and corresponding copy |
| VFY-010 | Additional Skip path |
| VFY-011 | Resend countdown location |
| VFY-012 | Active Verify shown with incomplete code |

**Biometrics**

| ID | Area |
|---|---|
| BIO-020 | Permission presentation and timing |
| BIO-021 | Setup/permission reference variants disagree |
| BIO-022 | Result background contains unrelated/success content |

**Passcode**

| ID | Area |
|---|---|
| PSC-018 | Duplicate keypad digit in Create/Confirm |
| PSC-019 | Success background step and completion state |
| PSC-023 | Biometric action policy differs by caller |

**KYC**

| ID | Area |
|---|---|
| KYC-009 | Hosted provider consent and account creation scope |
| KYC-013 | Bank verification versus cardholder completion |
| KYC-014 | Unspecified error, review and unavailable states |
| KYC-015 | Reference BVN example length |
| KYC-016 | Repeated submission progress panels |
| KYC-017 | NIN privacy copy wording |

**Home**

| ID | Area |
|---|---|
| HOM-007 | Missing daily balance change |
| HOM-009 | Visibility-toggle icon convention |
| HOM-010 | Dashboard currency specification |
| HOM-012 | Bonde Insight content |
| HOM-019 | Transaction icon and positive/negative meaning |
| HOM-021 | Alternate peach KYC promotion |
| HOM-022 | Multiple verification reminder policy |
| HOM-024 | Center navigation action destination |
| HOM-025 | Loading, stale data and failure states |
| HOM-026 | Meaning of empty Home and below-fold content |

**AI**

| ID | Area |
|---|---|
| AI-004 | Suggestion set and product scope |
| AI-017 | Item-specific detail presentation and fare rules |
| AI-018 | Approval authentication step |
| AI-029 | Merchant connection, account confirmation and consent |
| AI-033 | Free versus Premium plan policy and navigation |
| AI-034 | Reference data inconsistencies |
| AI-035 | Additional media, billing and error states without reference designs |

**Agent Cards**

| ID | Area |
|---|---|
| CARD-006 | Sensitive card-data presentation |
| CARD-010 | Limit amount versus spending-progress meaning |
| CARD-014 | Additional card-menu financial actions |
| CARD-018 | Issuance network, currency and fee requirements |
| CARD-020 | Self-destruct usage controls and review value |
| CARD-022 | Merchant enrollment and unknown-merchant handling |
| CARD-024 | Budget time scope and exhaustion behavior |
| CARD-025 | Low-budget notification threshold |
| CARD-028 | Create authorization, KYC and pending issuance states |
| CARD-031 | Destroy meaning and retained financial history |
| CARD-032 | Permanent-delete screen and action |
| CARD-035 | Unspecified availability, funding and failure states |
| CARD-036 | Reference copy and sample inconsistencies |

**Approval Center**

| ID | Area |
|---|---|
| APR-013 | Payment metadata source and meaning |
| APR-015 | Unusual-activity banner and risk panel |
| APR-017 | Authentication on both decisions |
| APR-018 | Approval outcome and merchant-retry contract |
| APR-022 | Detail titles and reference navigation ambiguity |
| APR-023 | Standalone transfer-confirmation fragment |
| APR-024 | Reference filter and risk-example inconsistencies |
| APR-025 | Verification-state outcomes are underspecified |
| APR-026 | Reference currency versus supported approval data |
| APR-029 | Unspecified empty, loading, failure and decided-detail designs |
| APR-030 | Deriving approval subtype from generic transaction fields |
| APR-031 | Security-review context for inline list decisions |

**Notifications**

| ID | Area |
|---|---|
| NTF-006 | Native system prompt text and appearance |
| NTF-007 | Permission denial recovery |
| NTF-018 | Read-on-open and destination contract |
| NTF-019 | Inline approval authentication and outcome |
| NTF-020 | Lock screen reference and native delivery |
| NTF-021 | Empty, loading and failure references |
| NTF-022 | Reference sample content consistency |

**Wallet**

| ID | Area |
|---|---|
| WAL-004 | Available/Pending/Reserved meaning |
| WAL-009 | View all destinations |
| WAL-010 | Currency scope and symbol formatting |
| WAL-012 | Deposit fee contract |
| WAL-014 | Funding progress/status meaning |
| WAL-025 | Wallet-specific receipt destination |
| WAL-029 | Budget editing keyboard and field presentation |
| WAL-034 | Category management navigation and defaults |
| WAL-036 | Reference labels and arithmetic inconsistencies |
| WAL-037 | Unspecified operational states |

**Transactions and Receipts**

| ID | Area |
|---|---|
| TXN-002 | Search field wording and reference variants |
| TXN-006 | Credit feed interpretation |
| TXN-008 | Date filter wording and initial values |
| TXN-009 | Direction defaults and clearing a selection |
| TXN-017 | Receipt access added beneath details |
| TXN-021 | Receipt versus selected-record currency |
| TXN-022 | Funding currency inconsistency in artwork |
| TXN-023 | Provider-fee and receipt expansion states |
| TXN-025 | Declined status filter interpretation |
| TXN-026 | Help destination and reference completeness |
| TXN-027 | Pending/failed/declined detail and receipt reference coverage |
| TXN-028 | Metadata availability, dates and historical card facts |
| TXN-029 | Reference duplicates and loading/error/search-result designs |

**Profile and Settings**

| ID | Area |
|---|---|
| PRF-006 | Email-change flow lacks segment designs |
| PRF-010 | Biometric wording and approval scope |
| PRF-011 | Auto-lock reference is incomplete |
| PRF-013 | Passcode keypad reference typo |
| PRF-016 | Language/region option states |
| PRF-020 | Address deletion and duplicate frames |
| PRF-027 | Credit-pack arithmetic in reference |
| PRF-032 | Purchase result reference amounts |
| PRF-034 | Help and support additions |
| PRF-037 | Logout reference endpoint ambiguity |
| PRF-038 | Deletion completion and authorization designs |
| PRF-039 | Unspecified preference and operational states |

### U01 — Shared typography, controls and spacing

Agree target tokens and responsive scaling, then compare every consumer after changing shared widgets.

Before implementation: Agree canonical Figma token/component variants first; a shared change may address multiple records, but each record requires revalidation.

| ID | Segment | Area | Classification |
|---|---|---|---|
| AUTH-002 | Login & Signup | Form vertical placement | visual_estimate |
| AUTH-003 | Login & Signup | Horizontal margins | confirmed_difference |
| AUTH-004 | Login & Signup | Input height | confirmed_difference |
| AUTH-005 | Login & Signup | CTA height and radius | confirmed_difference |
| AUTH-006 | Login & Signup | Heading size | confirmed_difference |
| AUTH-007 | Login & Signup | Input and button text size | confirmed_difference |
| AUTH-008 | Login & Signup | Subtitle size and color | confirmed_difference |
| AUTH-009 | Login & Signup | Disabled CTA color | confirmed_difference |
| AUTH-010 | Login & Signup | Password visibility icon | visual_difference |
| ONB-001 | Onboarding | Heading typography | confirmed_difference |
| ONB-002 | Onboarding | Description typography | confirmed_difference |
| ONB-003 | Onboarding | Primary button geometry | confirmed_difference |
| ONB-010 | Onboarding | CTA text size | confirmed_difference |
| FGP-003 | Forgot Password | Heading typography | confirmed_difference |
| FGP-004 | Forgot Password | Supporting text sizing and tone | confirmed_difference |
| FGP-005 | Forgot Password | Field width, height, and text size | confirmed_difference |
| FGP-006 | Forgot Password | Primary CTA shape, size, text, and disabled color | confirmed_difference |
| FGP-008 | Forgot Password | Space between new-password fields | visual_difference |
| FGP-009 | Forgot Password | OTP box geometry and digits | confirmed_difference |
| FGP-010 | Forgot Password | OTP box fill | confirmed_difference |
| FGP-013 | Forgot Password | Password visibility icon | visual_difference |
| VFY-002 | Email/Phone Verification | Heading typography | confirmed_difference |
| VFY-003 | Email/Phone Verification | Supporting text size | confirmed_difference |
| VFY-004 | Email/Phone Verification | Shared input/CTA sizing and style | confirmed_difference |
| VFY-005 | Email/Phone Verification | OTP geometry | confirmed_difference |
| VFY-016 | Email/Phone Verification | Six-box row shape | confirmed_difference |
| BIO-001 | Biometrics | Setup heading size | confirmed_difference |
| BIO-002 | Biometrics | Supporting/card typography and wrapping | visual_difference |
| BIO-007 | Biometrics | Custom primary CTA sizing | confirmed_difference |
| BIO-009 | Biometrics | Scan heading size and weight | confirmed_difference |
| BIO-015 | Biometrics | Result typography | confirmed_difference |
| PSC-005 | Passcode | Heading and supporting typography | confirmed_difference |
| PSC-007 | Passcode | Key size and fill | confirmed_difference |
| PSC-008 | Passcode | Keypad digit typography | confirmed_difference |
| PSC-009 | Passcode | Indicator dot size and outline | confirmed_difference |
| PSC-010 | Passcode | Heading/subtitle scale and wrapping | visual_difference |
| PSC-011 | Passcode | Keypad layout and vertical span | visual_difference |
| PSC-012 | Passcode | Delete icon style | visual_difference |
| PSC-014 | Passcode | Result typography and wrapping | visual_difference |
| PSC-017 | Passcode | Continue button geometry | visual_difference |
| KYC-006 | KYC | Input styling | visual_difference |
| CARD-037 | Agent Cards | Primary CTA dimensions and corner shape | visual_difference |

Validation: Reference-size comparison at390px; Small viewport and text scaling checks where affected; Smoke-check every affected segment; Do not apply global scaling blindly or remove native secure/permission behavior.

### U02 — Brand assets, icons, surfaces and glow

Agree canonical brand assets and dark-surface/background construction; retain measurement and native-glyph limitations.

Before implementation: Agree canonical Figma token/component variants first; a shared change may address multiple records, but each record requires revalidation.

| ID | Segment | Area | Classification |
|---|---|---|---|
| AUTH-001 | Login & Signup | Logo width | confirmed_difference |
| SPL-001 | Splash | Logo width | confirmed_difference |
| SPL-002 | Splash | Tagline font size | confirmed_difference |
| SPL-003 | Splash | Tagline letter spacing | confirmed_difference |
| SPL-004 | Splash | Tagline color | confirmed_difference |
| FGP-002 | Forgot Password | Logo scale | confirmed_difference |
| VFY-001 | Email/Phone Verification | Header icon size | confirmed_difference |
| PSC-022 | Passcode | Background glow construction | confirmed_difference |
| HOM-003 | Home | Home horizontal insets | confirmed_difference |
| AI-003 | AI | Assistant branding | confirmed_difference |
| AI-007 | AI | Welcome background | confirmed_difference |
| TXN-001 | Transactions and Receipts | Transaction background token | confirmed_difference |
| TXN-019 | Transactions and Receipts | Receipt wordmark asset | confirmed_difference |
| PRF-001 | Profile and Settings | Shared dark surface | visual_difference |
| PRF-035 | Profile and Settings | About brand asset | visual_difference |

Validation: Reference-size comparison at390px; Small viewport and text scaling checks where affected; Smoke-check every affected segment; Do not apply global scaling blindly or remove native secure/permission behavior.

### U03 — Shared result sheets, tabs and activity rows

Align sheet scrims/headers/actions, tab controls and transaction-row geometry before local screen polishing.

Before implementation: Agree canonical Figma token/component variants first; a shared change may address multiple records, but each record requires revalidation.

| ID | Segment | Area | Classification |
|---|---|---|---|
| BIO-014 | Biometrics | Modal backdrop | confirmed_difference |
| BIO-016 | Biometrics | Result badge scale and treatment | confirmed_difference |
| BIO-017 | Biometrics | Failure colors | confirmed_difference |
| BIO-018 | Biometrics | Sheet surface, corners and top border | confirmed_difference |
| BIO-019 | Biometrics | Result-sheet vertical layout | visual_estimate |
| PSC-013 | Passcode | Modal backdrop | confirmed_difference |
| PSC-015 | Passcode | Result badge scale | visual_difference |
| PSC-016 | Passcode | Sheet surface, corners and placement | visual_difference |
| HOM-018 | Home | Home transaction card visual treatment | visual_difference |
| AI-023 | AI | Address form and footer presentation | visual_difference |
| CARD-013 | Agent Cards | Card transaction-row visuals | visual_difference |
| CARD-015 | Agent Cards | Card-filter sheet geometry | visual_difference |
| CARD-030 | Agent Cards | Pause/Destroy confirmation-sheet styling | visual_difference |
| CARD-033 | Agent Cards | Card activity/history presentation | visual_difference |
| APR-001 | Approval Center | Filter-tab visual treatment | confirmed_difference |
| APR-028 | Approval Center | Detail CTA dimensions, shape and icons | visual_difference |
| NTF-009 | Notifications | Filter control shape, position and badge | visual_difference |
| NTF-014 | Notifications | Card text hierarchy and wrapping | visual_difference |
| TXN-003 | Transactions and Receipts | Search field shape and icon sizing | visual_difference |
| TXN-004 | Transactions and Receipts | Transaction row geometry | confirmed_difference |
| TXN-005 | Transactions and Receipts | Feed text and status-badge styling | visual_difference |
| TXN-007 | Transactions and Receipts | Filter sheet size and scrolling | visual_difference |
| TXN-010 | Transactions and Receipts | Filter buttons and controls | visual_difference |
| WAL-006 | Wallet | Recent transaction icons, dates and statuses | confirmed_difference |
| WAL-019 | Wallet | Withdrawal review sheet | visual_difference |
| WAL-022 | Wallet | Withdrawal result sheet layout | visual_difference |
| PRF-004 | Profile and Settings | Name editor sheet | visual_difference |
| PRF-019 | Profile and Settings | Address sheet action placement | confirmed_difference |
| PRF-036 | Profile and Settings | Account-control confirmation layout | visual_difference |

Validation: Reference-size comparison at390px; Small viewport and text scaling checks where affected; Smoke-check every affected segment; Do not apply global scaling blindly or remove native secure/permission behavior.

### V01 — Measurement and native/live verification

Verify exact geometry, native font fallback, OS prompts/safe areas and audit coverage gates; these are not yet confirmed app defects.

Before implementation: Device/provider access and reviewed test account setup required. Test glyph blocks or absent OS chrome in widget captures are not evidence of production defects.

| ID | Segment | Area | Classification |
|---|---|---|---|
| AUTH-011 | Login & Signup | Warm glow distribution | visual_estimate |
| AUTH-014 | Login & Signup | Consent font inheritance | needs_native_verification |
| ONB-004 | Onboarding | Text block vertical placement | visual_estimate |
| SPL-007 | Splash | Bottom handle placement | needs_native_verification |
| FGP-007 | Forgot Password | Overall vertical placement | visual_estimate |
| FGP-014 | Forgot Password | OTP subtitle and countdown font inheritance | needs_native_verification |
| FGP-015 | Forgot Password | Background glow distribution | visual_estimate |
| VFY-013 | Email/Phone Verification | Explicit Geist inheritance in OTP text | needs_native_verification |
| VFY-017 | Email/Phone Verification | Background glow | visual_estimate |
| BIO-024 | Biometrics | Selected method versus supported/used OS modality | needs_device_verification |
| BIO-025 | Biometrics | Native prompt copy and custom CTA font inheritance | needs_native_verification |
| BIO-026 | Biometrics | Shared glow distribution | visual_estimate |
| PSC-021 | Passcode | Success Continue label font inheritance | needs_native_verification |
| APR-027 | Approval Center | Page glow strength and composition | visual_estimate |
| NTF-023 | Notifications | Background glow | visual_estimate |
| PRF-014 | Profile and Settings | Passcode visual treatment | visual_estimate |

### O01 — Parked observations

Record the reserved onboarding footer space; no fix until an explicit target behavior is chosen.

Before implementation: Observation only.

| ID | Segment | Area | Classification |
|---|---|---|---|
| ONB-006 | Onboarding | Footer space on first two slides | implementation_observation |

### S02 — Onboarding — local UI/content

Align remaining segment-specific copy, artwork, order, layout, information hierarchy and feature differences after common components and product choices.

Before implementation: Only implement findings whose intended behavior is agreed; content/provider/entitlement differences may require backend/product decisions.

| ID | Segment | Area | Classification |
|---|---|---|---|
| ONB-005 | Onboarding | Description to pagination gap | visual_difference |
| ONB-007 | Onboarding | Extra Skip action | confirmed_difference |
| ONB-008 | Onboarding | Artwork version | confirmed_difference |
| ONB-009 | Onboarding | Final CTA capitalization | confirmed_difference |
| ONB-011 | Onboarding | Art fade intensity | visual_difference |

Validation: Compare each listed finding with its linked Figma reference; Test the segment entry, forward/back and return-refresh path; Re-check empty/loading/error/decided states where designed; Keep financial values, auth gates and actual statuses authoritative.

### S03 — Login & Signup — local UI/content

Align remaining segment-specific copy, artwork, order, layout, information hierarchy and feature differences after common components and product choices.

Before implementation: Only implement findings whose intended behavior is agreed; content/provider/entitlement differences may require backend/product decisions.

| ID | Segment | Area | Classification |
|---|---|---|---|
| AUTH-012 | Login & Signup | Identifier support | confirmed_difference |

Validation: Compare each listed finding with its linked Figma reference; Test the segment entry, forward/back and return-refresh path; Re-check empty/loading/error/decided states where designed; Keep financial values, auth gates and actual statuses authoritative.

### S04 — Forgot Password — local UI/content

Align remaining segment-specific copy, artwork, order, layout, information hierarchy and feature differences after common components and product choices.

Before implementation: Only implement findings whose intended behavior is agreed; content/provider/entitlement differences may require backend/product decisions.

| ID | Segment | Area | Classification |
|---|---|---|---|
| FGP-001 | Forgot Password | Recovery identifier and supporting copy | confirmed_difference |

Validation: Compare each listed finding with its linked Figma reference; Test the segment entry, forward/back and return-refresh path; Re-check empty/loading/error/decided states where designed; Keep financial values, auth gates and actual statuses authoritative.

### S05 — Email/Phone Verification — local UI/content

Align remaining segment-specific copy, artwork, order, layout, information hierarchy and feature differences after common components and product choices.

Before implementation: Only implement findings whose intended behavior is agreed; content/provider/entitlement differences may require backend/product decisions.

| ID | Segment | Area | Classification |
|---|---|---|---|
| VFY-007 | Email/Phone Verification | Heading wording and wrapping | confirmed_difference |
| VFY-008 | Email/Phone Verification | Heading wording | confirmed_difference |
| VFY-009 | Email/Phone Verification | Accepted phone-number format | confirmed_difference |
| VFY-014 | Email/Phone Verification | Masked-phone display formatting | visual_difference |

Validation: Compare each listed finding with its linked Figma reference; Test the segment entry, forward/back and return-refresh path; Re-check empty/loading/error/decided states where designed; Keep financial values, auth gates and actual statuses authoritative.

### S06 — Biometrics — local UI/content

Align remaining segment-specific copy, artwork, order, layout, information hierarchy and feature differences after common components and product choices.

Before implementation: Only implement findings whose intended behavior is agreed; content/provider/entitlement differences may require backend/product decisions.

| ID | Segment | Area | Classification |
|---|---|---|---|
| BIO-003 | Biometrics | Method card dimensions and padding | confirmed_difference |
| BIO-004 | Biometrics | Card corners, selected border and shadow | confirmed_difference |
| BIO-005 | Biometrics | Card fill | confirmed_difference |
| BIO-006 | Biometrics | Face option icon tile | visual_difference |
| BIO-008 | Biometrics | Bottom actions placement | visual_difference |
| BIO-010 | Biometrics | Face viewport artwork | confirmed_difference |
| BIO-011 | Biometrics | Face progress-ring size and layering | confirmed_difference |
| BIO-012 | Biometrics | Fingerprint viewport, color, and glyph | confirmed_difference |
| BIO-013 | Biometrics | Viewport and instruction placement | visual_difference |

Validation: Compare each listed finding with its linked Figma reference; Test the segment entry, forward/back and return-refresh path; Re-check empty/loading/error/decided states where designed; Keep financial values, auth gates and actual statuses authoritative.

### S07 — Passcode — local UI/content

Align remaining segment-specific copy, artwork, order, layout, information hierarchy and feature differences after common components and product choices.

Before implementation: Only implement findings whose intended behavior is agreed; content/provider/entitlement differences may require backend/product decisions.

| ID | Segment | Area | Classification |
|---|---|---|---|
| PSC-001 | Passcode | Input architecture | confirmed_difference |
| PSC-002 | Passcode | Digit masking | confirmed_difference |
| PSC-003 | Passcode | Additional header badge | confirmed_difference |
| PSC-004 | Passcode | Additional manual action buttons | confirmed_difference |
| PSC-006 | Passcode | Vertical arrangement | visual_difference |

Validation: Compare each listed finding with its linked Figma reference; Test the segment entry, forward/back and return-refresh path; Re-check empty/loading/error/decided states where designed; Keep financial values, auth gates and actual statuses authoritative.

### S08 — KYC — local UI/content

Align remaining segment-specific copy, artwork, order, layout, information hierarchy and feature differences after common components and product choices.

Before implementation: Only implement findings whose intended behavior is agreed; content/provider/entitlement differences may require backend/product decisions.

| ID | Segment | Area | Classification |
|---|---|---|---|
| KYC-001 | KYC | KYC entry route and screen hierarchy | confirmed_difference |
| KYC-002 | KYC | Form presentation and dismissal | confirmed_difference |
| KYC-003 | KYC | Missing NIN input | confirmed_difference |
| KYC-004 | KYC | Additional required data and scrolling | confirmed_difference |
| KYC-005 | KYC | Identifier cards, icons and explanatory copy | confirmed_difference |
| KYC-007 | KYC | BVN visibility | confirmed_difference |
| KYC-008 | KYC | Primary action copy, position and dimensions | confirmed_difference |
| KYC-010 | KYC | Submitted-state presentation and message | confirmed_difference |
| KYC-011 | KYC | Verification progress timeline | confirmed_difference |
| KYC-012 | KYC | Return action after submission | confirmed_difference |

Validation: Compare each listed finding with its linked Figma reference; Test the segment entry, forward/back and return-refresh path; Re-check empty/loading/error/decided states where designed; Keep financial values, auth gates and actual statuses authoritative.

### S09 — Home — local UI/content

Align remaining segment-specific copy, artwork, order, layout, information hierarchy and feature differences after common components and product choices.

Before implementation: Only implement findings whose intended behavior is agreed; content/provider/entitlement differences may require backend/product decisions.

| ID | Segment | Area | Classification |
|---|---|---|---|
| HOM-001 | Home | Profile avatar shape and size | confirmed_difference |
| HOM-002 | Home | Greeting text and typography | confirmed_difference |
| HOM-004 | Home | Balance card geometry | confirmed_difference |
| HOM-005 | Home | Balance typography | confirmed_difference |
| HOM-006 | Home | Balance gradient and grain | visual_difference |
| HOM-008 | Home | ACTIVE badge placement and empty state | confirmed_difference |
| HOM-011 | Home | Quick-action scale, fill and border | confirmed_difference |
| HOM-013 | Home | Insight/Talk composition proportions | visual_difference |
| HOM-014 | Home | Talk card styling | visual_difference |
| HOM-015 | Home | Home composer shape, outline and typeface | confirmed_difference |
| HOM-017 | Home | Excess gap before recent transactions | confirmed_difference |
| HOM-020 | Home | Compact verification banner | confirmed_difference |
| HOM-023 | Home | Bottom navigation styling | confirmed_difference |

Validation: Compare each listed finding with its linked Figma reference; Test the segment entry, forward/back and return-refresh path; Re-check empty/loading/error/decided states where designed; Keep financial values, auth gates and actual statuses authoritative.

### S10 — AI — local UI/content

Align remaining segment-specific copy, artwork, order, layout, information hierarchy and feature differences after common components and product choices.

Before implementation: Only implement findings whose intended behavior is agreed; content/provider/entitlement differences may require backend/product decisions.

| ID | Segment | Area | Classification |
|---|---|---|---|
| AI-001 | AI | Welcome message | confirmed_difference |
| AI-002 | AI | Welcome typography | confirmed_difference |
| AI-005 | AI | Typing state suggestion layout | confirmed_difference |
| AI-006 | AI | Chat toolbar and conversation title | confirmed_difference |
| AI-008 | AI | Composer styling | confirmed_difference |
| AI-009 | AI | Conversation vertical alignment | confirmed_difference |
| AI-010 | AI | Reopened message timestamps | confirmed_difference |
| AI-011 | AI | Thinking indicator and bubbles | visual_difference |
| AI-012 | AI | Chat-history status metadata | confirmed_difference |
| AI-013 | AI | History visual layout | visual_difference |
| AI-014 | AI | Multiple-option list density | visual_difference |
| AI-015 | AI | Product review surfaces and action styling | visual_difference |
| AI-016 | AI | Single-item preview presentation | confirmed_difference |
| AI-020 | AI | Payment-method choice screen | confirmed_difference |
| AI-021 | AI | Saved-card selection and commitment | confirmed_difference |
| AI-022 | AI | Delivery-address chooser | confirmed_difference |
| AI-028 | AI | Merchant browser chrome and return actions | confirmed_difference |
| AI-030 | AI | Low-credit header treatment | confirmed_difference |
| AI-032 | AI | Exhausted-credit explanation and composer | confirmed_difference |

Validation: Compare each listed finding with its linked Figma reference; Test the segment entry, forward/back and return-refresh path; Re-check empty/loading/error/decided states where designed; Keep financial values, auth gates and actual statuses authoritative.

### S11 — Agent Cards — local UI/content

Align remaining segment-specific copy, artwork, order, layout, information hierarchy and feature differences after common components and product choices.

Before implementation: Only implement findings whose intended behavior is agreed; content/provider/entitlement differences may require backend/product decisions.

| ID | Segment | Area | Classification |
|---|---|---|---|
| CARD-001 | Agent Cards | Empty-card panel, illustration and copy | confirmed_difference |
| CARD-002 | Agent Cards | Card-list search | visual_difference |
| CARD-003 | Agent Cards | Populated card-stack layout | confirmed_difference |
| CARD-004 | Agent Cards | Card-face proportions and typography | visual_difference |
| CARD-005 | Agent Cards | Card pattern and shadow | visual_difference |
| CARD-009 | Agent Cards | Extra card balance panel | confirmed_difference |
| CARD-011 | Agent Cards | Merchant allowlist display | confirmed_difference |
| CARD-012 | Agent Cards | Rule-panel spacing and status treatment | visual_difference |
| CARD-016 | Agent Cards | Creation title and step-header sizing | visual_difference |
| CARD-017 | Agent Cards | Card-type tiles | visual_difference |
| CARD-019 | Agent Cards | Rule form inputs and containers | visual_difference |
| CARD-021 | Agent Cards | Verified merchant picker presentation | confirmed_difference |
| CARD-023 | Agent Cards | Category chooser search, options and header | confirmed_difference |
| CARD-026 | Agent Cards | Switch styling and review interactivity | visual_difference |
| CARD-027 | Agent Cards | Review composition | visual_difference |
| CARD-029 | Agent Cards | Edit Rules field order and form reuse | confirmed_difference |
| CARD-034 | Agent Cards | Capacity and downgrade-sheet proportions | visual_difference |

Validation: Compare each listed finding with its linked Figma reference; Test the segment entry, forward/back and return-refresh path; Re-check empty/loading/error/decided states where designed; Keep financial values, auth gates and actual statuses authoritative.

### S12 — Approval Center — local UI/content

Align remaining segment-specific copy, artwork, order, layout, information hierarchy and feature differences after common components and product choices.

Before implementation: Only implement findings whose intended behavior is agreed; content/provider/entitlement differences may require backend/product decisions.

| ID | Segment | Area | Classification |
|---|---|---|---|
| APR-002 | Approval Center | Feed grouping and age labels | confirmed_difference |
| APR-003 | Approval Center | Merchant/approval avatar colors and glyphs | visual_difference |
| APR-004 | Approval Center | Additional status chip and billing-tag layout | confirmed_difference |
| APR-005 | Approval Center | Approval card surfaces, divider and typography | visual_difference |
| APR-006 | Approval Center | Inline decision-button order and appearance | confirmed_difference |
| APR-007 | Approval Center | Detail summary-card container | confirmed_difference |
| APR-008 | Approval Center | Detail amount typography and period suffix | confirmed_difference |
| APR-009 | Approval Center | Header subtitle and frequency-tag treatment | confirmed_difference |
| APR-010 | Approval Center | Missing AI context/recommendation panel | confirmed_difference |
| APR-011 | Approval Center | Recurring-estimate banner placement and scope | confirmed_difference |
| APR-012 | Approval Center | Payment-details rows and spacing | visual_difference |

Validation: Compare each listed finding with its linked Figma reference; Test the segment entry, forward/back and return-refresh path; Re-check empty/loading/error/decided states where designed; Keep financial values, auth gates and actual statuses authoritative.

### S13 — Notifications — local UI/content

Align remaining segment-specific copy, artwork, order, layout, information hierarchy and feature differences after common components and product choices.

Before implementation: Only implement findings whose intended behavior is agreed; content/provider/entitlement differences may require backend/product decisions.

| ID | Segment | Area | Classification |
|---|---|---|---|
| NTF-001 | Notifications | Permission introduction composition | confirmed_difference |
| NTF-002 | Notifications | Permission heading and explanatory copy | confirmed_difference |
| NTF-003 | Notifications | Permission bell illustration | visual_difference |
| NTF-004 | Notifications | Permission actions and spacing | visual_difference |
| NTF-008 | Notifications | Feed page title | confirmed_difference |
| NTF-010 | Notifications | Notification card surface and geometry | confirmed_difference |
| NTF-011 | Notifications | Card unread indicator | confirmed_difference |
| NTF-012 | Notifications | Icon containers and event mapping | confirmed_difference |
| NTF-013 | Notifications | Feed timestamp precision | confirmed_difference |
| NTF-015 | Notifications | Approval action order and Decline styling | confirmed_difference |

Validation: Compare each listed finding with its linked Figma reference; Test the segment entry, forward/back and return-refresh path; Re-check empty/loading/error/decided states where designed; Keep financial values, auth gates and actual statuses authoritative.

### S14 — Wallet — local UI/content

Align remaining segment-specific copy, artwork, order, layout, information hierarchy and feature differences after common components and product choices.

Before implementation: Only implement findings whose intended behavior is agreed; content/provider/entitlement differences may require backend/product decisions.

| ID | Segment | Area | Classification |
|---|---|---|---|
| WAL-001 | Wallet | Dashboard balance-card hierarchy | confirmed_difference |
| WAL-002 | Wallet | Additional banking-verification panel | confirmed_difference |
| WAL-003 | Wallet | Dashboard spacing, actions and overall surfaces | visual_difference |
| WAL-005 | Wallet | Spending-limit panel proportions | visual_difference |
| WAL-011 | Wallet | Amount entry and keypad | visual_difference |
| WAL-013 | Wallet | Funding instructions visual hierarchy and actions | confirmed_difference |
| WAL-015 | Wallet | Withdrawal saved-account cards | visual_difference |
| WAL-016 | Wallet | Bank-picker presentation | visual_difference |
| WAL-017 | Wallet | Bank form layout and action position | visual_difference |
| WAL-021 | Wallet | Withdrawal processing presentation | confirmed_difference |
| WAL-026 | Wallet | Budget hero amount hierarchy | confirmed_difference |
| WAL-027 | Wallet | Budget reset banner and allocation cards | visual_difference |
| WAL-028 | Wallet | Allocation spent/remaining arrangement | confirmed_difference |
| WAL-030 | Wallet | Budget-updated sheet | visual_difference |
| WAL-031 | Wallet | Analytics header, controls and chart typography | visual_difference |
| WAL-032 | Wallet | Analytics comparison indicator colors | visual_difference |
| WAL-033 | Wallet | Donut geometry and category palette | visual_difference |
| WAL-035 | Wallet | Category chooser content, ordering and styling | visual_difference |

Validation: Compare each listed finding with its linked Figma reference; Test the segment entry, forward/back and return-refresh path; Re-check empty/loading/error/decided states where designed; Keep financial values, auth gates and actual statuses authoritative.

### S15 — Transactions and Receipts — local UI/content

Align remaining segment-specific copy, artwork, order, layout, information hierarchy and feature differences after common components and product choices.

Before implementation: Only implement findings whose intended behavior is agreed; content/provider/entitlement differences may require backend/product decisions.

| ID | Segment | Area | Classification |
|---|---|---|---|
| TXN-011 | Transactions and Receipts | Empty-state proportions | visual_difference |
| TXN-014 | Transactions and Receipts | Detail heading, spacing and visible content | visual_difference |
| TXN-015 | Transactions and Receipts | Detail value weights, rows and dividers | visual_difference |
| TXN-016 | Transactions and Receipts | Linked-card icon and panel geometry | visual_difference |
| TXN-018 | Transactions and Receipts | Receipt paper, printer slot and typography | visual_difference |
| TXN-020 | Transactions and Receipts | Receipt date/time formatting | confirmed_difference |

Validation: Compare each listed finding with its linked Figma reference; Test the segment entry, forward/back and return-refresh path; Re-check empty/loading/error/decided states where designed; Keep financial values, auth gates and actual statuses authoritative.

### S16 — Profile and Settings — local UI/content

Align remaining segment-specific copy, artwork, order, layout, information hierarchy and feature differences after common components and product choices.

Before implementation: Only implement findings whose intended behavior is agreed; content/provider/entitlement differences may require backend/product decisions.

| ID | Segment | Area | Classification |
|---|---|---|---|
| PRF-002 | Profile and Settings | Profile identity hierarchy | confirmed_difference |
| PRF-003 | Profile and Settings | Personal-information title and rows | visual_difference |
| PRF-007 | Profile and Settings | Settings navigation additions | confirmed_difference |
| PRF-008 | Profile and Settings | Settings summaries | confirmed_difference |
| PRF-009 | Profile and Settings | Security navigation addition | confirmed_difference |
| PRF-012 | Profile and Settings | Passcode stage copy | confirmed_difference |
| PRF-015 | Profile and Settings | Device labels | confirmed_difference |
| PRF-017 | Profile and Settings | Address card presentation | visual_difference |
| PRF-018 | Profile and Settings | Address save checkbox | confirmed_difference |
| PRF-021 | Profile and Settings | Welcome-credit entitlement | confirmed_difference |
| PRF-022 | Profile and Settings | Premium monthly-credit entitlement | confirmed_difference |
| PRF-023 | Profile and Settings | Plan deposit-fee disclosure | confirmed_difference |
| PRF-025 | Profile and Settings | Upgrade recurrence and payment policy | confirmed_difference |
| PRF-026 | Profile and Settings | Billing and credits breakdown additions | confirmed_difference |
| PRF-028 | Profile and Settings | Purchase payment-method coverage | confirmed_difference |
| PRF-029 | Profile and Settings | Purchase review hierarchy and copy | visual_difference |
| PRF-031 | Profile and Settings | Purchase processing presentation | confirmed_difference |
| PRF-033 | Profile and Settings | Purchase outcome container and navigation | confirmed_difference |

Validation: Compare each listed finding with its linked Figma reference; Test the segment entry, forward/back and return-refresh path; Re-check empty/loading/error/decided states where designed; Keep financial values, auth gates and actual statuses authoritative.

## Validation and maintenance

- All 387 existing findings and their classifications/evidence/resolution states are preserved.
- All 387 IDs occur in exactly one primary batch; no ID is omitted or duplicated.
- No additional defect is inferred from an unreviewed standalone frame.
- Conditional PRF-024/PRF-030 remain conditional; they are not evidence of a current live payment bypass.
- Widget-only missing system chrome or glyph blocks are not treated as production defects.
- Existing test results are historical audit evidence; no app implementation or test execution was performed in this grouping review.
- Changes in this review are limited to audit planning files and review metadata.

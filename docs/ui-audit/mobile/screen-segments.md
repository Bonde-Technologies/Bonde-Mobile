# Current consolidated final mobile review

The remaining local implementation is delivered as [one combined batch](segments/39-consolidated-final-mobile-fix/review.html), with [seven corrections](segments/39-consolidated-final-mobile-fix/changes.json) and the whole-app responsive/flow sweep. The ledger is 499 historical records; all 492 preceding canonical objects remain exact. [Authoritative scope and acceptance](final-mobile-fix.md). Earlier next-segment suggestions below are historical and superseded. User visual/design, native and provider acceptance remain open; signing and deployment are deferred.

# Consolidated screen segments

One screen-level segment contains all of its UI, flow, state, responsiveness and accessibility gaps. Component work and evidence batches are internal tasks, not separately approved segments. Show a consolidated screen review before moving to the next screen; keep unresolved decisions explicit.

The existing Figma segment order is retained. Each row is one review unit; historical component galleries remain supporting evidence, with their original implementation/validation status. No pending work becomes complete through regrouping.

| Order | Screen / related flow segment | Findings | Existing evidence |
|---|---|---:|---|
| 1 | Splash | 8 | [01-splash-onboarding](segments/01-splash-onboarding/review.html) |
| 2 | Onboarding | 13 | [01-splash-onboarding](segments/01-splash-onboarding/review.html) |
| 3 | Login & Signup | 16 | [02-login-signup](segments/02-login-signup/review.html) |
| 4 | Forgot Password | 22 | [03-forgot-password](segments/03-forgot-password/review.html) |
| 5 | Email/Phone Verification | 25 | [04-email-phone-verification](segments/04-email-phone-verification/review.html) |
| 6 | Biometrics | 39 | [05-biometrics-setup](segments/05-biometrics-setup/review.html) · [06-biometrics-scans](segments/06-biometrics-scans/review.html) · [07-biometrics-results](segments/07-biometrics-results/review.html) · [08-biometrics-capability](segments/08-biometrics-capability/review.html) · [09-biometrics-prompt](segments/09-biometrics-prompt/review.html) · [10-biometrics-enrollment](segments/10-biometrics-enrollment/review.html) |
| 7 | Passcode | 30 | [11-passcode-create-confirm](segments/11-passcode-create-confirm/review.html) · [12-passcode-entry](segments/12-passcode-entry/review.html) · [13-passcode-success](segments/13-passcode-success/review.html) |
| 8 | KYC | 22 | [14-kyc-entry](segments/14-kyc-entry/review.html) · [15-kyc-submission](segments/15-kyc-submission/review.html) · [16-legacy-banking-handoff](segments/16-legacy-banking-handoff/review.html) · [17-unified-banking-details](segments/17-unified-banking-details/review.html) |
| 9 | [Home](next-segment-home.md) | 32 | [18-home-header-balance](segments/18-home-header-balance/review.html) · [19-home-quick-actions](segments/19-home-quick-actions/review.html) · [20-home-complete](segments/20-home-complete/review.html) |
| 10 | [AI](next-segment-ai.md) | 43 | [21-ai-complete](segments/21-ai-complete/review.html) · [32-standalone-frame-reconciliation](segments/32-standalone-frame-reconciliation/review.html) · [33-service-orders-subscription-assistance](segments/33-service-orders-subscription-assistance/review.html) |
| 11 | Agent Cards | 46 | [22-agent-cards-complete](segments/22-agent-cards-complete/review.html) · [35-merchant-setup-confirmation](segments/35-merchant-setup-confirmation/review.html) · [36-secure-card-display-return](segments/36-secure-card-display-return/review.html) |
| 12 | Approval Center | 34 | [23-approval-center-complete](segments/23-approval-center-complete/review.html) |
| 13 | Notifications | 26 | [24-notifications-complete](segments/24-notifications-complete/review.html) |
| 14 | Wallet | 41 | [25-wallet-complete](segments/25-wallet-complete/review.html) |
| 15 | Transactions and Receipts | 32 | [26-transactions-receipts-complete](segments/26-transactions-receipts-complete/review.html) |
| 16 | Profile and Settings | 54 | [27-profile-settings-complete](segments/27-profile-settings-complete/review.html) · [34-support-ticket-contact-handoffs](segments/34-support-ticket-contact-handoffs/review.html) · [37-profile-media-avatar](segments/37-profile-media-avatar/review.html) · [38-profile-appearance-preferences](segments/38-profile-appearance-preferences/review.html) |

| 17 | Mobile integration and final sign-off | 9 | [28-mobile-integration-signoff](segments/28-mobile-integration-signoff/review.html) |

Profile appearance and preferences are implemented on feat/mobile-figma-ui-remediation: persistent save/read recovery,changed-field regional drafts,DST-aware supported zones,permission/registration-aware push,revision/cache fences and refreshed Settings return. All487 prior canonical objects remain exact;PRF-050–054 bring the historical ledger to492. [Current review](segments/38-profile-appearance-preferences/review.html). User visual,native and backend acceptance remain open. Remaining work is now [one consolidated final mobile fix](final-mobile-fix.md),including billing and a whole-app conformity sweep;earlier next-segment suggestions are superseded. Signing and deployment remain deferred.

Current public-link readiness: [29-public-app-links-readiness](segments/29-public-app-links-readiness/README.md). Existing471 canonical findings remain unchanged; INT-009 now has eight detail/acceptance items. Runtime implementation is not started.

Pre-release link implementation: [30-pre-release-app-links](segments/30-pre-release-app-links/review.html),eight exact www HTTPS roots and website fallback. All471 findings preserved;INT-009 remains open for deferred signing/deployment/native acceptance.

Current shared-asset follow-up: [31-exact-brand-wordmark](segments/31-exact-brand-wordmark/review.html),TXN-019/PRF-035. Original SVG source/access gaps resolved;visual/native acceptance remains pending. [Remaining local/deferred gaps](remaining-pre-release-gaps.md).

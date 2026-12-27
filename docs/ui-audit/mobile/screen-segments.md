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
| 10 | [AI](next-segment-ai.md) | 39 | [21-ai-complete](segments/21-ai-complete/review.html) |
| 11 | Agent Cards | 40 | [22-agent-cards-complete](segments/22-agent-cards-complete/review.html) |
| 12 | Approval Center | 34 | [23-approval-center-complete](segments/23-approval-center-complete/review.html) |
| 13 | Notifications | 26 | [24-notifications-complete](segments/24-notifications-complete/review.html) |
| 14 | Wallet | 41 | [25-wallet-complete](segments/25-wallet-complete/review.html) |
| 15 | Transactions and Receipts | 32 | [26-transactions-receipts-complete](segments/26-transactions-receipts-complete/review.html) |
| 16 | Profile and Settings | 43 | [27-profile-settings-complete](segments/27-profile-settings-complete/review.html) |

Profile and Settings is the active complete-segment review, pending visual/native/provider acceptance and exact About wordmark asset. All sixteen inventoried mobile segments have implementation evidence. Next proposed scope: [Mobile integration and final sign-off](next-segment-mobile-signoff.md), not started.

All 458 earlier canonical finding objects and IDs remain unchanged. Four account/action/billing/record findings were appended, bringing the audit to 462. Every one of the 43 Profile findings has a current progress note. No global coverage gate is silently closed.

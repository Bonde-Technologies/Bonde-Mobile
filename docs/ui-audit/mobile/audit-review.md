# Mobile UI and flow remediation

Continue on **feat/mobile-figma-ui-remediation**, based on main at 3c33f75. The audit and existing/future mobile changes live in this repository.

**Splash/Onboarding:** [review](segments/01-splash-onboarding/review.html). Orange Splash retained.

**Login/Signup:** [review](segments/02-login-signup/review.html). Email-only Login and website legal links retained.

**Forgot Password:** [review](segments/03-forgot-password/review.html).

**Email/Phone Verification:** [review](segments/04-email-phone-verification/review.html).

**Biometrics setup/cards:** [review](segments/05-biometrics-setup/review.html).

**Face/Fingerprint scans:** [review](segments/06-biometrics-scans/review.html).

**Biometrics result sheets:** implemented, awaiting visual review. [Before/after gallery](segments/07-biometrics-results/review.html) · [Biometrics register](next-segment-biometrics.md).

**Native capability/error states:** implemented, awaiting visual review. [Before/after gallery](segments/08-biometrics-capability/review.html).

**Native prompt timing/cancellation:** implemented, awaiting visual review and actual OS prompt verification. [Before/after gallery](segments/09-biometrics-prompt/review.html).

**Before the next fix:** [Enrollment consistency/recovery gaps and acceptance](next-fix-biometrics-enrollment.md). Genuine Android OS prompt checks need explicit approval for disposable virtual enrollment; iOS/physical verification remains pending.

| Order | Segment | Records | Status |
|---:|---|---:|---|
| 1 | Splash | 8 | implementation_complete_visual_review_available |
| 2 | Onboarding | 13 | implementation_complete_visual_review_available |
| 3 | Login & Signup | 16 | implementation_complete_visual_review_available |
| 4 | Forgot Password | 22 | implementation_complete_visual_review_available |
| 5 | Email/Phone Verification | 25 | implementation_complete_visual_review_available |
| 6 | Biometrics | 38 | setup_scan_results_capability_prompt_complete_enrollment_pending |
| 7 | Passcode | 23 | not_started |
| 8 | KYC | 17 | not_started |
| 9 | Home | 26 | not_started |
| 10 | AI | 35 | not_started |
| 11 | Agent Cards | 37 | not_started |
| 12 | Approval Center | 31 | not_started |
| 13 | Notifications | 23 | not_started |
| 14 | Wallet | 37 | not_started |
| 15 | Transactions and Receipts | 29 | not_started |
| 16 | Profile and Settings | 39 | not_started |

All418 records from the preceding capability review remain unchanged, including the original387 findings. Native prompt ownership/stale retry intent is added as BIO-038;419 canonical findings are now tracked. BIO-035 is now confirmed/reproduced and implemented; BIO-034 remains pending reconciliation. Implementation and visual approval remain separate.

[Exact result checks and limitations](segments/07-biometrics-results/review.json): regressions, the baseline duplicate-action reproduction, ten representative responsive configurations, Android synthetic preview, static analysis and Android build. No real OS authentication/account/enrollment or provider request was performed. iOS/physical-device validation remains pending. Test totals overlap and must not be summed.

AUTH-R01 remains a separate open entry/shared-validator follow-up. Native BIO-020,021,023–025,034 remain pending.

[Master audit](audit.json) · [Segment plan](segment-plan.json) · [Dependency groups](fix-groups.json) · [Original grouped review](audit-review-before-implementation.md)

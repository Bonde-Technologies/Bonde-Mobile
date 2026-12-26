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

**Native prompt timing/cancellation:** Android native verified, awaiting visual review. [Before/after gallery](segments/09-biometrics-prompt/review.html) · [Approved native OS results](segments/09-biometrics-prompt/native-os/review.html).

**Before the next fix:** [Enrollment consistency/recovery gaps and acceptance](next-fix-biometrics-enrollment.md). Approved genuine Android checks passed; iOS/physical verification remains pending.

| Order | Segment | Records | Status |
|---:|---|---:|---|
| 1 | Splash | 8 | implementation_complete_visual_review_available |
| 2 | Onboarding | 13 | implementation_complete_visual_review_available |
| 3 | Login & Signup | 16 | implementation_complete_visual_review_available |
| 4 | Forgot Password | 22 | implementation_complete_visual_review_available |
| 5 | Email/Phone Verification | 25 | implementation_complete_visual_review_available |
| 6 | Biometrics | 39 | setup_scan_results_capability_prompt_android_verified_enrollment_pending |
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

All419 records from the preceding prompt review remain unchanged. Approved native verification reproduced/fixed BIO-039 (confirmed stop with no original reply retaining a busy owner);420 canonical findings are now tracked. BIO-034 enrollment consistency remains next; implementation, visual approval and physical/iOS verification are separate.

[Exact result checks and limitations](segments/07-biometrics-results/review.json): regressions, the baseline duplicate-action reproduction, ten representative responsive configurations, Android synthetic preview, static analysis and Android build. No real OS authentication/account/enrollment or provider request was performed. iOS/physical-device validation remains pending. Test totals overlap and must not be summed.

AUTH-R01 remains a separate open entry/shared-validator follow-up. Native BIO-020,021,023–025,034 remain pending.

[Master audit](audit.json) · [Segment plan](segment-plan.json) · [Dependency groups](fix-groups.json) · [Original grouped review](audit-review-before-implementation.md)

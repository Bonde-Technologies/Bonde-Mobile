# Mobile UI and flow remediation

Continue on **feat/mobile-figma-ui-remediation**, based on main at 3c33f75. The audit and existing/future mobile changes live in this repository.

**Splash/Onboarding:** [review](segments/01-splash-onboarding/review.html). Orange Splash retained.

**Login/Signup:** [review](segments/02-login-signup/review.html). Email-only Login and website legal links retained.

**Forgot Password:** [review](segments/03-forgot-password/review.html).

**Email/Phone Verification:** [review](segments/04-email-phone-verification/review.html).

**Biometrics setup/cards:** [review](segments/05-biometrics-setup/review.html).

**Face/Fingerprint scans:** implemented, awaiting visual review. [Before/after gallery](segments/06-biometrics-scans/review.html) · [Biometrics register](next-segment-biometrics.md).

**Before the next fix:** [Success/failure result sheets: exact gaps and acceptance checks](next-fix-biometrics-results.md). No result-sheet/native-service changes yet.

| Order | Segment | Records | Status |
|---:|---|---:|---|
| 1 | Splash | 8 | implementation_complete_visual_review_available |
| 2 | Onboarding | 13 | implementation_complete_visual_review_available |
| 3 | Login & Signup | 16 | implementation_complete_visual_review_available |
| 4 | Forgot Password | 22 | implementation_complete_visual_review_available |
| 5 | Email/Phone Verification | 25 | implementation_complete_visual_review_available |
| 6 | Biometrics | 35 | setup_and_scans_complete_results_native_not_started |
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

All 410 records from the preceding review remain unchanged, including all 387 original findings. Six scan-related observations were added: four implemented flow fixes and two explicit pending result/enrollment follow-ups. There are 416 canonical findings; progress and visual approval remain separate.

[Exact scan checks and limitations](segments/06-biometrics-scans/review.json): regression/flow checks, ten representative responsive configurations, Android preview, static analysis and Android build. No real OS authentication/account/enrollment operation was performed. iOS/physical-device and provider validation remain pending. Test totals overlap and must not be summed.

AUTH-R01 remains a separate open entry/shared-validator follow-up. BIO-034 remains pending server/local reconciliation; BIO-035 is a source-observed result action follow-up for the next fix.

[Master audit](audit.json) · [Segment plan](segment-plan.json) · [Dependency groups](fix-groups.json) · [Original grouped review](audit-review-before-implementation.md)

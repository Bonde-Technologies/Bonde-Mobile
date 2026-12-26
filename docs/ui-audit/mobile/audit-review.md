# Mobile UI and flow remediation

Continue on **feat/mobile-figma-ui-remediation**, based on main at 3c33f75. The complete audit and existing/future mobile work live in this repository.

**Splash/Onboarding:** [review](segments/01-splash-onboarding/review.html). Orange Splash retained.

**Login/Signup:** [review](segments/02-login-signup/review.html). Email-only Login and website legal links retained.

**Forgot Password:** [review](segments/03-forgot-password/review.html).

**Email/Phone Verification:** [review](segments/04-email-phone-verification/review.html).

**Biometrics setup/cards:** implemented, awaiting visual review. [Before/after gallery](segments/05-biometrics-setup/review.html) · [Biometrics register](next-segment-biometrics.md). Scan/result/native-flow parts remain pending.

**Before the next fix:** [Face/Fingerprint scan screens: exact gaps, proposed changes and acceptance checks](next-fix-biometrics-scan.md). Show this detail after every completed part before proceeding.

| Order | Segment | Records | Status |
|---:|---|---:|---|
| 1 | Splash | 8 | implementation_complete_visual_review_available |
| 2 | Onboarding | 13 | implementation_complete_visual_review_available |
| 3 | Login & Signup | 16 | implementation_complete_visual_review_available |
| 4 | Forgot Password | 22 | implementation_complete_visual_review_available |
| 5 | Email/Phone Verification | 25 | implementation_complete_visual_review_available |
| 6 | Biometrics | 29 | setup_complete_remaining_parts_not_started |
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

All 407 records from the preceding review are preserved unchanged, including all 387 original findings. Three new setup flow/accessibility gaps were added; 410 canonical findings are tracked. Implementation progress and visual approval remain separate from historical observations.

[Setup checks and limitations](segments/05-biometrics-setup/review.json): 122 regression tests, ten responsive configurations, Android preview, static analysis and Android build. Native OS authentication/enrollment, iOS and physical devices remain pending.

[Previous verification checks and limitations](segments/04-email-phone-verification/review.json): real OTP delivery/expiry, iOS and physical devices remain pending. Test totals overlap and must not be summed.

AUTH-R01 remains a separate open follow-up for entry/shared-validator API bounds outside this part.

[Master audit](audit.json) · [Segment plan](segment-plan.json) · [Dependency groups](fix-groups.json) · [Original grouped review](audit-review-before-implementation.md)

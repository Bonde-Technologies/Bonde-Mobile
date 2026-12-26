# Mobile UI and flow remediation

Continue on **feat/mobile-figma-ui-remediation**, based on main at 3c33f75. The complete audit and existing/future mobile work live in this repository; earlier workspace review links remain compatible.

**Splash/Onboarding:** [review](segments/01-splash-onboarding/review.html). Orange Splash retained.

**Login/Signup:** [review](segments/02-login-signup/review.html). Email-only Login and website legal links retained.

**Forgot Password:** [review](segments/03-forgot-password/review.html).

**Email/Phone Verification:** implemented, awaiting visual review. [Before/after and responsive/native gallery](segments/04-email-phone-verification/review.html) · [Fix register](next-segment-email-phone-verification.md).

**Before the next fix:** [Detailed Biometrics gaps, proposed fix order, decisions and acceptance checks](next-segment-biometrics.md). No Biometrics code changes yet. Show this level of next-fix detail after each completed segment before proceeding.

| Order | Segment | Records | Status |
|---:|---|---:|---|
| 1 | Splash | 8 | implementation_complete_visual_review_available |
| 2 | Onboarding | 13 | implementation_complete_visual_review_available |
| 3 | Login & Signup | 16 | implementation_complete_visual_review_available |
| 4 | Forgot Password | 22 | implementation_complete_visual_review_available |
| 5 | Email/Phone Verification | 25 | implementation_complete_visual_review_available |
| 6 | Biometrics | 26 | not_started |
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

All 399 records from the preceding review are preserved unchanged, including all 387 original findings. Eight new verification flow gaps were added; 407 canonical findings are tracked. Implementation progress and visual approval are separate from historical observations.

[Exact verification results and limitations](segments/04-email-phone-verification/review.json): auth/routing tests, nine responsive configurations, 200% text/keyboard tests, native preview, analysis and Android build. Real delivery/expiry, iOS runtime and physical devices remain pending. Test-run totals overlap and must not be summed.

AUTH-R01 remains a separate open follow-up for entry/shared-validator API bounds outside this segment.

[Master audit](audit.json) · [Segment plan](segment-plan.json) · [Dependency groups](fix-groups.json) · [Original grouped review](audit-review-before-implementation.md)

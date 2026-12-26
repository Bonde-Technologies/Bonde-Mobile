# Mobile UI and flow remediation

Continue on **feat/mobile-figma-ui-remediation**, created from main at 3c33f75. Existing entry and Login/Signup work plus the complete audit were saved in 27bcb20. The audit now lives in the mobile repository; prior workspace links remain available through a compatibility symlink.

**Splash and Onboarding:** [before/after review](segments/01-splash-onboarding/review.html). Orange Splash retained.

**Login & Signup:** [before/after review](segments/02-login-signup/review.html). Email-only Login and public website legal links retained.

**Forgot Password:** implementation complete, awaiting visual review. [Before/after, responsiveness and Android gallery](segments/03-forgot-password/review.html) · [Fix register](next-segment-forgot-password.md).

| Order | Segment | Records | Status |
|---:|---|---:|---|
| 1 | Splash | 8 | implementation_complete_visual_review_available |
| 2 | Onboarding | 13 | implementation_complete_visual_review_available |
| 3 | Login & Signup | 16 | implementation_complete_visual_review_available |
| 4 | Forgot Password | 22 | implementation_complete_visual_review_available |
| 5 | Email/Phone Verification | 17 | not_started |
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

All 392 records from the previous review are preserved unchanged, including all 387 original audit findings. Seven new recovery flow gaps were added and implemented. 399 records remain tracked. Historical findings stay intact; implementation progress and visual approval are tracked separately.

Current recovery verification: [exact checks and limitations](segments/03-forgot-password/review.json). Nine real-font responsive configurations, keyboard/large-text checks, mocked auth/routing regressions, static analysis and Android build evidence are saved with the review. iOS runtime and physical devices remain pending.

**Additional follow-up AUTH-R01:** entry-form length limits in Login/Signup still need a scoped review; recovery has been aligned with its API limits. This is tracked separately from the399 findings.

**Next:** [Email/Phone Verification gaps](next-segment-email-phone-verification.md), with no implementation there in this task.

[Segment plan](segment-plan.json) · [Master audit](audit.json) · [Dependency groups](fix-groups.json) · [Original grouped review](audit-review-before-implementation.md)

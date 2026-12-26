# Mobile UI and flow remediation

Work follows Figma segments and includes UI, flow, accessibility and native verification.

**Splash and Onboarding:** implementation complete; [before/after and Android images](segments/01-splash-onboarding/review.html). Orange Splash retained.

**Login & Signup:** implementation complete, awaiting visual review. [Before/after and responsive gallery](segments/02-login-signup/review.html) · [Fix register](next-segment-login-signup.md).

| Order | Segment | Records | Status |
|---:|---|---:|---|
| 1 | Splash | 8 | implementation_complete_visual_review_available |
| 2 | Onboarding | 13 | implementation_complete_visual_review_available |
| 3 | Login & Signup | 16 | implementation_complete_visual_review_available |
| 4 | Forgot Password | 15 | not_started |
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

All 390 records from the previous review are preserved, including all 387 original audit records. Two newly found Signup flow gaps were added and implemented.392 records remain tracked; implementation progress is separate from visual approval and original findings remain as historical evidence.

Current Login/Signup verification: see [exact results and limitations](segments/02-login-signup/review.json). Real-font captures cover nine configurations, with separate keyboard, 200% text, legal links, duplicate-submit and retry checks. iOS runtime and physical devices remain follow-ups.

**Next:** [Forgot Password gaps](next-segment-forgot-password.md), with no implementation in that segment yet.

[Segment plan](segment-plan.json) · [Master audit](audit.json) · [Dependency groups](fix-groups.json) · [Original grouped review](audit-review-before-implementation.md)

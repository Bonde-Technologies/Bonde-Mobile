# KYC remediation register

**Current:** [Unified banking and shared details](segments/17-unified-banking-details/review.html), implemented awaiting visual/native/live review.

**Earlier ownership checks:** [Legacy handoff review](segments/16-legacy-banking-handoff/review.html).

**Earlier:** [Entry/cards](segments/14-kyc-entry/review.html) and [Submission receipt/timeline](segments/15-kyc-submission/review.html).

**Approved journey:** existing banking verification. Active BVN,explanatory NIN,required legal details and explicit Flutterwave consent. No NIN collection or new provider contract.

**Next proposed:** [Home header,balance and verification reminder](next-fix-home-header-balance.md),not started.

22 KYC findings tracked. Original observations remain unchanged;implementation progress is separate.

| ID | Area | Progress |
|---|---|---|
| KYC-001 | KYC entry route and screen hierarchy | kyc_entry_implemented_pending_visual_review |
| KYC-002 | Form presentation and dismissal | kyc_entry_implemented_pending_visual_review |
| KYC-003 | Missing NIN input | kyc_entry_implemented_pending_visual_review |
| KYC-004 | Additional required data and scrolling | unified_banking_details_implemented_pending_visual_native_live_review |
| KYC-005 | Identifier cards, icons and explanatory copy | kyc_entry_implemented_pending_visual_review |
| KYC-006 | Input styling | unified_banking_details_implemented_pending_visual_native_live_review |
| KYC-007 | BVN visibility | kyc_entry_implemented_pending_visual_review |
| KYC-008 | Primary action copy, position and dimensions | kyc_entry_implemented_pending_visual_review |
| KYC-009 | Hosted provider consent and account creation scope | kyc_entry_implemented_pending_visual_review |
| KYC-010 | Submitted-state presentation and message | kyc_receipt_implemented_pending_visual_review |
| KYC-011 | Verification progress timeline | kyc_receipt_implemented_pending_visual_review |
| KYC-012 | Return action after submission | kyc_receipt_implemented_pending_visual_review |
| KYC-013 | Bank verification versus cardholder completion | legacy_handoff_implemented_pending_visual_native_live_review |
| KYC-014 | Unspecified error, review and unavailable states | legacy_handoff_implemented_pending_visual_native_live_review |
| KYC-015 | Reference BVN example length | kyc_entry_implemented_pending_visual_review |
| KYC-016 | Repeated submission progress panels | kyc_receipt_implemented_pending_visual_review |
| KYC-017 | NIN privacy copy wording | kyc_entry_implemented_pending_visual_review |
| KYC-018 | KYC initiation can outlive its entry owner | unified_banking_details_implemented_pending_visual_native_live_review |
| KYC-019 | Settings verification entry is missing and Profile copy suggests unsupported NIN banking | kyc_entry_implemented_pending_visual_review |
| KYC-020 | Incomplete customer data is inferred as a fresh banking setup | legacy_handoff_implemented_pending_visual_native_live_review |
| KYC-021 | Readiness and caller continuation outlive their original owner | unified_banking_details_implemented_pending_visual_native_live_review |
| KYC-022 | Duplicate banking form and incomplete profile prefilling | unified_banking_details_implemented_pending_visual_native_live_review |

Legacy wallet/card ownership is now covered by controlled delayed-reply,session/lifecycle/navigation and recovery-key checks. Physical Android/iOS,native hosted-browser and live-provider validation remain unverified.

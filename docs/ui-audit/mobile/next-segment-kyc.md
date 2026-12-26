# KYC remediation register

**Current:** [Submission receipt/timeline review](segments/15-kyc-submission/review.html),implemented awaiting visual review.

**Earlier:** [Entry/cards and Settings/Profile navigation](segments/14-kyc-entry/review.html).

**Approved journey:** existing banking verification. Active BVN,explanatory NIN,required legal details and explicit Flutterwave consent. No NIN collection or new provider contract.

**Next proposed:** [Legacy Banking & activity handoff ownership](next-fix-kyc-legacy-handoff.md),not started.

20 KYC findings tracked. Original observations remain unchanged;implementation progress is separate.

| ID | Area | Progress |
|---|---|---|
| KYC-001 | KYC entry route and screen hierarchy | kyc_entry_implemented_pending_visual_review |
| KYC-002 | Form presentation and dismissal | kyc_entry_implemented_pending_visual_review |
| KYC-003 | Missing NIN input | kyc_entry_implemented_pending_visual_review |
| KYC-004 | Additional required data and scrolling | kyc_entry_implemented_pending_visual_review |
| KYC-005 | Identifier cards, icons and explanatory copy | kyc_entry_implemented_pending_visual_review |
| KYC-006 | Input styling | kyc_entry_implemented_pending_visual_review |
| KYC-007 | BVN visibility | kyc_entry_implemented_pending_visual_review |
| KYC-008 | Primary action copy, position and dimensions | kyc_entry_implemented_pending_visual_review |
| KYC-009 | Hosted provider consent and account creation scope | kyc_entry_implemented_pending_visual_review |
| KYC-010 | Submitted-state presentation and message | kyc_receipt_implemented_pending_visual_review |
| KYC-011 | Verification progress timeline | kyc_receipt_implemented_pending_visual_review |
| KYC-012 | Return action after submission | kyc_receipt_implemented_pending_visual_review |
| KYC-013 | Bank verification versus cardholder completion | kyc_entry_receipt_implemented_legacy_followup_pending |
| KYC-014 | Unspecified error, review and unavailable states | kyc_entry_receipt_implemented_legacy_followup_pending |
| KYC-015 | Reference BVN example length | kyc_entry_implemented_pending_visual_review |
| KYC-016 | Repeated submission progress panels | kyc_receipt_implemented_pending_visual_review |
| KYC-017 | NIN privacy copy wording | kyc_entry_implemented_pending_visual_review |
| KYC-018 | KYC initiation can outlive its entry owner | kyc_entry_implemented_pending_visual_review |
| KYC-019 | Settings verification entry is missing and Profile copy suggests unsupported NIN banking | kyc_entry_implemented_pending_visual_review |
| KYC-020 | Incomplete customer data is inferred as a fresh banking setup | kyc_receipt_implemented_pending_visual_review |

KYC-018 is mitigated on the new KYC route;legacy Banking & activity/wallet/card callers remain the next ownership follow-up. Native hosted-browser,physical Android/iOS and live-provider validation remain unverified.

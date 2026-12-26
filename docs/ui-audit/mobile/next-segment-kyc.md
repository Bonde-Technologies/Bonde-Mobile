# KYC remediation register

**Current:** [Entry/cards and navigation review](segments/14-kyc-entry/review.html), implemented awaiting visual review.

**Approved flow:** existing banking verification. Active BVN card,explanatory NIN card,then required legal details and consent. No NIN collection or new provider contract.

**Next proposed:** [Submission receipt and status timeline](next-fix-kyc-submission.md), not started.

19 KYC findings tracked. Original observations remain unchanged;progress below is separate.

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
| KYC-010 | Submitted-state presentation and message | pending_submission_receipt_part |
| KYC-011 | Verification progress timeline | pending_submission_receipt_part |
| KYC-012 | Return action after submission | pending_submission_receipt_part |
| KYC-013 | Bank verification versus cardholder completion | kyc_entry_implemented_receipt_pending |
| KYC-014 | Unspecified error, review and unavailable states | kyc_entry_implemented_receipt_pending |
| KYC-015 | Reference BVN example length | kyc_entry_implemented_pending_visual_review |
| KYC-016 | Repeated submission progress panels | pending_submission_receipt_part |
| KYC-017 | NIN privacy copy wording | kyc_entry_implemented_pending_visual_review |
| KYC-018 | KYC initiation can outlive its entry owner | kyc_entry_implemented_pending_visual_review |
| KYC-019 | Settings verification entry is missing and Profile copy suggests unsupported NIN banking | kyc_entry_implemented_pending_visual_review |

Legacy Banking & activity still uses its existing form. KYC-018 is mitigated on the new KYC route;the legacy form/callers remain an explicit separate ownership follow-up. Physical/native hosted consent and live validation remain unverified.

# Login & Signup — implementation review

Status: implemented, awaiting user visual review. Login is email-only by explicit user instruction. Terms and Privacy open the public website.

[Before/after and all responsive captures](segments/02-login-signup/review.html) · [Verification details](segments/02-login-signup/review.json)

| ID | Gap addressed | Progress |
|---|---|---|
| AUTH-001 | Logo width | implemented_pending_visual_review |
| AUTH-002 | Form vertical placement | implemented_pending_visual_review |
| AUTH-003 | Horizontal margins | implemented_pending_visual_review |
| AUTH-004 | Input height | implemented_pending_visual_review |
| AUTH-005 | CTA height and radius | implemented_pending_visual_review |
| AUTH-006 | Heading size | implemented_pending_visual_review |
| AUTH-007 | Input and button text size | implemented_pending_visual_review |
| AUTH-008 | Subtitle size and color | implemented_pending_visual_review |
| AUTH-009 | Disabled CTA color | implemented_pending_visual_review |
| AUTH-010 | Password visibility icon | implemented_pending_visual_review |
| AUTH-011 | Warm glow distribution | implemented_pending_visual_review |
| AUTH-012 | Identifier support | resolved_by_user_decision_email_only |
| AUTH-013 | Legal document access | implemented_pending_visual_review |
| AUTH-014 | Consent font inheritance | implemented_pending_visual_review |
| AUTH-015 | Repeated Signup keyboard submission | implemented_pending_visual_review |
| AUTH-016 | Missing or malformed registration token leaves Signup stuck | implemented_pending_visual_review |

The 14 original records remain unchanged in the master audit; current implementation progress is stored separately. Two additional Signup flow gaps are tracked as AUTH-015 and AUTH-016. Mocked tests verify trimmed identifiers, required consent, duplicate keyboard submission prevention, missing-token retry, MFA, verification and navigation paths. No real account was submitted.

Website destinations: [Terms](https://www.usebonde.com/terms) and [Privacy](https://www.usebonde.com/privacy). Link taps do not accept consent. Failed launch produces a retry message.

Responsive coverage includes320–600px portrait widths, two landscape layouts, notch/home insets,150%/200% text and an open keyboard. iOS runtime and physical devices remain unverified. Legal link underlines and larger touch areas are intentional usability additions.

Forgot Password is next, after visual review of this segment.

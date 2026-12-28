# Email and Phone Verification — implementation review

Status: implemented, awaiting visual review. Scope: email code empty/filled/unavailable-token states, phone entry and six-digit SMS code states. Work stays on feat/mobile-figma-ui-remediation.

[Before/after gallery](segments/04-email-phone-verification/review.html) · [Exact checks and limitations](segments/04-email-phone-verification/review.json)

| ID | Gap addressed | Implementation / decision |
|---|---|---|
| VFY-001 | Header icon size | 54x54px email/phone header asset boxes; icon/header starts at 144px on reference-height views. Short screens/keyboards use compact top spacing. |
| VFY-002 | Heading typography | 30px Geist700 white headings; readable scaled text wraps instead of shrinking. |
| VFY-003 | Supporting text size | 14px explicit Geist,18px line height and#C8C8C9 supporting copy, with bold white recipient text. |
| VFY-004 | Shared input/CTA sizing and style | 357.6px reference-width fields/actions,56px pill controls,16px labels/inputs, active#FF5500 and disabled#732200. Wide views cap the form; narrow views keep padding. |
| VFY-005 | OTP geometry | Four painted64x64px email cells,12px gaps,16px corners and24px Geist700 digits; white5.49% fill and orange1.5px populated/focus borders. |
| VFY-006 | Phone code length and corresponding copy | Phone verification keeps the backend-required six SMS digits, with matching copy. Figma shows four; no server code-length requirement was weakened. |
| VFY-007 | Heading wording and wrapping | Phone entry heading is Verify Your Phone, matching the reference wording and normal single-line layout. |
| VFY-008 | Heading wording | Phone OTP heading is Verify Your Phone instead of Enter Code. |
| VFY-009 | Accepted phone-number format | Explicit international numbers remain required. Formatting separators are accepted and normalized; +country-code guidance is visible. Reference local-number example is not advertised without a country selector. |
| VFY-010 | Additional Skip path | Existing optional Skip/System Back-to-dashboard behavior remains. It does not set a verification/skip flag or make the number verified; pending phone submission blocks this action. The 44px Skip target respects top/right notch insets, including landscape at200% text. |
| VFY-011 | Resend countdown location | No misleading resend countdown is shown on entry before an SMS was requested. Actual OTP steps have confirmed, retryable resend deadlines. |
| VFY-012 | Active Verify shown with incomplete code | Verify remains disabled for partial codes: all 4 email or 6 SMS digits are required. Bright partial-code reference states are treated as inconsistent static states. |
| VFY-013 | Explicit Geist inheritance in OTP text | Email/phone recipient spans and counters explicitly use Geist; Android native pairs compare actual platform typography. iOS runtime remains pending. |
| VFY-014 | Masked-phone display formatting | Phone display groups the existing first4/last2 masking with spaces, preserving the true international identifier. Invalid recipients use a generic label rather than exposing an unvalidated value. |
| VFY-015 | Enabled Verify without a usable verification token | Email Verify requires a usable token as well as a full code. Startup requests are deferred until listeners attach; failed/malformed preparation disables inputs/Verify and offers immediate Send code retry. Resend invalidates the stale token before requesting its replacement. |
| VFY-016 | Six-box row shape | Six default SMS cells are approximately52.93px squares at 390px width, with8px gaps and16px corners. The row retains64px reference rhythm; cells grow vertically for large text to prevent clipping. |
| VFY-017 | Background glow | Original-alpha supplied two-bloom artwork over#141313, fixed behind the keyboard-resizing Scaffold. |
| VFY-018 | Unconfirmed verification replies and outdated test contract | Both handlers require verified:true before profile refresh or success. Tests cover false/unconfirmed replies; fixtures now match the documented backend contract. |
| VFY-019 | Resend races, failed-send cooldown and elapsed background time | Resend and Verify cannot overlap; a deadline starts only on confirmed resend success, failures allow immediate retry, stale digits clear on success, and resume reconciles time. Phone resend emits AuthPhoneCodeSent. |
| VFY-020 | Full pasted/autofilled codes truncated | Complete 4/6-digit codes replace the whole code from any cell; partial pastes continue from the selected cell. Digits-only filtering, auto-advance, focus-back on clear and OneTimeCode autofill are retained. |
| VFY-021 | Spent email code reused after automatic sign-in/MFA failure | Consume in-memory pending credentials once. Failures/cancelled MFA after verified email resume at Login, keeping the existing MFA challenge and registration phone handoff. Matching is account-scoped; exits clear pending credentials. |
| VFY-022 | Recipient correction and safe verification exits | Change phone number/System Back return to the editable actual recipient. Email Back returns signed-out users to Login; authenticated email exit explicitly signs out instead of bypassing its gate. Pending initial code preparation can be cancelled; active submit/handoff remains guarded. |
| VFY-023 | Formatted international phone input rejected | Normalize spacing, parentheses, periods and hyphens, then validate the existing explicit international-number contract. Explain the +country-code requirement; do not infer a country or advertise unsupported local-number input. |
| VFY-024 | Invalid recipient deep links and editable pending input | Email recipients obey the API 254-character limit and email validation; phone recipients are normalized/validated before sending or verifying. Invalid-route controls disable with a correction path; in-flight input is locked. |
| VFY-025 | Foreground verification could strand a stale session after profile refresh failure | Foreground email/phone confirmation explicitly requires failClosed:true profile refresh. Unconfirmed profile hydration releases the session to sign-in rather than trusting stale flags; tests verify this contract and all existing routing gates. |

Original 17 findings remain historical evidence. Eight additional reliability findings were added. Four email/six SMS digits, a usable email token, MFA and session verification gates remain required. The existing optional phone Skip path remains unverified; it does not mark a phone verified. No real account, email/SMS or verification operation was performed.

Next: [Biometrics detailed gap/fix/check review](next-segment-biometrics.md). Review it before any next-segment implementation.

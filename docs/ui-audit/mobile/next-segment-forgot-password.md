# Forgot Password — implementation review

Status: implemented, awaiting visual review. All three steps are covered: email request, code entry and new password. Work is saved on feat/mobile-figma-ui-remediation.

[Before/after and responsive gallery](segments/03-forgot-password/review.html) · [Exact checks and limitations](segments/03-forgot-password/review.json)

| ID | Gap addressed | Implementation / decision |
|---|---|---|
| FGP-001 | Recovery identifier and supporting copy | Email-only recovery retained to match the email-only ForgotPasswordDto and current API. Phone recovery is not advertised. This is contract alignment; the user explicitly selected email-only Login earlier, but did not separately request SMS recovery. |
| FGP-002 | Logo scale | 130px logo, fixed reference top144px on tall screens; top safe area counted once. |
| FGP-003 | Heading typography | 30px Geist700, white#FFFFFF. |
| FGP-004 | Supporting text sizing and tone | 14px Geist,18px line height; request#C8C8C9 and new password#8E8E93 remain distinct. Subtitle width capped at316px. |
| FGP-005 | Field width, height, and text size | 357.6px reference content width with16.2px effective side margins;56px fields and16px input text. Narrow widths remain padded; wide widths cap the form. |
| FGP-006 | Primary CTA shape, size, text, and disabled color | 56px pill CTA with28px radius,16px text, active#FF5500 and disabled#732200. |
| FGP-007 | Overall vertical placement | Reference logo/header/form geometry restored. Short screens, keyboards and enlarged text intentionally compact the top gap and allow scrolling. |
| FGP-008 | Space between new-password fields | 32px between new-password fields and32px before Change Password. |
| FGP-009 | OTP box geometry and digits | Painted OTP containers 64x64px,16px radius,12px gaps and24px Geist700 digits. Container geometry verified in a dedicated test; height grows with large text. |
| FGP-010 | OTP box fill | OTP fill is white14/255, matching5.49% opacity over the two-bloom background. |
| FGP-011 | New-password supporting copy | Reference appears to repeat the earlier send-code copy. Correct step-specific password instruction is retained: Choose a new password with at least 8 characters. |
| FGP-012 | Verify enabled with partial OTP | Verify remains disabled for partial codes. All four digits are required by the backend; the bright three-digit Figma state is treated as an inconsistent reference state. |
| FGP-013 | Password visibility icon | Reuses the reviewed 20px linear password-visibility vector and accessible Show/Hide password labels. |
| FGP-014 | OTP subtitle and countdown font inheritance | OTP recipient and resend counter explicitly use Geist. Android native before/after compares actual platform text; iOS runtime remains pending. |
| FGP-015 | Background glow distribution | Supplied two-bloom asset rendered at its original alpha over#141313, fixed behind the keyboard-resizing Scaffold. |
| FGP-016 | Duplicate requests and mutable pending form | Busy guards cover keyboard and buttons; request/password/OTP fields lock during pending operations. Tests assert one request and a retryable failure. |
| FGP-017 | Resend failure, concurrency and elapsed background time | Resend and Verify share a busy guard. The cooldown starts only on confirmed resend success, failures can retry immediately, successful resend clears stale digits, and resume reconciles the wall-clock deadline. |
| FGP-018 | Pasted and autofilled reset codes truncated | Full four-digit codes populate all cells from any cell; partial paste continues from the selected cell. Digits-only input, auto-advance and focus-back on clear remain supported. |
| FGP-019 | Recovery back and restart paths | Change email preserves the recipient on the request form. Request a new code restarts recovery. System Back explicitly returns request/password to Login and OTP to the request form. |
| FGP-020 | Unconfirmed send response and malformed reset ticket | Request requires the documented status:sent acknowledgement, with uniform account-neutral feedback. Missing/non-string/blank reset tickets produce retryable errors before navigation; empty tickets cannot submit a new password. |
| FGP-021 | Recovery input lengths differ from API contract | Recovery enforces the254-character email maximum and8–128 Unicode scalar password characters, matching the API length contract, preserves the submitted password and retains confirmation matching. |
| FGP-022 | Reset ticket decoded twice by the production route | The builder forwards the already-decoded parameter unchanged. A production-router test covers an opaque ticket with percent escapes, plus and slash characters. |

The original 15 records remain historical evidence. Seven new functional records were added; current progress is stored separately in the master audit. Email recovery, four-digit verification and server-issued reset tickets remain required. No real password was changed.

Intentional reference corrections: email-only API-aligned recovery, correct password-step copy and disabled Verify for partial codes. Change email and Request a new code links provide safe recovery paths. Native Android and real-font widget evidence are available; iOS runtime and physical devices remain pending.

Next is Email/Phone Verification, after review of these images.

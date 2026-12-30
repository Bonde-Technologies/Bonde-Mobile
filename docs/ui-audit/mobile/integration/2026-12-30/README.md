# Signup recovery, AI allowance and Back navigation

Date: 30 December 2026. Branch: `chore/bonde-deployment-setup`.

| Area | Before | After |
| --- | --- | --- |
| Missing passcode | A stale unlock route could remain visible even after the server confirmed no PIN existed. | Routes into Create/Confirm; an unknown answer is never treated as an existing PIN. |
| Failed status hydration | A fresh login could remain authenticated with no resolved PIN status. | Retries, then clears the unresolved session; malformed payloads are errors rather than guessed states. |
| Welcome AI credits | Provisioning completed before the credit ledger was created; billing/chat initialized it later. | Backend verification/invite provisioning grants the existing one-time 10-credit allowance atomically. Retry and concurrency checks preserve spent balances. |
| Credit availability UI | Missing balance fields could be shown as exhausted credits. | Missing, negative, fractional or non-numeric availability is retryable/unavailable; confirmed welcome credits enable chat. |
| System Back | Root tab navigation could exit because indexed tab switches did not add Navigator pages. | Pop dialogs/details first, unwind visited tabs, return cold links to safe parents, then confirm exit at the root. Android is told Flutter handles root Back. |

History stays in memory and contains bounded tab paths only. Account/lock changes clear it; no analytics or personal data collection is introduced. Existing screen PopScopes continue to handle sensitive flow cancellation.

Verification runs: 121 router/session/status tests passed (two existing skips); 128 passcode/auth/verification tests passed; 26 credit/chat tests passed; 10 final dispatcher tests passed; the real indexed-shell navigation test passed. Root exit confirmation is covered at 320×568, 390×844 and 600×960 with 200% text. No Figma layout, splash, signup form or marketing website styling was changed.

The cross-project backend checklist is `Bonde-Backend/docs/verification-signup-recovery-2026-12-30.md`. Backend validation includes 1,047 unit tests, 5 focused database regressions and an unchanged migration/schema comparison. Broader combined backend runs were terminated before completion; they are not claimed as passed. Final Flutter analysis reports no issues. These are automated local tests, not a claim of native-device acceptance or a diagnosis of an unidentified user's historical account.

Not merged/deployed. Mobile signing, store distribution and provider acceptance remain deferred.

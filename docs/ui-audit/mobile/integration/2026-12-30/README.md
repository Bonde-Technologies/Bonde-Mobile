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

The cross-project backend checklist is `Bonde-Backend/docs/verification-signup-recovery-2026-12-30.md`. Backend validation now includes the complete CI gate: 1,047 unit tests, all 365 integration tests across 35 files, production build and unchanged migration/schema comparison. This supersedes the earlier terminated local combined runs. Final Flutter analysis reports no issues. These are automated local tests, not a claim of native-device acceptance or a diagnosis of an unidentified user's historical account.

Backend is merged and deployed on staging/main with healthy database/Redis and matching queue ownership. The complete [Mobile CI run 52723194109](https://github.com/Bonde-Technologies/Bonde-Mobile/actions/runs/52723194109) passed, including the dev debug APK build. Staging and then main were fast-forwarded to its exact checked commit `7a8545219c9fc6342cfee2f767cc11b4d83858b4` on Bonde-Technologies. Mobile production signing, store distribution and provider acceptance remain deferred.

The complete Mobile test job passed 2,177 tests with two existing skips, plus three QA-isolation checks; analysis reports no issues. Its first CI attempt exposed an outdated 2FA login test fixture returning a profile for the passcode-status endpoint. The fixture now returns the actual boolean API contract and asserts authenticated session/PIN status; the corrected focused login/session/status run passed 44 tests with the same two existing skips. No runtime validation was weakened.

Final audit evidence remains on the existing work branch; the checked application release commit is unchanged. Backend main is `92ac7412ce8b94873bd5e873999b8c9c02b863a8`, staging is `c649589ea5bcf6868b7f9ce1dee8731220ff37d3`. Both public APIs are healthy and their queue generations match the published deployments. Main retains the approved sandbox configuration. No pappycoder publication or Mobile production distribution was performed.

## Approved pricing follow-up

The user approved Premium at NGN 2,000 per month with 20 credits, or NGN 24,000 annually with 20 credits released each month. Extra packs are NGN 1,000/10, NGN 2,000/20 and NGN 3,000/30; new NGN card creation costs NGN 500. The one-time welcome allowance remains 10. These are Backend catalog/configuration changes; the app already renders the API values. Current-offer fixtures, checkout/receipt assertions and the responsive pack/plan tests now use the new values. Historical references are retained.

The first mobile verification pass exposed an obsolete test route (`pack-10` rather than `starter-10`); it was corrected. The final billing, hosted-checkout recovery and integration run passed 45 tests. Other plan/pack/card cases passed in the preceding run, including the 320×568 accessibility layout. See `Bonde-Backend/docs/verification-pricing-2026-12-30.md` for cross-project verification and release status. No new APK was required for catalog pricing, and the previous APK artifact is unchanged. Production signing and store distribution remain deferred.

The final Backend pricing gate [52734003189](https://github.com/Bonde-Technologies/Bonde-Backend/actions/runs/52734003189) passed all required checks, including 1,054 unit and 372 integration tests. Pricing is now merged through staging to main and deployed on both Backend environments. Backend release commit: `f6dd1f3c0dc6b1823c6fe88ceaf42a24cc3b85fb`; Mobile staging/main: `761abf87409c75a904e765de5a1ced21db5afeb2`. Both APIs are healthy and their release/queue identities match. The exact deployed pricing source matches the approved prices and passing CI HTTP contracts; no signed-in live checkout was performed. The existing staging APK reads these server values after the billing screens refresh. Main remains sandbox, and Mobile signing/store distribution remain deferred. Final audit-only evidence stays on the work branches.

Both automatic Backend post-push full CI gates passed on the deployed pricing commit: staging `52739304219` and main `52739677031`. Mobile production signing and store distribution remain deferred.

## Production-target debug APK — 31 December 2026

The user supplied a corrected live Flutterwave V3 secret; read-only authentication returned HTTP 200 and only the Production secret record was synced. Staging and unrelated settings are unchanged. The Backend has not been redeployed because live/sandbox financial-data isolation remains unresolved within the shared Supabase project.

A new prod-flavor **debug** APK was built from Mobile main `761abf87409c75a904e765de5a1ced21db5afeb2`: package `com.bonde`, version code `20261231`, API `https://api.usebonde.com/api`. Artifact: `outputs/android-production-debug-2026-12-31/bonde-production-debug-2026-12-31.apk`; SHA-256 `d15e4bf12c011e35972049c1d247d21b1549faf8b5f7713ca1e9749d776715a8`. Package metadata, Android Debug signature, compiled production host/flavor, public-only bundled env and all three Android architectures were verified. App-lock overrides are absent. The original env and work branch were restored.

This is a production-URL test artifact, not a live-payment activation or store release. No device acceptance or live checkout was performed. Production signing and store distribution remain deferred. See the Backend production activation audit and workspace build evidence for the remaining isolation blocker.

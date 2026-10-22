# Mobile flow wiring audit — 22 October 2026

Scope: the Bonde mobile app and the backend APIs it consumes. AI generation,
voice/agent execution, money movement, provider-issued card payment operations,
and checkout integrations are excluded. Existing payment and AI behavior was not
replaced with mock success paths.

## Flow review

| Flow | Wiring reviewed and fixes |
| --- | --- |
| Registration, email verification, password recovery | Existing API calls, OTP/ticket handoffs, validation and session gates reviewed. Resend errors now reach the UI. Onboarding Skip opens login. |
| Login and two-factor verification | Added the missing authenticator/recovery-code prompt and `/auth/login/mfa` call. No session is persisted until the second factor succeeds. Expired/rejected single-use challenges require a fresh sign-in. |
| Session restore, refresh and logout | Public auth requests omit an old account bearer and never trigger refresh. Concurrent expired requests reuse refreshed tokens. Temporary refresh/replay failures preserve a valid session. Logout during refresh cannot restore old tokens. Late profile responses cannot overwrite another login. |
| Phone verification and passcode | Profile save, OTP send/verify, passcode setup/unlock/change, device-local biometric confirmation and inactivity gates reviewed with the auth/profile tests. |
| Biometrics | Fixed Android FragmentActivity/AppCompat setup and added the iOS Face ID permission description. Enrollment now sends complete owner/install metadata to an idempotent backend endpoint; rejected enrollment cannot silently enable the local setting. Local-auth records contain no invented public key and never authorize server operations. |
| Profile, avatar and email | Owner-scoped profile saves, signed avatar upload then profile-path save, bounded upload timeouts, confirmed email sync and session refresh reviewed. Storage uploads use a separate client without the account bearer. |
| Preferences and sessions | Theme, visibility, supported date/time display, local push settings and auto-lock application reviewed. Existing server device-session revocation endpoints are connected. Cached feed state is cleared on sign-out. |
| Support | Existing request/list/detail flows now include user replies. The API validates trimmed replies, checks ownership, rejects resolved tickets and writes under a transaction/row lock. |
| Identity verification | Added database-backed API tests with a stub identity provider. A failed BVN result stays on the form rather than displaying success; confirmed results show completed verification. Existing policy is unchanged: BVN is verified, NIN is collected as a keyed digest, not independently verified. |
| Card management | List/search/filter, detail, local-card lifecycle, credentials ownership, rule editing and history reviewed. Creation now commits card, selected rule and allowlists atomically. Late search/pagination responses cannot replace a newer feed. |
| Wallet and transaction reads | Balance/history, analytics categorization, monthly budget and transaction detail/receipt paths reviewed through existing suites. Management changes refresh retained transaction/home screens. Payment-provider integrations remain excluded. |
| Notifications | Corrected push platform enums to `ANDROID`/`IOS`. Token registration/rotation/logout is guarded against pending-start races. Feed taps resolve supported deep links, failed read updates roll back, and stale filtered responses are ignored. |
| Navigation and historical activity | Replaced the central action placeholder with registered quick-action destinations. Existing home/profile return paths refresh data. Removed a redundant historical-chat timestamp write that overwrote the database trigger's exact message time; AI response generation is unchanged. |

## Validation

- Full Flutter regression suite: 1,047 tests pass, including the added upload/navigation checks.
- `flutter analyze --no-pub`: no issues.
- Android development APK: `flutter build apk --debug --flavor dev --no-pub` succeeds.
- Backend: 712 unit tests pass; formatting, lint, build and Prisma validation pass.
- Included backend database integration coverage: 207 tests across 17 suites,
  plus 3 identity-contract tests. All 210 pass against temporary local PostgreSQL
  and Redis, using test doubles for external providers.
- The unfiltered `pnpm check` was run. Its integration stage also includes
  funding and issued-card payment suites with failures outside this task's scope.
  These two suites were excluded from the successful scoped integration run;
  their implementation was not weakened to make the audit pass.

## Deployment and verification limits

Deploy the backend migration
`20261022000100_local_biometric_enrollment` before deploying the updated API/app.
It adds the generic `DEVICE` biometric modality and permits a null public key
for OS-local enrollment metadata. Existing public-key enrollment remains valid.
The card creation extension and support reply endpoint require the updated
backend to be deployed with the mobile app.

The database migrations were applied only to the isolated local test database.
No production database was migrated or application deployed. Automated tests
verify API contracts, persistence and error handling, not live delivery through
Supabase/email/SMS/KYC/FCM or biometric sensor behavior. The iOS permission file
was validated, but an iPhone/Xcode runtime check is still required. The Android
APK build verifies native compilation; a physical-device smoke test remains.

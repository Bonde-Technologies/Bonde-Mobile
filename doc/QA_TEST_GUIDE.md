# Bonde Mobile — Manual QA Test Guide

> **App:** Bonde (`com.bonde`) — dark-themed AI-powered fintech wallet
> **Platforms:** Android + iOS
> **Backend:** Bonde-Backend (NestJS, base path `/api`, default port `3001`)
> **Document owner:** QA / Engineering
> **Status:** Living document — update as flows change

This guide is written so a tester can walk through the app **press by press**, tell
the difference between a pass and a fail, and record bugs and improvement ideas
against each individual flow. It covers **positive testing** (happy paths) and
**negative testing** (invalid input, errors, offline, edge cases) and states what
should appear on each screen.

---

## 1. How to use this guide

### 1.1 Before you start

1. Read **Section 2 (Environment setup)** and get the app talking to a running backend.
2. Read **Section 3 (Cross-cutting checks)** once — some checks repeat across flows.
3. Work through **Section 4 (Feature flows)** in order. Each flow is self-contained.
4. In every flow, run the **Positive cases** first, then the **Negative cases**.
5. Fill in the flow's **Bug Report**, **Pass / Fail** and **Improvement** blocks as you go.
6. At the end, copy anything still open into **Section 6 (Consolidated logs)** if useful.

### 1.2 Status legend

| Symbol | Meaning |
|--------|---------|
| ⬜ | Not run |
| 🔄 | In progress |
| ✅ | Pass |
| ❌ | Fail |
| ⚠️ | Blocked (could not complete — say why) |
| ➖ | N/A for this build |

### 1.3 Severity levels (use when logging bugs)

| Severity | Definition |
|----------|------------|
| **Blocker** | Prevents testing or crashes the app / cannot proceed at all |
| **Critical** | Core flow broken (cannot sign up, log in, pay, verify) or data loss |
| **Major** | Feature partially works, wrong behaviour, but a workaround exists |
| **Minor** | Cosmetic/UX issue, wrong copy, spacing, non-blocking |
| **Cosmetic** | Polish only, no functional impact |

### 1.4 What "expected" means

When a step says *"Expected:"* it is the correct current behaviour. If what you
see differs, log it. Where the guide says **"Known limitation"**, that behaviour
is intentional/known for this build — do **not** log it as a new bug, but you may
still propose an improvement.

---

## 2. Test environment setup

### 2.1 Backend (local)

Run from `Bonde-Backend/`.

| Step | Command | Notes |
|------|---------|-------|
| Install deps | `pnpm install` | Node 22+, pnpm 11+ |
| Configure env | `cp .env.example .env` | Fill required keys (see below) |
| Start Redis | `docker compose up -d redis` | Required for throttling + queues |
| (Optional) Postgres | `docker compose up -d postgres` | Only needed for e2e/tests; port `5433` |
| Run API | `pnpm start:dev` | Serves `http://localhost:3001`, watch mode |

- Health check: `GET http://localhost:3001/api/health`
- Swagger UI (non-production): `http://localhost:3001/api/docs`
- OpenAPI JSON: `http://localhost:3001/api/docs-json`

**Required env values to boot** (Joi fails fast at startup if missing):
`SUPABASE_URL`, `SUPABASE_ANON_KEY`, `SUPABASE_SERVICE_ROLE_KEY`,
`AUTH_TOKEN_SECRET` (≥32 chars), `DATABASE_URL`, `DIRECT_URL`,
`RESEND_API_KEY`, `TERMII_API_KEY`, `CARD_ENCRYPTION_KEY` (64 hex chars),
`SAFE_HAVEN_CLIENT_ID`, `SAFE_HAVEN_ISSUER`, `SAFE_HAVEN_PRIVATE_KEY`, `SAFE_HAVEN_BASE_URL`, `SAFE_HAVEN_BANK_CODE` and `FINANCE_TREASURY_ACCOUNT_NUMBER`.

For KYC (BVN) testing you also need: `DOJAH_APP_ID`, `DOJAH_SECRET_KEY`
(and optionally `KYC_HASH_SECRET`). **Without `DOJAH_*`, verification returns 503.**

### 2.2 Mobile app

Run from `Bonde-Mobile/`.

```bash
flutter pub get
flutter run --flavor dev
```

| Target | How the app reaches the backend |
|--------|--------------------------------|
| **Android emulator** | `dev` flavor targets `http://10.0.2.2:3001/api` (host loopback alias) — works out of the box |
| **Physical Android device** | Run `adb reverse tcp:3001 tcp:3001` after every reconnect/reboot, **or** set `bonde.devApiUrl` in `android/local.properties` to your host LAN IP and rebuild |
| **iOS simulator** | `dev` flavor uses `http://10.0.2.2` on Android only; on iOS point the dev URL at `http://localhost:3001/api` (requires a rebuild) |
| **Hosted/staging API** | Build with the `prod` flavor (`flutter run --flavor prod` → `https://api.usebonde.com/api`) or override the dev URL to a deployed host |

The API host is a **compile-time** value (Android `BuildConfig`), so changing it
requires a **full rebuild**, not a hot reload.

### 2.3 Test accounts & data

**There is no seed script, no demo account, and no demo OTP in the backend.**

- Create accounts through the app: **Sign Up → verify email → set passcode**.
- **How to get the email OTP:** OTPs are 4 digits, valid 5 minutes, single-use, and
  are **never returned by the API**. In a `development` backend, if the email
  provider (Resend) is unreachable, the full email **including the OTP is printed to
  the API console/log**:
  `[dev-fallback] Resend unreachable (…); logged instead of sent. To: <addr> — <subject>`.
  Watch the `pnpm start:dev` console (or `.bonde-api.log` if started via `bonde.sh`).
  With valid Resend creds the OTP arrives by email instead.
- **Admin/superuser helper:** `Bonde-Backend/bonde.sh` option **6** creates a
  pre-confirmed account (no OTP) for local admin testing.
- Prepare a small set of reusable inputs:
  - Valid email you control (able to receive mail or read logs): `qa+01@example.com`
  - Strong password: `Passw0rd!` (≥8 chars)
  - Full name: `Ada Test`
  - E.164 phone: `+2348012345678`
  - 11-digit BVN/NIN candidates (see the KYC flow for what passes)

### 2.4 Rate limits & caveats a tester must know

- **Global throttle:** ~100 requests/min per IP. **Strict throttle:** **5 requests/min
  then a 5-minute lockout** on `auth/*`, `otp/send`, `otp/verify`, `kyc/verify`,
  `wallet/withdrawals` and passcode routes. Retrying in a tight loop will produce
  `429 Too Many Requests`. Wait out the window, or restart Redis
  (`docker compose restart redis`) to clear counters.
- **Passcode lockout:** after 5 wrong passcode attempts the account locks for 15 minutes.
- **KYC provider:** only the **BVN** is checked (Dojah); the **NIN is stored but
  never verified**. `ninVerified` always stays `false`; `identityVerified` mirrors the BVN.
- **Money** is always serialized as fixed 2-decimal strings (e.g. `"2500.00"`).
- **Placeholder screens exist** (see Section 5): Wallet, Cards, Transactions,
  Transaction Detail, Fund Wallet, Create Card, Chat. Tapping through to them is
  expected to show a stub, not a bug.

---

## 3. Cross-cutting checks

Run these against at least one screen in each section; repeat where relevant.

| ID | Check | Steps | Expected |
|----|-------|-------|----------|
| X-01 | Dark theme consistency | Open several screens | Dark background; brand orange `#FF4B00` on primary buttons/active states; no white flashes |
| X-02 | Keyboard dismissal | Focus a text field, tap empty background | Keyboard hides |
| X-03 | Back behaviour | Press system back on secondary screens | Returns to the previous screen; no blank/looping screen |
| X-04 | Loading state | Open a data screen on a slow connection | Skeleton/spinner shows first, then content |
| X-05 | Empty state | Open a screen with no data | Friendly empty copy (not an error) |
| X-06 | Error state | Stop the backend, open a data screen | Error message + a **Try again** affordance |
| X-07 | Offline | Disable device network, submit a form | `No internet connection. Please try again.` (or similar); app does not crash |
| X-08 | Double-submit | Rapidly tap a submit button twice | Only one request; button disables/spins after the first tap |
| X-09 | Long input / overflow | Type very long text; use small phone + tablet sizing | No RenderFlex overflow; text ellipsizes |
| X-10 | Snackbar delivery | Trigger any success/error snackbar | Appears at bottom, ~3s, readable, does not stack endlessly |

---

## 4. Feature flows

Each flow uses this template:

- **Purpose / Route / Preconditions / Test data**
- **Positive cases** — numbered, press by press
- **Negative cases** — numbered, press by press
- **Bug Report** — blank table
- **Pass / Fail** — blank row
- **Improvements** — blank table

> Replace the example row in every table when you fill it in, or leave the table
> empty and add rows.

---

### FLOW 1 — Splash & Onboarding

- **Route(s):** `/` (splash) → `/onboarding`
- **Preconditions:** App installed and launched cold (signed out).
- **Test data:** none.

**Positive cases**

| # | Steps | Expected |
|---|-------|----------|
| 1.1 | Launch the app | Splash appears: logo, tagline `AI-POWERED WALLET`, a bottom handle bar; animations play over ~2.5s |
| 1.2 | Wait for splash | Auto-navigates to Onboarding (no tap needed) |
| 1.3 | Read slide 1 | Title `Your AI Wallet` + description; illustration; 3 dots with first active |
| 1.4 | Tap **Next** | Slides to slide 2 `Spend your way` (swipe also works) |
| 1.5 | Tap **Next** | Slides to slide 3 `You're In Control` |
| 1.6 | On slide 3, tap **Sign Up** | Goes to the **Login** screen (see Known limitation) |
| 1.7 | Return to onboarding, tap **Skip** | Goes to **Login** |
| 1.8 | Swipe back to slide 1 | Back chevron is hidden on slide 1 (only appears from slide 2) |

**Negative cases**

| # | Steps | Expected |
|---|-------|----------|
| 1.9 | On slide 2/3, press system back | Returns to previous slide, does not exit app |
| 1.10 | From onboarding footer, tap **Login** | Goes to **Login** screen |
| 1.11 | Rapidly tap **Next** on slide 3 | Does not double-navigate/duplicate screens |

**Known limitation:** the slide-3 button labelled **`Sign Up`** navigates to `/login`
(not `/register`), as do `Skip` and `Login`. It is a labelling/routing mismatch.

**Bug Report**

| Bug ID | Severity | Device/OS/Build | Steps to reproduce | Expected | Actual | Evidence | Status |
|--------|----------|-----------------|--------------------|----------|--------|----------|--------|
| | | | | | | | |

**Pass / Fail:** ⬜ Pass / ❌ Fail / ⚠️ Blocked — Notes: ______________________

**Improvements**

| # | Suggestion | Rationale | Priority |
|---|-----------|-----------|----------|
| | | | |

---

### FLOW 2 — Sign Up (registration) → Email OTP

- **Route(s):** `/register` → `/verify-email?email=&token=`
- **Preconditions:** Backend running; you can read OTP from email or API console.
- **Test data:** a fresh, unused email; `Passw0rd!`; `Ada Test`.

**Positive cases**

| # | Steps | Expected |
|---|-------|----------|
| 2.1 | Open Sign Up | Title `Sign Up`, subtitle `Let's Create your account`; fields Name, Email, Password |
| 2.2 | Type a valid Name | No error |
| 2.3 | Enter a valid Email | No error |
| 2.4 | Tap the password field, then the eye icon | Text reveals/hides; icon toggles |
| 2.5 | Enter `Passw0rd!` (≥8) | No error |
| 2.6 | Tick the terms checkbox | Inline terms error disappears |
| 2.7 | Tap **Sign Up** | Button spins; info toast `Verification OTP sent to your email`; navigates to **Verify Your Email** |
| 2.8 | On verify screen, read body | `We sent a 4-digit verification code to` + your email in bold |
| 2.9 | Enter the 4-digit OTP (one digit per box) | Auto-advances across boxes |
| 2.10 | Tap **Verify** | Toast `Email verified`; then the app continues onboarding (passcode/phone) |

**Negative cases**

| # | Steps | Expected |
|---|-------|----------|
| 2.11 | Submit with empty Name | Inline `Name is required` |
| 2.12 | Enter `abc` as email | Inline `Enter a valid email` |
| 2.13 | Password of 7 chars | `Password must be at least 8 characters` |
| 2.14 | Leave terms unchecked and fill all fields | Inline `Please accept the terms to continue`; button disabled |
| 2.15 | Register an already-registered email | Error snackbar `Email already registered` (or server message) |
| 2.16 | On Verify screen, enter a wrong 4-digit code | Error snackbar `Invalid verification code`; stays on screen |
| 2.17 | Wait for `Resend code in 0:59` to reach `0:00`, tap **Resend code** | Toast `OTP resent`; countdown restarts at `0:59` |
| 2.18 | Tap **Verify** with fewer than 4 digits | Button disabled; nothing submitted |

**Known limitation:** the footer reads `Already an account? ` (grammar). Terms and
Privacy text is not tappable.

**Bug Report**

| Bug ID | Severity | Device/OS/Build | Steps to reproduce | Expected | Actual | Evidence | Status |
|--------|----------|-----------------|--------------------|----------|--------|----------|--------|
| | | | | | | | |

**Pass / Fail:** ⬜ Pass / ❌ Fail / ⚠️ Blocked — Notes: ______________________

**Improvements**

| # | Suggestion | Rationale | Priority |
|---|-----------|-----------|----------|
| | | | |

---

### FLOW 3 — Login

- **Route:** `/login`
- **Preconditions:** An existing, verified account (Flow 2 completes it).
- **Test data:** the account email + password from Flow 2.

**Positive cases**

| # | Steps | Expected |
|---|-------|----------|
| 3.1 | Open Login | Logo; title `Welcome Back`; subtitle `Sign in to manage your AI finance agents`; Email + Password fields; `Forgot Password?`; primary `Login`; footer `Don't have an account? Sign Up` |
| 3.2 | Enter valid email + password, tap **Login** | Button shows spinner; on success lands on the shell (Home `/app/home`) |
| 3.3 | Tap the password eye icon | Password toggles visibility |
| 3.4 | On the password field press keyboard "done" | Submits the form (same as Login) |
| 3.5 | Tap footer **Sign Up** | Goes to `/register` |

**Negative cases**

| # | Steps | Expected |
|---|-------|----------|
| 3.6 | Submit with empty email | `Email is required` |
| 3.7 | Enter `abc` as email | `Enter a valid email` |
| 3.8 | Enter empty password | `Password is required` |
| 3.9 | Wrong password (valid email/password format) | Error snackbar with server message, e.g. `Invalid email or password` |
| 3.10 | Log in with an account whose email is not verified | Redirects to `/verify-email?email=…` (403 path); screen auto-sends a fresh OTP and shows `OTP resent` |
| 3.11 | (If applicable) account with 2FA enabled | Snackbar: 2FA is not supported — `This account has two-factor authentication enabled…` |
| 3.12 | Stop backend, tap Login | `No internet connection. Please try again.` or server error; app does not crash |
| 3.13 | Tap Login twice quickly | Only one request; second tap ignored while submitting |

**Bug Report**

| Bug ID | Severity | Device/OS/Build | Steps to reproduce | Expected | Actual | Evidence | Status |
|--------|----------|-----------------|--------------------|----------|--------|----------|--------|
| | | | | | | | |

**Pass / Fail:** ⬜ Pass / ❌ Fail / ⚠️ Blocked — Notes: ______________________

**Improvements**

| # | Suggestion | Rationale | Priority |
|---|-----------|-----------|----------|
| | | | |

---

### FLOW 4 — Forgot Password → Reset OTP → Set New Password

- **Route(s):** `/forgot-password` → `/verify-reset-otp/:email` → `/reset-password/:token`
- **Preconditions:** A verified account that can receive email/read logs.
- **Test data:** the account email; a new password `NewPassw0rd!`.

**Positive cases**

| # | Steps | Expected |
|---|-------|----------|
| 4.1 | Tap **Forgot Password?** on Login | Screen title `Reset Password`; subtitle `Enter your registered email. We will send you a code to reset your password.`; Email field; **Send Code**; footer `Back to Login` |
| 4.2 | Enter the account email, tap **Send Code** | Toast `Reset OTP sent`; navigates to `Enter Code` screen with the email shown |
| 4.3 | Enter the 4-digit reset code, tap **Verify** | Navigates to **Set New Password** |
| 4.4 | Enter the new password twice, tap **Change Password** | Toast `Password reset. Please sign in.`; returns to **Login** |
| 4.5 | Log in with the new password | Succeeds |
| 4.6 | On the reset OTP screen, wait for the countdown then tap **Resend code** | Toast `Reset OTP sent`; timer restarts |

**Negative cases**

| # | Steps | Expected |
|---|-------|----------|
| 4.7 | Empty email on Send Code | `Email is required` |
| 4.8 | Invalid email format | `Enter a valid email` |
| 4.9 | Unknown email | Screen still proceeds to the code screen but no code arrives (anti-enumeration) — backend still returns success |
| 4.10 | Wrong reset code | Snackbar `Invalid verification code`; stays on screen |
| 4.11 | In Set New Password, type <8 chars | `Password must be at least 8 characters` |
| 4.12 | Mismatched confirm password | `Passwords do not match` (caught locally, no request sent) |
| 4.13 | Reuse an old/expired reset link | Snackbar `Invalid or expired token`; stays on screen |
| 4.14 | Submit empty new password | `Password is required` |

**Bug Report**

| Bug ID | Severity | Device/OS/Build | Steps to reproduce | Expected | Actual | Evidence | Status |
|--------|----------|-----------------|--------------------|----------|--------|----------|--------|
| | | | | | | | |

**Pass / Fail:** ⬜ Pass / ❌ Fail / ⚠️ Blocked — Notes: ______________________

**Improvements**

| # | Suggestion | Rationale | Priority |
|---|-----------|-----------|----------|
| | | | |

---

### FLOW 5 — Passcode Setup (create + confirm)

- **Route:** `/passcode-setup` (required onboarding step; not optional)
- **Preconditions:** Signed in, passcode not yet set.
- **Test data:** passcode `1234`; mismatch attempt `1234` vs `5678`.

**Positive cases**

| # | Steps | Expected |
|---|-------|----------|
| 5.1 | When prompted, view screen | Step 1 title `Create Passcode`, subtitle `Choose a 4-digit passcode to secure your account`; 4 input boxes |
| 5.2 | Type `1234` | Boxes fill; auto-advances |
| 5.3 | Tap **Continue** | Moves to Step 2 `Confirm Passcode`, subtitle `Re-enter your 4-digit passcode` |
| 5.4 | Type `1234` again, tap **Confirm Passcode** | Success sheet: `You're All Set` with body about protecting the account and a **Continue** button |
| 5.5 | Tap **Continue** (or the X) on the sheet | Proceeds (to biometrics enrollment if offered, otherwise Home) |
| 5.6 | On Step 2, tap the back arrow | Returns to Step 1 and clears the entered digits |

**Negative cases**

| # | Steps | Expected |
|---|-------|----------|
| 5.7 | On Step 1, enter fewer than 4 digits | **Continue** stays disabled |
| 5.8 | On Step 2, enter a different code (`5678`) | Subtitle turns red for ~0.6s and fields clear; you are asked to confirm again (no dedicated "mismatch" message — Known limitation) |
| 5.9 | Kill the app mid-setup, relaunch | Returns to passcode setup (step still owed) |
| 5.10 | Force a server error on save (stop backend) | Error snackbar; stays on screen |

**Known limitation:** passcode mismatch has **no explicit error string** — only the subtitle briefly turns red.

**Bug Report**

| Bug ID | Severity | Device/OS/Build | Steps to reproduce | Expected | Actual | Evidence | Status |
|--------|----------|-----------------|--------------------|----------|--------|----------|--------|
| | | | | | | | |

**Pass / Fail:** ⬜ Pass / ❌ Fail / ⚠️ Blocked — Notes: ______________________

**Improvements**

| # | Suggestion | Rationale | Priority |
|---|-----------|-----------|----------|
| | | | |

---

### FLOW 6 — Enter Passcode (unlock gate)

- **Route:** `/enter-passcode`
- **Preconditions:** Passcode set; session being restored (cold start) so unlock is required.
- **Test data:** correct passcode `1234`; wrong `0000`.

**Positive cases**

| # | Steps | Expected |
|---|-------|----------|
| 6.1 | Relaunch the app with a stored session | Unlock screen appears **before** the dashboard |
| 6.2 | Type the correct passcode | Advances to Home (a success animation plays first) |
| 6.3 | If biometrics enrolled, tap the biometric scan key | Device biometric prompt; on success unlocks to Home |

**Negative cases**

| # | Steps | Expected |
|---|-------|----------|
| 6.4 | Type a wrong passcode | Error indication (boxes flash red) + error message; re-prompts |
| 6.5 | Enter 5 wrong passcodes | Lockout message (server-enforced, ~15 minutes) |
| 6.6 | Cancel the biometric prompt | Returns to passcode entry |
| 6.7 | Press back | Does not bypass the lock |

**Bug Report**

| Bug ID | Severity | Device/OS/Build | Steps to reproduce | Expected | Actual | Evidence | Status |
|--------|----------|-----------------|--------------------|----------|--------|----------|--------|
| | | | | | | | |

**Pass / Fail:** ⬜ Pass / ❌ Fail / ⚠️ Blocked — Notes: ______________________

**Improvements**

| # | Suggestion | Rationale | Priority |
|---|-----------|-----------|----------|
| | | | |

---

### FLOW 7 — Biometrics Enrollment (Face + Fingerprint)

- **Route(s):** `/biometrics` → `/face-recognition` or `/fingerprint-scan`
- **Preconditions:** Device supports biometrics; reached after passcode setup (if offered).
- **Test data:** none.

**Positive cases**

| # | Steps | Expected |
|---|-------|----------|
| 7.1 | View biometrics option screen | Title `Biometrics`; **Face ID** and **Fingerprint** options; a primary continue button; a **Skip** / **Not now** option |
| 7.2 | Choose Fingerprint, tap the continue button | Opens the fingerprint scanning screen |
| 7.3 | Complete the device fingerprint prompt | Success result sheet (e.g. `Biometrics enabled`) |
| 7.4 | Alternatively choose Face ID and complete the prompt | Success sheet for Face ID |
| 7.5 | Choose **Skip / Not now** | Continues to Home without enrolling |
| 7.6 | After successful enrollment, reopen the unlock screen | Biometric unlock is offered |

**Negative cases**

| # | Steps | Expected |
|---|-------|----------|
| 7.7 | Fail/cancel the biometric prompt | Failure bottom sheet (e.g. `Biometrics failed`) with retry/dismiss |
| 7.8 | On a device with no enrolled biometrics | A clear failure/sheet is shown; app does not crash |
| 7.9 | Dismiss the failure sheet | Returns to the enrollment screen; can retry |

**Bug Report**

| Bug ID | Severity | Device/OS/Build | Steps to reproduce | Expected | Actual | Evidence | Status |
|--------|----------|-----------------|--------------------|----------|--------|----------|--------|
| | | | | | | | |

**Pass / Fail:** ⬜ Pass / ❌ Fail / ⚠️ Blocked — Notes: ______________________

**Improvements**

| # | Suggestion | Rationale | Priority |
|---|-----------|-----------|----------|
| | | | |

---

### FLOW 8 — Phone Verification + Phone OTP

- **Route(s):** `/phone-verification` → `/phone-otp?phone=`
- **Preconditions:** Signed in; phone not verified (banner visible on Home).
- **Test data:** `+2348012345678`; the SMS OTP.

**Positive cases**

| # | Steps | Expected |
|---|-------|----------|
| 8.1 | On Home tap the phone banner, or reach it after registration | Screen title `Verify Your Phone Number`; subtitle mentions a 4-digit code via SMS; phone field; **Send Code**; **Skip** top-right |
| 8.2 | Enter `+2348012345678`, tap **Send Code** | Hands off to `Enter Code` showing the number (masked); OTP sent via SMS |
| 8.3 | Enter the correct 4-digit code, tap **Verify** | Returns to Home; the phone banner no longer appears |
| 8.4 | On the OTP screen, wait then tap **Resend code** | Toast `OTP resent`; timer restarts |

**Negative cases**

| # | Steps | Expected |
|---|-------|----------|
| 8.5 | Enter a local number like `08012345678` | `Enter a valid international phone number, e.g. +2348012345678` |
| 8.6 | Empty phone | `Phone number is required` |
| 8.7 | Wrong OTP | Snackbar `Invalid verification code`; stays on screen |
| 8.8 | Tap **Skip** on the phone screen | Goes to Home with phone still unverified (banner remains) |
| 8.9 | On the OTP screen press system back / back | Returns to Home (phone unverified) |
| 8.10 | Enter an already-used phone number | Server error snackbar (e.g. conflict) |

**Bug Report**

| Bug ID | Severity | Device/OS/Build | Steps to reproduce | Expected | Actual | Evidence | Status |
|--------|----------|-----------------|--------------------|----------|--------|----------|--------|
| | | | | | | | |

**Pass / Fail:** ⬜ Pass / ❌ Fail / ⚠️ Blocked — Notes: ______________________

**Improvements**

| # | Suggestion | Rationale | Priority |
|---|-----------|-----------|----------|
| | | | |

---

### FLOW 9 — KYC (BVN + NIN identity verification)

- **Route:** `/app/kyc` (reached from the Home KYC banner)
- **Preconditions:** Signed in; identity not verified (`identityVerified` false); backend has `DOJAH_*` configured for a real check.
- **Test data:** 11-digit BVN/NIN (e.g. `22345678901`); invalid short value `123`.

**Positive cases**

| # | Steps | Expected |
|---|-------|----------|
| 9.1 | On Home tap the KYC banner (`Verify your identity` / `Verify your BVN to unlock more`) | KYC screen opens |
| 9.2 | View screen | Back tile top-left; heading `Your BVN & NIN Details`; intro line; two cards: **BVN** and **NIN**, each with an icon, explanation, a label (`BVN number` / `NIN number`) and a field (`Enter BVN number` / `Enter NIN number`); **Continue** button |
| 9.3 | Enter a valid 11-digit BVN and 11-digit NIN | Fields accept digits only |
| 9.4 | Tap **Continue** | Button shows loading; on success a bottom sheet appears |
| 9.5 | Read the sheet | Title `Document submitted`; subtitle about review (up to 24 hours); timeline: `ID details received` (done), `BVN details received` (done), `Reviewing your information` with an `In progress` chip; **Back to home** button; close (X) tile |
| 9.6 | Tap **Back to home** | Sheet closes and returns to Home; KYC banner updates after refresh for a verified BVN |
| 9.7 | Tap the close (X) on the sheet | Sheet closes; you stay on the KYC form |

**Negative cases**

| # | Steps | Expected |
|---|-------|----------|
| 9.8 | Tap **Continue** with empty fields | `Enter your BVN` / `Enter your NIN` under the fields; no request sent |
| 9.9 | Enter fewer than 11 digits | `BVN must be 11 digits` / `NIN must be 11 digits` |
| 9.10 | Submit a BVN the provider rejects | Red inline error box with the provider message (e.g. `BVN not found`); **no** submitted sheet; typed values retained; **Continue** re-enabled |
| 9.11 | Tap **Continue** twice quickly | Only one request; fields/button disabled while submitting |
| 9.12 | Open KYC for an already-verified BVN | `You are verified` view: `BVN — Verified` (green), `NIN — On file`, and a **Back to home** button |
| 9.13 | With `DOJAH_*` unset, submit valid input | Request fails with 503 → inline error (not a crash) |

**Known limitation:** the submitted-sheet timeline is **static** — it always shows
"received"/"in progress" regardless of the real BVN result, and there is no
"failed" variant. NIN is stored but never verified.

**Bug Report**

| Bug ID | Severity | Device/OS/Build | Steps to reproduce | Expected | Actual | Evidence | Status |
|--------|----------|-----------------|--------------------|----------|--------|----------|--------|
| | | | | | | | |

**API reference for this flow**

- `GET /api/kyc` → `{ status, bvnVerified, ninVerified, identityVerified, bvnVerifiedAt, ninVerifiedAt }`
- `POST /api/kyc/verify` body `{ "bvn": "11 digits", "nin": "11 digits" }` → same status shape
- Verify is strictly throttled (5/min)

**Bug Report**

| Bug ID | Severity | Device/OS/Build | Steps to reproduce | Expected | Actual | Evidence | Status |
|--------|----------|-----------------|--------------------|----------|--------|----------|--------|
| | | | | | | | |

**Pass / Fail:** ⬜ Pass / ❌ Fail / ⚠️ Blocked — Notes: ______________________

**Improvements**

| # | Suggestion | Rationale | Priority |
|---|-----------|-----------|----------|
| | | | |

---

### FLOW 10 — Home Dashboard

- **Route:** `/app/home`
- **Preconditions:** Signed in.
- **Test data:** ideally a wallet balance, some transactions, a card with a limit.

**Positive cases**

| # | Steps | Expected |
|---|-------|----------|
| 10.1 | Open Home | Top bar (avatar + greeting); `Total Balance` card with the amount (e.g. `₦1,250.00`) and an eye toggle; quick actions; Bonde Insight; `Recent transaction` list with **View all** |
| 10.2 | Tap the eye icon | Balance blurs/obscures; tap again reveals it |
| 10.3 | Tap **Fund Wallet** | Opens a placeholder `Fund Wallet` screen |
| 10.4 | Tap **Create Card** | Placeholder `Create Card` |
| 10.5 | Tap **Approvals** | Opens the Approval Center (Flow 12) |
| 10.6 | Tap **Activity** | Switches to the Transactions tab (placeholder) |
| 10.7 | Tap **View all** on Recent transaction | Goes to Transactions (placeholder) |
| 10.8 | Tap a transaction row | Opens Transaction Detail (placeholder) |
| 10.9 | Tap the bell (top-right) with notifications permission granted | Opens Notifications |
| 10.10 | Pull down to refresh | Refreshes; data stays visible (no full-screen blank) |
| 10.11 | Tap the bell when permission is not granted | Notification permission pre-prompt opens (Flow 11b) |

**Negative cases**

| # | Steps | Expected |
|---|-------|----------|
| 10.12 | Backend down; open Home | Full error state `Could not load your home feed.` with **Try again** (only when all sources fail on first load) |
| 10.13 | Wallet returns 404 | Balance shows `₦0.00` (treated as empty, not an error) |
| 10.14 | No transactions | Empty state `No transactions yet` / `Your recent activity will appear here.` |
| 10.15 | Pull-to-refresh while offline | Existing data remains; no crash (**Known limitation:** refresh failures are silent — no error snackbar) |
| 10.16 | Type in the Bonde composer and send | Snackbar `The Bonde assistant is coming soon.`; field clears; the `+` and mic buttons do nothing (Known limitation) |

**Known limitations:** Fund Wallet / Create Card / Activity / View all / transaction
detail are placeholders; refresh failures are silent; the composer assistant is not built.

**Bug Report**

| Bug ID | Severity | Device/OS/Build | Steps to reproduce | Expected | Actual | Evidence | Status |
|--------|----------|-----------------|--------------------|----------|--------|----------|--------|
| | | | | | | | |

**Pass / Fail:** ⬜ Pass / ❌ Fail / ⚠️ Blocked — Notes: ______________________

**Improvements**

| # | Suggestion | Rationale | Priority |
|---|-----------|-----------|----------|
| | | | |

---

### FLOW 10b — Home banners (independent)

- **Preconditions:** An account with one or more of: email unverified, phone unverified, identity unverified.

| # | Steps | Expected |
|---|-------|----------|
| 10b.1 | Have only email unverified | Email banner: `Complete your verification` / `Unlock all features` / **Verify** |
| 10b.2 | Tap **Verify** on the email banner | Snackbar `Verification link sent to <email>`; button shows a spinner while sending |
| 10b.3 | Have phone unverified | Phone banner: `Complete phone verification` / `Unlock full features` / **Verify** → opens `Verify Your Phone Number` |
| 10b.4 | Have identity unverified | KYC banner: `Verify your identity` / `Verify your BVN to unlock more` / **Verify** → opens KYC |
| 10b.5 | Have all three unverified | **All three banners show simultaneously**, in order email → phone → KYC |

**Negative cases**

| # | Steps | Expected |
|---|-------|----------|
| 10b.6 | Tap email **Verify** while offline | Error snackbar; button re-enables |
| 10b.7 | Rapidly tap email **Verify** twice | Second tap blocked (button disabled while sending) |

**Known limitation:** the phone banner has dead `Skip`/`Cancel` callbacks that never render.

**Bug Report**

| Bug ID | Severity | Device/OS/Build | Steps to reproduce | Expected | Actual | Evidence | Status |
|--------|----------|-----------------|--------------------|----------|--------|----------|--------|
| | | | | | | | |

**Pass / Fail:** ⬜ Pass / ❌ Fail / ⚠️ Blocked — Notes: ______________________

**Improvements**

| # | Suggestion | Rationale | Priority |
|---|-----------|-----------|----------|
| | | | |

---

### FLOW 11 — Notifications

- **Route(s):** `/app/notifications`; permission pre-prompt `/notification-permission`
- **Preconditions:** Signed in; some notifications exist (they are created by backend activity — profile update, KYC attempt, approvals, etc.).

**Positive cases**

| # | Steps | Expected |
|---|-------|----------|
| 11.1 | Open Notifications | Title `Notifications`; tabs **All Notifications** and **Unread** with a count badge; list of cards |
| 11.2 | Observe unread items | Unread cards have a tinted background and a small orange dot |
| 11.3 | Tap an unread card | It is marked read (dot disappears) |
| 11.4 | Switch to **Unread** tab | Only unread items remain; if none, empty state |
| 11.5 | Pull to refresh | List refreshes; spinner during load |
| 11.6 | On an approval notification, tap **Approve** | Snackbar `Approval recorded.`; list reloads |
| 11.7 | On an approval notification, tap **Decline** | Snackbar `Approval declined.`; list reloads |
| 11.8 | Scroll to the bottom with many items | Loads more (infinite scroll) |

**Negative cases**

| # | Steps | Expected |
|---|-------|----------|
| 11.9 | Open with no notifications | Empty state `You're all caught up` / `New updates will show up here.` |
| 11.10 | Tap Approve/Decline while offline | Error snackbar with the server/network message |
| 11.11 | Backend error on load | Error state with **Try again** |
| 11.12 | Rapidly tap Approve then Decline on the same card | Only one acts at a time; both buttons of that card disable while in flight |

**Known limitations:** tapping a card only marks it read (no notification detail
screen); there is no "Mark all read" UI; unread count reflects loaded pages only.

**FLOW 11b — Notification permission pre-prompt** (reached when the bell is tapped with permission off)

| # | Steps | Expected |
|---|-------|----------|
| 11b.1 | View pre-prompt | Title `Stay in the loop`; bullets (Balance/transaction alerts, Spending alerts, Security updates); **Continue**; **Not Right Now**; top-right **Skip** |
| 11b.2 | Tap **Continue** and allow | Opens Notifications |
| 11b.3 | Tap **Continue** and deny | Warning snackbar `Notifications are off. Enable them in your device settings to hear from Bonde.`; opens Notifications |
| 11b.4 | Tap **Not Right Now** or **Skip** | Opens Notifications, no snackbar |

**Bug Report**

| Bug ID | Severity | Device/OS/Build | Steps to reproduce | Expected | Actual | Evidence | Status |
|--------|----------|-----------------|--------------------|----------|--------|----------|--------|
| | | | | | | | |

**Pass / Fail:** ⬜ Pass / ❌ Fail / ⚠️ Blocked — Notes: ______________________

**Improvements**

| # | Suggestion | Rationale | Priority |
|---|-----------|-----------|----------|
| | | | |

---

### FLOW 12 — Approvals

- **Route(s):** list `/app/approvals`; detail `/app/approvals/:id`
- **Preconditions:** Signed in; approval records exist (created by card/transaction activity or via API).

**Positive cases**

| # | Steps | Expected |
|---|-------|----------|
| 12.1 | Open Approval Center (Home → Approvals, or quick action) | Title `Approval Center`; tabs **All / Pending / Approved / Declined**; grouped list with date headers (`TODAY`, `YESTERDAY`, …) |
| 12.2 | Tap a pending approval card | Opens the detail screen with the correct title variant (`Purchase`/`Subscription`/`Renewal`/`Security Review`) |
| 12.3 | On detail, tap **Approve Request** | Snackbar `Approval recorded.`; status becomes `APPROVED` |
| 12.4 | Tap **Decline** on another | Snackbar `Approval declined.`; status becomes `DECLINED` |
| 12.5 | Tap **Modify**, edit the note, tap **Save** | Snackbar `Note updated.`; note persists |
| 12.6 | Switch tabs | Each tab filters server-side (Pending/Approved/Declined) |
| 12.7 | Pull to refresh / scroll | Refresh works; infinite scroll loads more |
| 12.8 | On a security-review item, use **Verify & Approve** | Biometric prompt then approval if it succeeds |

**Negative cases**

| # | Steps | Expected |
|---|-------|----------|
| 12.9 | No approvals | Empty state `No approvals yet` / `Approval requests from your cards will show up here.` |
| 12.10 | Approve while offline | Error snackbar; the optimistic change is reverted |
| 12.11 | Load error | Error state + **Try again**; detail load error + **Try again** |
| 12.12 | Save an empty note | Note is saved as empty (Known limitation — no validation) |
| 12.13 | Tap Approve twice quickly | Only one request; button spins; other buttons disabled |

**Known limitation:** on a failed decision, **two snackbars** can stack (generic +
raw API message). Detail decisions do not auto-refresh an already-loaded list.

**Bug Report**

| Bug ID | Severity | Device/OS/Build | Steps to reproduce | Expected | Actual | Evidence | Status |
|--------|----------|-----------------|--------------------|----------|--------|----------|--------|
| | | | | | | | |

**Pass / Fail:** ⬜ Pass / ❌ Fail / ⚠️ Blocked — Notes: ______________________

**Improvements**

| # | Suggestion | Rationale | Priority |
|---|-----------|-----------|----------|
| | | | |

---

### FLOW 13 — Settings & Sign Out

- **Route:** `/app/settings`
- **Preconditions:** Signed in.

**Positive cases**

| # | Steps | Expected |
|---|-------|----------|
| 13.1 | Open Settings | Title `Settings` |
| 13.2 | Tap **Sign out** | Signs out and returns to the Login flow |
| 13.3 | Sign in again | Session works; onboarding steps already completed are not repeated |

**Negative cases**

| # | Steps | Expected |
|---|-------|----------|
| 13.4 | Sign out offline | Session is still cleared locally (best-effort server revoke) |
| 13.5 | Tap Sign out twice | Handled gracefully; no crash |

**Bug Report**

| Bug ID | Severity | Device/OS/Build | Steps to reproduce | Expected | Actual | Evidence | Status |
|--------|----------|-----------------|--------------------|----------|--------|----------|--------|
| | | | | | | | |

**Pass / Fail:** ⬜ Pass / ❌ Fail / ⚠️ Blocked — Notes: ______________________

**Improvements**

| # | Suggestion | Rationale | Priority |
|---|-----------|-----------|----------|
| | | | |

---

## 5. Known limitations & placeholder screens

These are expected in the current build. Do not log them as new bugs (you may still propose improvements).

| Area | Current limitation |
|------|--------------------|
| Onboarding | Slide-3 **Sign Up** routes to Login, not Sign Up |
| Sign Up | Footer reads `Already an account?`; Terms/Privacy text is not tappable |
| Passcode | Mismatch shows only a red subtitle, no explicit message |
| Email OTP resend | Failures are swallowed (no error snackbar) |
| KYC | Submitted-sheet timeline is static; NIN never verified; KYC verify 503 without `DOJAH_*` |
| Home | Fund Wallet / Create Card / Activity / View all / transaction detail are placeholders; refresh failures are silent; composer assistant not built |
| Notifications | No detail screen; tap only marks read; no "Mark all read" UI; unread badge counts loaded pages only |
| Approvals | Possible double snackbar on failure; empty note can be saved; detail edit does not refresh the list |
| Placeholder screens | Wallet, Cards, Transactions, Transaction Detail, Fund Wallet, Create Card, Chat (see `app_router.dart`) |

---

## 6. Consolidated logs

### 6.1 Bug report log (all bugs)

| Bug ID | Flow | Severity | Device/OS/Build | Steps to reproduce | Expected | Actual | Evidence | Status |
|--------|------|----------|-----------------|--------------------|----------|--------|----------|--------|
| | | | | | | | | |

### 6.2 Test run summary (pass log)

| Flow | Screen(s) | Positive run | Negative run | Overall | Tester | Date | Notes |
|------|-----------|--------------|--------------|---------|--------|------|-------|
| 1 | Splash & Onboarding | ⬜ | ⬜ | ⬜ | | | |
| 2 | Sign Up + Email OTP | ⬜ | ⬜ | ⬜ | | | |
| 3 | Login | ⬜ | ⬜ | ⬜ | | | |
| 4 | Forgot/Reset Password | ⬜ | ⬜ | ⬜ | | | |
| 5 | Passcode Setup | ⬜ | ⬜ | ⬜ | | | |
| 6 | Enter Passcode | ⬜ | ⬜ | ⬜ | | | |
| 7 | Biometrics | ⬜ | ⬜ | ⬜ | | | |
| 8 | Phone Verification | ⬜ | ⬜ | ⬜ | | | |
| 9 | KYC | ⬜ | ⬜ | ⬜ | | | |
| 10 | Home | ⬜ | ⬜ | ⬜ | | | |
| 11 | Notifications | ⬜ | ⬜ | ⬜ | | | |
| 12 | Approvals | ⬜ | ⬜ | ⬜ | | | |
| 13 | Settings / Sign out | ⬜ | ⬜ | ⬜ | | | |

### 6.3 Improvement suggestions (all flows)

| # | Flow | Suggestion | Rationale | Priority |
|---|------|-----------|-----------|----------|
| | | | | |

---

*End of guide.*
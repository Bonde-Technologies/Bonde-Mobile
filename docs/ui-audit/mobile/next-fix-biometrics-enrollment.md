# Next fix: Biometrics enrollment consistency and recovery

Status: **proposed, not implemented**. Review the prompt/cancellation batch first. Continue on `feat/mobile-figma-ui-remediation`.

## Recorded gap: BIO-034

OS confirmation currently leads to two separate operations:

1. POST device metadata to `/biometric-devices/local` with `isActive: true` and `biometricType: DEVICE`.
2. Write the local secure-storage biometric-enabled preference.

If the report succeeds but the preference write fails, the server can show active metadata while local unlock remains disabled. Route disposal after the report can leave the same split. Network failures/timeouts can also leave an uncertain acknowledgement. Current error UI avoids a false success/Home handoff, but does not reconcile these states.

## Proposed reviewable changes

- Define the authoritative local unlock state and a recoverable enrollment transaction. No cancellation, unavailable result or failed OS authentication can enter this transaction.
- Persist enough non-biometric progress to recover an interrupted report/write sequence. Reuse the stable installation ID and DEVICE modality; never store/transmit biometric templates.
- Decide ordering and recovery for local-write failure, server rejection, timeouts with uncertain acknowledgement, offline retry, repeated setup and app termination. Any compensation must be safe to repeat and must not disable an unrelated confirmed enrollment.
- Reconcile incomplete progress on retry/startup/settings refresh. Make cancellation/recovery copy distinguish a new setup attempt from a previously enabled enrollment; preserve the prior confirmed preference. Show a clear recoverable failure until the required state is consistent; prevent duplicate reporting or overlapping commits.
- Preserve session/passcode authorization and the current saving guard. The latest prompt work cancels checking/authentication on exit/background; a commit already started still settles under the existing policy.

## Acceptance before moving on

- Exercise report success + local failure, report failure + unchanged local state, uncertain timeout, interruption after each operation, repeated/re-enrollment, offline recovery and concurrent retries using controlled failures.
- Verify actual OS success is required, no successful UI is shown early, and abandoned auth replies never begin a commit.
- Verify recovery/compensation uses the correct installation and does not weaken app-lock/passcode/session gates.
- Check saving/recovery/error/success UI at 320px, standard/notched, foldable and landscape widths with 150%/200% text. Show before/after and update the audit before the next part.

## Later verification and approval boundary

BIO-025 platform wording, iOS runtime and physical-device authentication remain separate. Genuine Android prompt timing/cancellation is also pending: automatic approval review rejected creating a dummy PIN/enrolling a virtual fingerprint in a disposable read-only emulator, citing the retained no-enrollment restriction. No credentials or enrollment were changed. That test setup requires explicit user approval; current evidence includes controlled service/channel tests, Android synthetic UI flows and read-only capability checks only.

No enrollment reconciliation or device-security mutation is included in the prompt/cancellation batch.

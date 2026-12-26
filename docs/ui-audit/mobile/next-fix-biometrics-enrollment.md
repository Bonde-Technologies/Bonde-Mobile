# Next fix: Biometrics enrollment consistency and recovery

Status: **implemented, awaiting visual review and live persistence verification**. [Current results](segments/10-biometrics-enrollment/review.html). Continue on `feat/mobile-figma-ui-remediation`. The original gap/scope below is retained for traceability.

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

## Later platform verification

Approved genuine Android OS timing/cancellation and virtual-fingerprint success are now verified; [results](segments/09-biometrics-prompt/native-os/review.html). Verification exposed/fixed BIO-039 (acknowledged stop with no original authentication callback). No enrollment-reconciliation changes are included. App enrollment effects remained mocked.

BIO-025 platform wording, iOS/Face ID runtime and physical-device authentication remain separate. The earlier automatic approval rejection was superseded by explicit user approval for the disposable emulator setup; no other device or account was authorized or used.

## Implementation policy

The local setting is authoritative for device access. A durable account/installation journal records report progress; it never grants authorization. Reporting still precedes a new local enable. An explicit retry requires fresh native success; acknowledged reporting is reused, while uncertain reporting is repeated as an upsert with the same device ID. Pending work is inspected/surfaced at startup/unlock, setup and Security rather than silently enabled. A commit already started continues after screen disposal under its original session lease. Logout/account/lock revokes the lease and clears or prevents new authorization; logout clears the journal. No automatic compensation deactivates a prior confirmed enrollment. Explicit disable writes local off before retryable inactive metadata sync. This is recoverable eventual consistency, not an atomic distributed transaction or exactly-once HTTP delivery.

Next proposed part: [Passcode Create/Confirm](next-fix-passcode-create-confirm.md), not started.

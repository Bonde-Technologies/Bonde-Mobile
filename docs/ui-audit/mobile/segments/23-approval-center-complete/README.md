# Approval Center complete segment review

Review the [full-screen before/after gallery](review.html),[all34 finding updates](changes.json),[verification and limits](review.json),and [next Notifications23 scope](../../next-segment-notifications.md).

The branch remains `feat/mobile-figma-ui-remediation`,with baseline `23faf27` and main unchanged at `3c33f75735a644d705025d977ffd6fc90c59d38a`. No push,merge or deployment.

The final gallery contains242 archived Flutter before images and319 current images across11 configurations. Feed/filter,all four compatible detail presentations,actual one-time authorization shape,verification controls,decided/error/loading/missing-data states,card-rules disclosure and failed/pending-decision recovery are included. Top and scrolled-to-actions views are separate scenes. After-only states are labelled as new verification coverage.

System bars and actual keyboards are omitted;safe areas,notches and keyboard insets are simulated. Original baseline overflows remain in `before/render-notes.log`. Current captures fail on render errors and missed taps. The14 archived sources preserve the baseline bodies with import relocation only. Run `python3 docs/ui-audit/mobile/segments/23-approval-center-complete/harness/verify_integrity.py` from the repository root to verify the archives,448 records,445 unchanged prior findings,image dimensions/hashes,current application source hashes and branch identity.

Approval permits one matching merchant retry for five minutes;it does not complete payment. Both decisions require server passcode proof. Already-decided preflight responses do not imply a new grant. Only successful financial operations can confirm the selected outcome. No live approval,payment,card-rule mutation or biometric financial proof occurred.

Contract exceptions remain explicit: no AI recommendation endpoint,specific fraud-risk factors,verified merchant branding,biometric-only proof or direct pending-request edit/Modify Budget endpoint. The supported Review card rules handoff uses the actual card ID and refreshes on return. Current server approvals are one-time card authorizations;recurring screenshots are compatibility fixtures. The API does not expose used-versus-unused retry state. Native/provider/full-shell and user visual validation remain pending.

Notifications has not started.

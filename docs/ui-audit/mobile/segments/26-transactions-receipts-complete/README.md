# Transactions and Receipts — complete segment

Branch:`feat/mobile-figma-ui-remediation`. Baseline:`f7b3fc1`.

Open `review.html` for full viewport before/after and the eleven-configuration gallery. `changes.json` records progress for all32 findings. `review.json` records source hashes,checks and remaining native/provider/wordmark-export limits. User visual approval remains pending.

Ten baseline files retain their original bodies with import relocation only under `harness/before`;`harness/baseline-sources.json` records original and relocated hashes. New ownership/feed components have no invented baseline. The final1298 screenshots comprise649 before and649 after. They use synthetic consistent transaction fixtures and bundled fonts. Detail/receipt destinations use an actual Navigator stack. Insets/notches,text scale and keyboard inset are simulated;OS bars,native keyboard and retained shell navigation are omitted. Baseline font fallback and original overflows are preserved evidence limits. `before/render-notes.log` includes attempts and is not a unique production-defect count.

The exact Figma wordmark is node1815-29791,78.79×24.48px,#FF4B00. Its dimensions are implemented. Copy as SVG produced no clipboard data through the browser connection;the existing brand bitmap remains until the vector can be exported. Standalone1852-41652 is reconciled as AI purchase progress,not a ledger detail. Real currency,fees,pending states and historical facts are preserved rather than copying contradictory samples. No live financial/account/provider mutation or actual native share was performed.

From repository root,with the existing Flutter SDK on PATH:

```sh
flutter test --no-pub test/features/transactions test/features/wallet test/core/router docs/ui-audit/mobile/segments/26-transactions-receipts-complete/harness/baseline_regressions_test.dart
flutter test --no-pub docs/ui-audit/mobile/segments/26-transactions-receipts-complete/harness/capture_before_test.dart
flutter test --no-pub docs/ui-audit/mobile/segments/26-transactions-receipts-complete/harness/capture_after_test.dart
flutter analyze --no-pub
flutter build apk --debug --flavor dev --no-pub
python3 docs/ui-audit/mobile/segments/26-transactions-receipts-complete/harness/build_review.py
python3 docs/ui-audit/mobile/segments/26-transactions-receipts-complete/harness/verify_integrity.py
```

The current capture harness treats rendering errors and missed taps as failures. Before/after captures write separate folders;do not run two jobs that write the same phase concurrently. Rebuild the gallery/manifests after capture completion. Integrity verifies all455 earlier canonical objects,458 total findings,32 progress notes,exact archived source bodies,current app source/image hashes,dimensions,branch and unchanged main.

Next:[Profile and Settings39](../../next-segment-profile-settings.md),not started. Native share/PDF destinations,cancellation,iPad anchoring,OS keyboards,full-shell/device behavior and live provider validation remain open checks. The development APK build is not device validation.

# Wallet complete segment

Baseline: `0477523`. Branch: `feat/mobile-figma-ui-remediation`.

Open `review.html` for full viewport comparisons and the eleven-configuration gallery;`changes.json` has progress for every Wallet finding. `review.json` records checks,source hashes and remaining limits. User visual approval,native full-shell checks and live provider settlement remain pending. No live financial/account action was performed.

The historical sources under `harness/before` retain exact baseline bodies with only import relocation. Nine original Wallet files are archived;the new ownership helper has no fabricated baseline version. `harness/baseline-sources.json` records both git-source and relocated-source hashes. `harness/verify_integrity.py` verifies original451 finding objects,all counts,archives,current source hashes,PNG hashes/dimensions,the same feature branch and unchanged main.

Captures use actual Flutter widgets and synthetic fixture data. Primary390 destination screenshots use a real Navigator stack;other configurations mount isolated root screens and omit destination back controls. Status/navigation bars and native keyboard are omitted;safe-area,notch,keyboard inset and text scaling are simulated. Retained app-shell navigation is outside this harness. Historical glyph fallback,render overflow and obscured category selection remain visible evidence limits. `before/render-notes.log` contains original render diagnostics across capture attempts;it is not a unique defect count. No screenshots are composited to invent a successful baseline interaction.

From repository root,with the installed Flutter SDK on PATH:

```sh
flutter test --no-pub test/features/wallet test/features/finance test/features/home test/features/cards test/features/approvals test/features/transactions test/core
flutter test --no-pub test/features/wallet/wallet_ownership_test.dart
flutter test --no-pub docs/ui-audit/mobile/segments/25-wallet-complete/harness/baseline_regressions_test.dart
flutter test --no-pub docs/ui-audit/mobile/segments/25-wallet-complete/harness/capture_before_test.dart
flutter test --no-pub docs/ui-audit/mobile/segments/25-wallet-complete/harness/capture_after_test.dart
flutter analyze --no-pub
flutter build apk --debug --flavor dev --no-pub
python3 docs/ui-audit/mobile/segments/25-wallet-complete/harness/build_review.py
python3 docs/ui-audit/mobile/segments/25-wallet-complete/harness/verify_integrity.py
```

The current harness fails on render errors and missed taps. Baseline capture logs retain original failures instead of treating the old renderer as a passing product. Rerunning captures overwrites generated images. Rebuild the gallery/manifests afterward. The development APK is a build artifact,not a device-validation result.

Next segment: `../../next-segment-transactions.md`. Transactions and Receipts remains not started until this segment is reviewed and the user proceeds.

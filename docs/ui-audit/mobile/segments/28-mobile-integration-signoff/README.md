# Mobile integration and sign-off review

Review `review.html` for the complete before/after inventory and `review.json` for current checks and limits. Baseline: `7e3a5c2`; branch: `feat/mobile-figma-ui-remediation`. Eight implementation fixes; public app/universal links remain INT-009. All 462 previous canonical finding objects remain exact; total 471.

## Navigation

Real indexed-shell tabs, detail pushes/Back, unavailable-route recovery, retained-tab account replacement and feature-hub modal ownership are covered. Before reproductions use archived router bodies with production package dependencies for shared types and unchanged feature pages.

## Session recovery

Read-only return paths survive restoration/hydration/unlock only within their originating existing session. Fresh login, expiry and owner/revision replacement discard them. Forms, credentials and payment consent are not retained. Tests cover request dispatch, bearer reads, 401 refresh/retry, delayed secure cleanup, logout unregister and ordered secure persistence. All requests are synthetic; no live endpoint or account mutation is used.

## Deep links

Internal/push routing and guarded destinations have regression evidence. Public HTTPS app links are open: mobile platform registration and website associations/release identities are absent. Native launch delivery is not inferred from internal route tests.

## Responsiveness

11 configurations ×18 full-screen states ×2 phases =396 PNG files. `checks/captures.log` records132 capture cases; `checks/capture-after-final.log` recaptures the66 current cases after retaining the original correct IME behavior. The prior root capped requested text at130%; current permits200%. Insets are simulated and native keyboard/system UI is omitted. The keyboard before/after pixels are unchanged: inspection confirmed Flutter already consumed the descendant IME inset, so the proposed resize change was removed. The test checks the actual inner scaffold height and zero descendant inset.

## Reproduction and checks

From repository root, use the configured Flutter SDK:

```sh
flutter test --reporter expanded --concurrency 8
flutter test test/core/network/session_epoch_test.dart test/core/network/api_processing_test.dart --reporter expanded
flutter test docs/ui-audit/mobile/segments/28-mobile-integration-signoff/harness/baseline_regressions_test.dart --reporter expanded
flutter test docs/ui-audit/mobile/segments/28-mobile-integration-signoff/harness/capture_before_test.dart docs/ui-audit/mobile/segments/28-mobile-integration-signoff/harness/capture_after_test.dart --reporter expanded
flutter analyze lib test/core/network/session_epoch_test.dart test/core/network/api_processing_test.dart test/core/router/mobile_integration_test.dart test/features/auth/logout_owner_test.dart test/core/storage/token_ordering_test.dart
flutter build apk --debug --flavor dev
python3 docs/ui-audit/mobile/segments/28-mobile-integration-signoff/harness/build_review.py
python3 docs/ui-audit/mobile/segments/28-mobile-integration-signoff/harness/verify_integrity.py
```

Captured logs retain their substantive output with trailing whitespace normalized. The final complete suite is `checks/full-suite-current.log`; it supersedes the earlier time-limited attempt in `checks/full-suite.log`. A second sweep (`checks/full-suite-final.log`) compiled during the keyboard assertion correction and was superseded; `checks/final-router.log` verifies the settled source. Three initial API-processing mock signature mismatches were corrected for the new Dio options argument; their isolated rerun and final network run are retained. Other early capture fixture failures are historical diagnostics; use the final combined/recapture logs and hashed manifest.

## Native evidence and remaining acceptance

Both synthetic native preview builds completed; the baseline preview installed in a fresh disposable read-only Android37 emulator. Launch retries did not reach a stable Flutter app screen. `native/launch-unverified.png` and runtime/activity logs record that limitation, not a native pass or a before/after image. The emulator was stopped. `harness/native_preview.dart` is a documentation-only entry point with fake DI, no Firebase bootstrap, no stored real credentials and no live writes. It is never imported by the production application. Its before root retains baseline root scaling but shares current production dependencies, so it is not a historical binary.

Physical Android/iOS, actual IME/rotation, push/permission/share delivery, authorized provider outcomes, public links, remaining frame identities and exact wordmark assets remain explicit acceptance gates. See `../../next-segment-mobile-release-gates.md`. No web implementation has started.

# Profile and Settings — complete segment

Baseline: `26c19ad`. Branch: `feat/mobile-figma-ui-remediation`. Date: 2026-12-27 (Africa/Lagos).

Open [review.html](review.html) for the full before/after gallery, Figma links, every finding note, contract exceptions and next-scope details. [review.json](review.json) records source/APK hashes and checks. [changes.json](changes.json) covers all43 Profile findings; all458 earlier canonical finding objects remain unchanged.

Validation:289 combined regressions; four archived baseline reproductions and19 new remediation checks are included in that count.561 baseline and561 current capture cases span11 configurations, producing1122 images per phase.66 affected visual recaptures overlap that inventory after the last UI refinement. Static analysis is clean and the Android development APK builds. Historical baseline diagnostics/fallback glyphs remain evidence limits, not passing original product UX.

The shared dropdown gains an optional selected text style; Profile address fields use it to retain the app font. Existing consumers keep their defaults and shared-widget compatibility tests pass. Address location fields stack on compact/large-text layouts. API billing values, supported methods and security requirements remain authoritative.

No live payment, subscription, support, identity, avatar, credential or account mutation was performed. Real native keyboards/permissions/WebView/share,physical devices,live providers and exact About wordmark remain explicit review gates. The next [mobile integration/sign-off scope](../../next-segment-mobile-signoff.md) is proposed only,not started.

Reproduce with Flutter tests in `harness/capture_before_test.dart`, `harness/capture_after_test.dart` and `harness/baseline_regressions_test.dart`. Rebuild this gallery with `python3 harness/build_review.py`; verify evidence with `python3 harness/verify_integrity.py` from this folder, or use their full repository paths from the repository root. The scripts locate the repository automatically.

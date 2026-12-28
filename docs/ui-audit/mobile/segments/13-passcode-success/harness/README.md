# Replay and evidence

Run from Bonde-Mobile with the installed Flutter SDK and existing dependencies:

```sh
flutter test --no-pub --dart-define=PHASE=before docs/ui-audit/mobile/segments/13-passcode-success/harness/captures_test.dart --reporter expanded
flutter test --no-pub --dart-define=PHASE=after docs/ui-audit/mobile/segments/13-passcode-success/harness/captures_test.dart --reporter expanded
flutter test --no-pub docs/ui-audit/mobile/segments/13-passcode-success/harness/baseline_repro_test.dart --reporter expanded
flutter test --no-pub test/features/passcode --reporter expanded
```

The capture harness uses archived8c3c13a setup/sheet sources with package import rewrites and local controlled providers. The unadapted snapshots are used for defect reproductions. Capture-only copies point to the historical shared result sheet; only its unspecified Continue font is normalized to Android Roboto, loaded from the installed Flutter SDK, so test Ahem rectangles are not mistaken for device behavior. Everything else uses the actual archived widget implementation. The AFTER branch uses production source directly. Geist,Inter and MaterialIcons are loaded from app/SDK assets. All screenshots come from Flutter RenderRepaintBoundary; contact sheets add labels to original PNGs only.

Each phase captures22 cases across11 viewport/safe-area/text-scale/keyboard configurations and two states. Each case has top/action scroll positions. Large-text action shots can scroll the badge/title above the viewport; the top image preserves the initial content. AFTER asserts Continue hit testing, pinned Close hit testing, and action above bottom safe/keyboard insets. A keyboard inset is simulated; no system keyboard or native status bar is represented.

The fixture creates one synthetic PIN through a local ApiClient override, never a network request. No real account,provider,native enrollment or financial operation occurs.

`build_review.py` copies passing logs from `/tmp/passcode-success-*.log`, makes contact sheets/gallery, hashes all PNGs/current source, and checks prior425 canonical findings against8c3c13a plus count/map/hash consistency. Its Android font path is specific to this workstation; adjust to the SDK location on another machine. Historical snapshots/capture helpers are excluded from production analysis by the existing analyzer configuration. Test suites overlap and are not additive.

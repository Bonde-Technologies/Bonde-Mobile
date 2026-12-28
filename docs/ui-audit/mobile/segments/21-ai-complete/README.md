# AI — complete segment review

Supported assisted scope is implemented on `feat/mobile-figma-ui-remediation`. User visual approval and native/live validation remain pending. Agent Cards has not started.

- [Full-screen before/after gallery](review.html)
- [Verification, source hashes and limitations](review.json)
- [All39 finding updates](changes.json)
- [Image dimensions and hashes](capture-manifest.json)
- [Next Agent Cards scope](../../next-segment-agent-cards.md)

`before/` renders19 import-relocated source files from commit88455aa, using actual bundled assets/fonts. `after/` renders the current Flutter widgets. All accounts,API responses,prices,orders,credits and permission outcomes are controlled fixtures. The gallery retains full-resolution source images;comparison sheets only place those screenshots alongside each other.

The eleven configurations cover320–600px portrait widths,568px/844px landscape,notched side insets,100–200% text,and a simulated300px keyboard inset. OS status/navigation bars and an actual native keyboard are omitted. Dynamic content requires scrolling at constrained sizes;the gallery includes initial,selected,modal and action views. After interaction captures make missed taps fatal and never suppress overflow errors. The before log records the reproduced legacy320px/200% overflow.

The user approved assisted merchant checkout and bundled Inter Medium. Automatic retail checkout,merchant linking,automatic card closure,generic retail outcome/receipt status,verified retail checkout URLs,history Completed/Draft status and absent fare/refund terms remain explicit integration/data exceptions. No purchase completion is inferred from approval. Provider bill outcomes use authoritative status.

Checks:1,082 broader regression checks;367 AI/capture acceptance checks;27 final recovery checks;clean Flutter analysis;Android dev debug build. Check runs overlap and are not a unique-test total. Native WebView,pickers,microphone permissions,screen readers,keyboard and live financial/provider behavior still need device validation.

Reproduce using the installed Flutter SDK and existing dependencies:

```sh
flutter test --no-pub docs/ui-audit/mobile/segments/21-ai-complete/harness/baseline_repro_test.dart
flutter test --no-pub test/features/chats
flutter test --no-pub docs/ui-audit/mobile/segments/21-ai-complete/harness/capture_before_test.dart docs/ui-audit/mobile/segments/21-ai-complete/harness/payment_before_test.dart docs/ui-audit/mobile/segments/21-ai-complete/harness/extras_before_test.dart
flutter test --no-pub docs/ui-audit/mobile/segments/21-ai-complete/harness/capture_after_test.dart docs/ui-audit/mobile/segments/21-ai-complete/harness/payment_after_test.dart docs/ui-audit/mobile/segments/21-ai-complete/harness/extras_after_test.dart
flutter analyze --no-pub
flutter build apk --debug --flavor dev --no-pub
python3 docs/ui-audit/mobile/segments/21-ai-complete/harness/build_review.py
python3 docs/ui-audit/mobile/segments/21-ai-complete/harness/verify_integrity.py
```

The capture harnesses are review fixtures,not production routes. Rerendering updates image hashes;refresh the manifest before comparing provenance. Historical segment folders and all438 earlier finding objects remain unchanged. AI-036–039 were appended,total442.

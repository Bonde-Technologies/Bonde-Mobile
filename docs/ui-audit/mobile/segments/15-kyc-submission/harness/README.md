# KYC receipt evidence and replay

Baseline:9f591a8. The archived KycEntryScreen uses package-import rewrites only. AFTER uses production receipt and entry code directly. Images are actual Flutter RenderRepaintBoundary output;contact sheets only place labels beside original PNGs.

Each phase has88 cases:11 screen/safe-area/text/keyboard configurations ×8 states(consent required,awaiting update,review,ready,consent lookup error,stale status,malformed status,accepted submission). Two top/action images per case give176 PNGs per phase,352 original PNGs total. Four labelled comparisons yield356 manifest entries. AFTER Close and Home are hit-testable,Home stays above safe/keyboard insets,and one timeline is rendered. Large text scrolls naturally while Close remains pinned. Unknown status has no receipt or editable BVN. Accepted-submission captures make one synthetic local fixture initiation;all other captures initiate nothing.

Geist,Inter,MaterialIcons and SDK Roboto are loaded. Representative safe areas/keyboard insets are simulated,not native status bars/keyboards. All profile/identifier/API/URL-launcher data are synthetic;no real server/provider call,consent,account creation or verification occurs.

Replay from Bonde-Mobile with existing dependencies:

```sh
flutter test --no-pub --dart-define=PHASE=before docs/ui-audit/mobile/segments/15-kyc-submission/harness/captures_test.dart --reporter expanded
flutter test --no-pub --dart-define=PHASE=after docs/ui-audit/mobile/segments/15-kyc-submission/harness/captures_test.dart --reporter expanded
flutter test --no-pub docs/ui-audit/mobile/segments/15-kyc-submission/harness/baseline_repro_test.dart --reporter expanded
flutter test --no-pub test/features/finance/kyc_entry_screen_test.dart test/features/finance/kyc_submission_sheet_test.dart --reporter expanded
flutter test --no-pub test/core/router/app_router_test.dart --plain-name 'confirmed KYC receipt from' --reporter expanded
```

The passing baseline reproduction intentionally demonstrates that a non-null incomplete customer is treated as PENDING and exposes BVN/Continue in archived code. New tests distinguish explicit customer:null from malformed/missing data,unconfirmed initiation and malformed consent. Owned Close/Back/barrier/drag/primary settlement,background/cover/account changes,delayed refresh,consent return and actual Home/Settings/Edit profile navigation are exercised separately. The existing minimal Home fixtures can log controlled data-loading fallbacks;the navigation assertions concern actual route transitions,not Home UI sign-off.

`build_review.py` copies passing /tmp/kyc-submission-*.log evidence,creates the gallery/labelled comparisons,and verifies prior429 canonical observations against9f591a8,430 unique IDs and group maps,current source hashes and all PNG SHA256. The font SDK path is workstation-specific. Regression/focused/navigation test scopes overlap and are not additive. Legacy Banking & activity/wallet/card handoff protection remains explicitly proposed next.

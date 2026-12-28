# KYC entry evidence and replay

Baseline is commit ac2cf90. Historical FinanceSetupScreen and SettingsScreen are preserved with package-import rewrites only. AFTER uses production KycEntryScreen/SettingsScreen directly. All PNGs are real Flutter RenderRepaintBoundary output. Contact sheets add labels beside those original PNGs.

Each phase has99 cases:11 viewport/text/safe-area/keyboard configurations ×9 scenes(entry landing,identifier form,filled,invalid,details/consent,pending,unavailable,error,Settings). Each case has an initial/top and action/bottom capture:198 PNGs per phase,396 total. At large text,the page scrolls rather than shrinking fonts. The AFTER identifier/details action shot scrolls to the end to show lower content while Continue stays pinned. The Settings action shot brings Identity verification into view. Every AFTER action and entry Back control is hit-testable;Continue is above keyboard/safe insets. Details fixtures assert selected consent. No capture starts a bank setup request.

The keyboard is a simulated view inset,not native UI. Fonts loaded:Geist,Inter,MaterialIcons and the SDK Roboto fallback. The existing KYC identity asset is used directly. All identifiers,profile details,preferences,HTTP and launcher results are synthetic/local. No real network/native consent,account creation or verification is performed.

From Bonde-Mobile with existing dependencies:

```sh
flutter test --no-pub --dart-define=PHASE=before docs/ui-audit/mobile/segments/14-kyc-entry/harness/captures_test.dart --reporter expanded
flutter test --no-pub --dart-define=PHASE=after docs/ui-audit/mobile/segments/14-kyc-entry/harness/captures_test.dart --reporter expanded
flutter test --no-pub docs/ui-audit/mobile/segments/14-kyc-entry/harness/baseline_repro_test.dart --reporter expanded
flutter test --no-pub test/features/finance/kyc_entry_screen_test.dart --reporter expanded
flutter test --no-pub test/core/router/app_router_test.dart --plain-name 'Identity verification from' --reporter expanded
```

The baseline reproduction intentionally demonstrates a prior defect:hold phone update,dispose the owner,release it,and observe bank initiation still occur. New-route tests verify cancellation/no later initiation for delayed profile/phone calls and disposal,cover,background or session changes. The unchanged legacy Banking & activity form remains a tracked follow-up. Actual createRouter navigation tests cover Settings/Edit profile and Back;the real repository boundary test verifies the consented BVN payload and cancel ownership.

`build_review.py` copies passing logs from /tmp/kyc-entry-*.log,builds the gallery and comparisons,and checks prior427 canonical records against ac2cf90,429 unique findings/group maps,and PNG/source SHA256. Its optional SDK font path is workstation-specific. Historical capture helpers are excluded by the existing analyzer configuration. Regression/focused tests overlap and must not be added together.

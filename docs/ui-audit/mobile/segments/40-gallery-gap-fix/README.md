# Consolidated mobile gallery UI fix

[Full before/after gallery](review.html) · [One live checklist](../../remaining-mobile-checklist.md) · [Measured widget values](component-measurements.json) · [Review record](review.json) · [All image pairs](gallery.json).

This is one segment on `feat/mobile-figma-ui-remediation`, based on `65df6903`. The eight confirmed gaps are implemented; the fourteen adapted-state groups are presented together for user visual confirmation. There is no new chain of independently proposed screen reconciliations.

## What changed

- Agent Cards always have a clear 12px separation, including default portrait layouts.
- Credit packs match the measured 28px heading, 20px padding, 16px corners and #FF4B00 selected outline. The selected/unselected cards follow the measured 127px/147px minima with 6px/16px gaps and grow for accessible text.
- Shared primary/outlined actions have a 56px baseline, 16px/600 bundled-font labels and 28px default shape. Long labels wrap, OS text scaling grows controls, and text-only actions retain a 48px minimum tap target.
- Profile/Support/settings groups and rows use authored reference units instead of the extra compact factor. Large-text toggle rows reflow controls below their labels. Auth and Home measurements that already match are retained.
- Compact biometric headings keep complete words, transaction empty states have more room, notification tabs become full-width choices at large text, and Wallet actions use word-aware four/two/one-column layouts.
- Balance and transaction amounts keep their precision on one horizontally scrollable line at large text, with a visible scrollbar, an explicit swipe hint and complete semantic value. Receipt export mode renders the whole amount regardless of UI scroll position.
- Checkout recovery has a legible bundled-font button and new evidence from the real protected purchase/push/return/reconcile flow, retaining the same pending order and purchase key.
- The adapted withdrawal operation receipt uses the existing dark receipt language and exact exported Bonde wordmark, while clearly remaining an operation record rather than invented settlement evidence.
- Accessible bottom navigation has a visible scroll indicator and reveals the selected destination after open/change.

## Design decisions and scope

Fresh Figma component measurements are preserved in [the prior review](../../final-gallery-review/README.md). Existing owning-frame screenshots are in the prior segment’s reference folder. This implementation does not blindly remove the shared compact scale: measured Auth/Home sizes already matched. Components changed here have explicit reference/phone rules, and OS TextScaler is preserved.

App-only recovery, permission, provider, media and billing variants follow those existing patterns and truthful supported states. They are available in the gallery for visual confirmation; they do not acquire fictional exact Figma frames or live provider proof.

Before images are the actual prior gallery from implementation baseline `65df6903` (whose production source is the same as `b412266`). New after images use actual current widgets and bundled artwork/fonts with synthetic owner/API state. Gallery notes identify new evidence without a matched baseline and the deliberately repaired checkout root-versus-pushed route context. Raw screenshots are not retouched; comparison boards only place the source images beside one another.

## Responsiveness and checks

The inherited eleven configurations include 320×568, 360×640 at 150%, 390×844, 414×896, 430×932 at 200%, 320×568 at 200%, short landscape, notched landscape at 100%/200%, 600px wide layout and a simulated keyboard. Top/action captures cover scrolled controls. The gallery includes adapted loading/error/pending/empty/light/media/service/support states, not only happy paths.

Actual suite/capture results are recorded in `checks/`; the verification script checks current source, image links/hashes, historical findings and branch/release boundaries. Geometry tests are not substituted for user visual acceptance.

The Android offline debug probe used a disposable read-only emulator. Its actual secure-storage and preferences round trips passed; native biometric capability reported not ready on an unenrolled device. Backend/session data in that preview were synthetic. No live OTP, KYC/card, payment, push or Support provider outcome is claimed. The emulator was stopped. The user subsequently requested that live/provider acceptance be skipped and that this remain a UI review.

Signing, public association publication, website changes, stores and deployment remain deferred. No real account/provider transaction was performed. The 499 canonical historical audit objects and previous evidence folders are preserved; the single live checklist is updated with this implementation status.

## Final results

The full Flutter suite reports **2,147 passed, 2 conditional skips**. Final amount/Home UI verification reports 101 passed; the final Wallet reflow/shell verification reports 60 passed. Receipt export layout and the corrected Figma measurement recorder pass. The development debug APK builds with app lock enabled. The analyzer has only the existing import-order info in `test/helpers/avatar_fixture.dart:6`.

The gallery has **6,564 current images**, including **6,552 paired images**. All 617 standard entries and 76 compact samples were inspected in contact sheets, with concerns checked at full resolution. This is local UI evidence, not physical/provider or exact-pixel certification of every variant.

Raw initial diagnostics are retained. The billing collection's single recorder type error is corrected in its focused rerun; the 101 flow/capture cases passed. Four Support taps needed text-field focus to settle before revealing Send reply; all four pass targeted reruns with hit testing enabled. An inherited legacy Profile comparison fixture is archived; identical capture bodies and per-configuration ordering prove that final Profile frames are current-widget replays. A reminder helper initially wrote 44 new captures to the old folder; those bytes were moved here and every historical PNG restored exactly from the baseline. See `checks/profile-provenance.json` and `checks/reminder-evidence-relocation.json`.

Some long-running outer orchestration processes received SIGTERM after completed Flutter reports. Raw exit codes are retained separately from the complete test reports and focused reruns; interrupted outer processes are not relabelled as zero-exit runs.

## Focused adapted-state review

The [14-group screen review](adapted-review/index.html) and [written approval details](adapted-review/review.md) link 43 current full-screen views with their owning Figma references. All fourteen groups remain awaiting user confirmation. The remaining compact-density exception and large-text interaction choices are explicit in APP-014. This is a review follow-up in the same consolidated segment; application source, provider acceptance, signing and deployment are unchanged.

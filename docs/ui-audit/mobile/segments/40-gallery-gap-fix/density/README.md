# Final mobile reference-density correction

Completed 2026-12-27 on `feat/mobile-figma-ui-remediation`, within the existing consolidated segment. Baseline is `9426d4f2` (production UI source `7841f768`).

[Current before/after gallery](index.html) · [Single live checklist](../../../remaining-mobile-checklist.md) · [Recorded user approval](approval.json) · [Live Figma header measurement](reference/header-title-inspector.json).

## What changed

Removed the global `0.9` reduction from horizontal/vertical dimensions, radii and authored typography. Removed the separate theme font-size factor and restored the 16px input hint. Width/height adaptation remains capped at the design viewport; OS TextScaler remains authoritative. Existing full labels, scrollbars, selected-tab reveal, large-text action/tab/toggle reflow, minimum tap targets and wide-screen cap remain.

Live Figma inspection confirmed the standard Top Section / `header-title` as Geist 16px/500 with 100% line height. The common AppBar title is now explicitly mapped to that token; it does not inherit Material's 22px titleLarge. Before, that inherited value was compacted to 19.8px. Both light and dark header/type contracts are checked. Per-screen explicit heading styles retain their own values.

The calibrated Auth heading/copy remain 30/14px, Home balance/card 34px/144px, pack heading 28px, primary action 56px (72px at 320px/200%), and pack radius/padding 16px/20px. No amount, precision, status, provider contract or approved product adaptation changed.

## Approval and remaining work

Your message “I approve all that needs approval” accepts the previous eight implemented fixes and fourteen reviewed adapted UI groups. The live checklist records that approval. The older adapted review is a dated snapshot; its earlier unapproved labels are superseded by the live checklist. These are newly supplied density images, not retroactively user-reviewed images.

This closes the remaining requested UI implementation item. The six native/provider acceptance groups and three release gates remain deferred. Signing, public association hosting, signed OS-link acceptance, stores and deployment remain deferred. All 499 canonical historical finding objects are unchanged. No additional reconciliation segment is proposed.

## Verification

- Complete final Flutter suite: **2153 passed**, **2 conditional skips**.
- Current responsive capture batches: **3507 passed cases**, across 29 families and the existing 11 configuration patterns (320–600px portrait widths, landscape, notches, 100–200% text and keyboard insets).
- Billing, geometry, actual protected checkout-return and typography checks: **108 passed** on final header source.
- Final static analysis: no new diagnostics; the existing avatar-fixture import-order info remains (CLI exit 1 for that info).
- Gallery: **6564 current PNG renders**, **6564 equivalent baseline pairs**. Counts include state and viewport variants, not distinct screens. The full prior gallery state/viewport inventory is preserved.

Raw logs and explicit exit statuses remain in `checks/`. The initial interrupted orchestration is not treated as passed. Final completed results for batches 4–6 replace its interim header captures; batch 6's incomplete initial log is retained. The final full-suite framework report lists all tests passed, but its outer exec ended 143 before a CLI exit file was written. That is recorded as framework completion with unknown CLI exit, not CLI exit 0. The separate tail runner also ended externally with 143 after both child commands returned 0 and wrote their completed results; those statuses remain distinct. Initial obsolete compact-size test expectations and the unused historical billing-theme import were corrected in current tests/harnesses; earlier evidence was not edited. See [review metadata](review.json) for these details.

Screenshots use real production widgets, bundled fonts/assets and synthetic local account/provider fixtures. Insets/keyboards are simulated. Visual inspection samples representative normal and large-text pairs; automated capture checks cover the full matrix. These checks do not substitute for the deferred native/provider acceptance or claim exact dedicated Figma frames for every approved app-only state.

## Evidence boundaries

Before images are retained unchanged in the preceding segment-40 gallery. New screenshots and harnesses live only in this density folder. The earlier source/evidence manifests are historical at their recorded commits; use this follow-up's [verification manifest](verification.json) for the current source and checklist. The live Figma header inspector record supplements the earlier owning-frame references.

Run `python3 docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/verify_density.py` from the repository to check source/evidence hashes, all expected renders, recorded approvals, canonical preservation, tests and unchanged native/main/website boundaries.

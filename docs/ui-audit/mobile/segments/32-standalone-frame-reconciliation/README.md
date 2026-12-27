# Standalone Home, Streaming Purchase and AI reconciliation

2026-12-27 · `feat/mobile-figma-ui-remediation` · baseline `db0d279`.

[Full before/after gallery](review.html) · [exact references and verification](review.json) · [finding changes](changes.json) · [remaining audit gaps and next segment](../../remaining-pre-release-gaps.md).

| Standalone frame | Exact node | Owning screen / result |
| --- | --- | --- |
| Home(Filled open) | 2095:29196 | Filled Home dashboard; structure already implemented. No additional Home UI change. |
| Streaming purchase | 2095:29045 | AI subscription review; corrected thumbnail and attribute hierarchy. |
| AI multi option scenerio | 2158:18994 | Grouped AI options; separated rows retained, discovery selection and scrolling corrected. |
| AI multi option scenerio(details) | 2158:19151 | Selected product review; supported approvals remain. Unapproved discoveries use truthful Item details. |

These are distinct nodes from the older audited variants, not name-based assumptions. Original 3× PNG exports, inspector text and layer identities are retained in `reference/`. Each frame is390×847.36 with16px outer corners and#141313 base. Earlier standalone transaction-progress node1852:41652 remains mapped to AI purchase progress rather than ledger detail.

The confirmed changes are grouped under the existing owning findings: AI-015 review headers use82px thumbnails and16px semibold product/price text;they stack at narrow widths/large text. AI-017 subscription values use16px semibold text above muted12px labels,two equal columns at standard width and vertical stacking at narrow widths/large text. AI-014 live discoveries now share the existing conversation-owned scrolling approach,keeping separate rows/dividers and every result reachable. AI-039 discovery prices gain the existing Inter fallback for the Naira glyph. Discovery actions use the app label font and a minimum48px padded merchant target.

New AI-040 records a confirmed flow gap: compact discovery results previously opened the merchant browser directly. Selection now opens that result's sourced details first;Back returns to results. Merchant navigation is a separate explicit HTTPS-validated action. Route-current guards reject duplicate/covered callbacks. Discovery carries no approvalId or final checkout total,so it does not impersonate an approvable product or automatic checkout. Product proposals retain the actual review,renewal consent,passcode approval and assisted checkout flow.

All471 prior canonical objects remain exact;one new finding makes472 total. Current progress captures fixes separately from historical finding text. C01's named standalone identities are reconciled;visual/native acceptance and C02–C05 remain open. Home daily deltas,promotion eligibility,missing merchant links/retail automation,subscription price/activation and fare/provider contracts are not fabricated. Contradictory USD/NGN reference samples are not copied into real totals or limits.

Validation:294 Home/AI regressions pass,production/affected-test analysis is clean,and the local development Android APK builds. The final gallery contains100 before and111 after full-viewport PNGs across11 configurations;33 archived baseline,44 current and33 final AI capture cases pass.

Evidence uses actual baseline/current ChatScreen,Home with real router/shell,and real item-details widgets. Data is synthetic and identical across phases. Eleven configurations cover320–600px portrait,short/large phones,landscape,side notches,100–200% text and keyboard insets. Screenshots are complete viewports;scroll positions may differ when content becomes taller. Figma sample imagery is not substituted for absent server image URLs. Native status bars/keyboards,physical/iOS appearance and merchant WebView lifecycle still require native acceptance.

Reproduction: run the archived `harness/baseline_captures_test.dart` with Flutter test for before;run `harness/captures_test.dart` and `harness/home_captures_test.dart` with `--dart-define=PHASE=after --dart-define=AFTER=true` for current captures. Home source is unchanged and its full-shell fixture captures both phases. Run Home/Chats tests,analysis of `lib` and affected tests,and a local dev debug build. `harness/package_evidence.py` creates the gallery/manifests;`verify_evidence.py` checks hashes,baseline preservation and scope.

No live provider/account action,release signing verification,store setup,association publication,push or deployment occurred. The next proposed segment is C02's app-only service-order/subscription-assistance state and handoff review. Its dedicated Figma/state contracts need reconciliation before claiming parity;no changes to that segment were made here.

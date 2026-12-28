# Exact Receipt and About wordmarks

2026-12-27 · `feat/mobile-figma-ui-remediation` · baseline `b0ea8ab`.

The original SVG exports are now available for Receipt node1815:29791 and About node1764:23448. They replace the bitmap only on these owning screens. About branding also uses its inspected130×40.42 frame,32px vertical group padding and16px gaps;Receipt keeps78.79×24.48. Figma rounds export viewports to79×25 and130×41;BoxFit.contain preserves the untouched exported geometry. No glyph was redrawn,recolored or replaced by a font.

Original SVG bytes,inspector text,source URLs and hashes are retained in `reference/`. Production SVGs are byte-identical to those originals. Binary vector assets are precompiled with a pinned isolated compiler;the app adds only the official vector renderer/codec. Existing PDF/XML/icon dependencies are unchanged. Reproduction: set `BONDE_DART_BIN` to the configured Dart executable and run `python3 .../harness/compile_vectors.py --check`.

[Before/after gallery](review.html) · [checks and provenance](review.json) · [two finding updates](changes.json) · [remaining mobile gaps and next local candidate](../../remaining-pre-release-gaps.md).

Checks:178 affected regressions passed,including existing PNG/PDF receipt generation and account/navigation boundaries;44 before/current capture cases produce88 full-viewport PNGs across11 configurations. Final22 current cases were recaptured after analyzer cleanup. Analysis is clean;development Android APK builds;both compiled vectors reproduce exactly from the retained SVGs.

Captures use actual archived/current screen bodies and identical synthetic data/fonts,with simulated safe areas,notches,100–200% text and keyboard insets. Top/lower images preserve complete viewports. They omit native status bars,keyboards,OS share destinations and physical/iOS validation. No live account or provider mutation occurred. Exact-asset implementation is complete;user visual/native acceptance remains explicit. No signing or deployment work occurred.

All471 prior canonical findings remain exact;TXN-019/PRF-035 current progress resolves their former export blocker. C01–C05 and INT-009 are not globally closed. The next proposed local review is remaining standalone frame identity reconciliation,not started here.

# Mobile branch integration — 28 December 2026

Application baseline: `573d9a63`. Integrate the same mobile branch through staging into main. User explicitly approves local verification because GitHub Actions is suspended. Signing and deployment remain deferred.

## Completed local checks

- Flutter 3.44.1 / Dart 3.12.1, matching the workflow versions. The snap launcher was unavailable in this environment, so commands used the same installed SDK directly.
- Offline dependency resolution and build_runner generation succeeded; all tracked generated files match source. The generator's HomeCache dependency warning was checked: the resulting registration is present and output matches the committed DI configuration.
- Static analysis: no issues, exit 0. Cleared the prior test-helper import-order info; no application change.
- Complete Flutter suite with coverage: **2153 passed, 2 conditional skips**, exit 0.
- Focused development session-lock override and transaction-passcode tests: **3 passed**, exit 0. The unsigned verification bundle does not enable that test override.
- Environment and build-command dry-run tests: **26 passed**; no native package creation.
- `flutter build bundle --debug --no-pub`: passed with explicit localhost placeholder API; this is unsigned Flutter assets/kernel verification, not an APK, AAB, IPA or store artifact.

The full suite, analyzer and bundle run in `/tmp/bonde-mobile-integration-20261228`, containing tracked source plus imported Dart audit fixtures and a synthetic `.env`. The original environment/signing files are untouched. The initial isolated analysis omitted imported audit fixture source; those files were included before final acceptance. Only final completed acceptance logs are counted.

## Preserved audit

All 499 historical finding objects are unchanged. The old density checker freezes the then-current website HEAD and checklist; those historical boundaries are not rewritten now that website integration has occurred. The new verifier checks the 13,232 preserved density/gallery hashes and the frozen checklist at its baseline, then checks current integration evidence. Existing application/native source remains byte-identical to `573d9a63`; the test-helper change is import ordering only, and the existing CI selector now matches the current passcode test title.

Run `python3 docs/ui-audit/mobile/integration/2026-12-28/verify_integration.py` from the repository. See [local-checks.json](local-checks.json) for exact scope and any staging PR link, and [the current checklist](../../remaining-mobile-checklist.md) for remaining native/provider and release gates.

## Release limits

Six native/provider VAL groups and three DEF gates remain deferred. No signing, native packaging, installs, store uploads, provider acceptance, GitHub workflow dispatch or deployment performed. Existing Actions triggers, gates and branch protections are unchanged; only the stale passcode test-name selector was corrected. No remote CI pass is asserted. Merge events on GitHub are the authoritative integration outcome.

## Integration review

[Staging pull request #20](https://github.com/pappycoder/Bonde-Mobile/pull/20) contains the verified branch and this audit record. Its merge event and the subsequent staging-to-main pull request are the authoritative source-integration results; neither implies signing or deployment.

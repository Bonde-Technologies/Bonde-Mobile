# Notifications — one complete segment

Local implementation on `feat/mobile-figma-ui-remediation`,baseline `292e9e4`. Visual approval and native/live delivery validation remain pending. [Review gallery](review.html),[all26 finding updates](changes.json),[verification](verification.txt),[next Wallet37 scope](../../next-segment-wallet.md).

The introduction,All/Unread feed,read/count/recovery states and owned notification destinations are reviewed together. Review request intentionally uses the existing Approval Center rather than deciding from notification metadata. Figma’s native prompt and lock screen remain OS-owned.

Capture harnesses render immutable baseline/current app widgets with the same controlled data. Source archives relocate imports only. Baseline test-font glyph blocks are retained and explicitly excluded as production defects. No screenshot content is painted over or reconstructed. Composite images simply place original full-resolution screenshots side by side.

Run capture tests with the installed Flutter SDK and `--no-pub`;run `python3 harness/build_review.py` to regenerate the review and manifest,then `python3 harness/verify_integrity.py` to check audit/source/image integrity. Full commands,counts and limits are in verification.txt. Tests use synthetic accounts and mocked services;no financial decision or real push registration/delivery is performed.

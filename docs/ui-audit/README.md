# Mobile Figma remediation

Continue this work on `feat/mobile-figma-ui-remediation`, created from `main` at `3c33f75735a644d705025d977ffd6fc90c59d38a`.

This folder versions the complete mobile audit and its existing/future review evidence alongside the implementation. Work one Figma segment at a time; preserve historical findings, record current progress separately, show matching before/after captures, and review before moving on. After each completed segment, show the detailed gaps, proposed changes, open decisions and acceptance checks for the next fix before proceeding. Orange Splash and email-only Login are user decisions.

Canonical audit: `docs/ui-audit/mobile/audit.json`. Readable index: `docs/ui-audit/mobile/audit-review.md`.

In the original workspace, `../outputs/ui-audit/mobile` is a compatibility symlink to this folder's `mobile` directory so previously shared image/report links remain valid. Historical evidence paths and capture harnesses retain their original workspace paths. Run Flutter harnesses from the mobile repository with its package configuration.

Archived capture scripts and before snapshots are excluded from production static analysis via `analysis_options.yaml`; the app and tests remain analyzed. Run them explicitly when needed:

```sh
flutter test --no-pub docs/ui-audit/mobile/segments/03-forgot-password/harness/captures_test.dart
flutter test --no-pub --dart-define=PHASE=after docs/ui-audit/mobile/segments/03-forgot-password/harness/captures_test.dart
```

The recovery capture harness writes to the repository-relative evidence directory. Earlier harnesses retain their original workspace output locations for historical reproduction.


## Deployment ownership handoff — 2026-12-28

Public Bonde repository/build environments and the Backend/Admin/Web Vercel handoff are tracked in [the deployment checklist](../deployment/README.md). Approved mobile UI and historical gallery proofs remain intact. Production signing, app-store distribution and deferred provider acceptance remain deferred.

## Signup and Back-navigation follow-up — 2026-12-30

Passcode recovery, the one-time AI allowance and safe system Back are tracked in [the integration follow-up](mobile/integration/2026-12-30/README.md). Work remains on `chore/bonde-deployment-setup`; deployment and mobile distribution are separate release steps.

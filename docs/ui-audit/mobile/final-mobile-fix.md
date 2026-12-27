# One consolidated final mobile fix

Updated 2026-12-27. This is the authoritative remaining-work scope on `feat/mobile-figma-ui-remediation`. It supersedes earlier suggestions to continue opening separate reconciliation segments. No app UI or flow changes are made by this consolidation.

## How much remains

**One explicitly named screen reconciliation remains: Profile billing and plan/credit handoffs.** There is also a required whole-app conformity sweep. The exact number of additional defects cannot be stated until that sweep is complete. Design approval, native acceptance and backend/provider acceptance are still open. Release signing and deployment remain deferred.

The **492 findings are history**, not 492 current defects. The [single complete register](final-mobile-fix.json) contains every finding, its existing progress, prior evidence and historical exception flags. It also indexes all 16 original screen segments plus the integration pass. Some old remaining-scope flags are stale: for example, exact Receipt/About branding was resolved later. Such flags must be reconciled, not counted again as new work.

## Design alignment

Full Figma conformity is **not yet certified**. Exact owning frames guided the implemented layouts, but dedicated loading, recovery, permission, error, light and other app-only variants were not always identified. These implementations are pattern extensions pending design/user review. Approved product decisions and backend constraints also produce intentional differences, including email-only login, the supported BVN banking journey and assisted AI checkout.

The final pass must show, for every screen/state: its exact Figma frame, current image, confirmed difference, proposed correction and any exception. Extensions and API-driven differences stay visible in that register. “Implemented” must never be interpreted as “pixel-matched and approved.” The historical 104 design-question classifications are not a reliable current unresolved count.

## Everything goes into this one batch

1. **Billing:** plans, entitlements, credits, billing breakdown, purchase review/history, supported payment methods, duplicate/uncertain outcomes and return.
2. **Whole-app design check:** all original screens and later service, Support, merchant, secure-card, avatar and preference states; compare typography, spacing, colors, assets, copy and component hierarchy against Figma.
3. **Flow and responsiveness:** navigation, back/cancel, restored sessions, account replacement, locks, interrupted actions, deep links, refreshed returns, loading/empty/error/success states, small/large phones, landscape, notches, keyboard, large text and supported appearance modes.
4. **Exception review:** approved decisions, unavailable integrations, inconsistent reference content and missing dedicated state designs. Confirm current status from the latest evidence instead of reopening resolved history.
5. **Acceptance:** collect available native and authorized backend evidence; retain explicit unverified items for physical/iOS behavior, permissions, hosted flows, persistence, real delivery and provider outcomes. Synthetic checks do not establish those outcomes.

Finish the current-state inventory before starting the combined implementation. Then apply all confirmed locally fixable UI and flow changes as one final batch, with one combined before/after gallery and regression report. Organize the evidence by Figma screens for readability; do not create another series of separately proposed reconciliation rounds.

Missing devices, dedicated designs, unavailable integrations and unperformed provider tests remain explicit dependencies. They cannot be closed by inventing UI behavior or simulated success. Release signing, association deployment, store publication and signed OS-link acceptance remain deferred. Consequential live transactions and account/provider mutations are outside this inventory's authorization.

The final report must distinguish completed code fixes, design decisions requiring user review, unverified acceptance and deferred release actions. [Original audit](audit.json) · [Prior implementation galleries](screen-segments.md) · [Readiness gates and history](remaining-pre-release-gaps.md).

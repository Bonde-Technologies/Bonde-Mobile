# Next proposed scope: Mobile integration and final sign-off

Status: implementation/check evidence available for review. See [the integration review](segments/28-mobile-integration-signoff/review.html), [9 finding notes](segments/28-mobile-integration-signoff/changes.json) and [remaining release gates](next-segment-mobile-release-gates.md). All sixteen inventoried mobile segments now have implementation evidence, but visual approval, native behavior and provider outcomes are not globally signed off. Continue on `feat/mobile-figma-ui-remediation` after the user proceeds.

The next pass should group fixes by their owning screen, preserving one complete review per affected segment. It should not restart the web design or mark existing exceptions resolved.

| Work to verify or fix | Existing audit evidence | Acceptance needed |
|---|---|---|
| Remaining standalone Figma frames | C01, Home/AI inventories | Match node IDs for Home(Filled open), Streaming purchase and AI multi-option variants. Transaction progress node1852-41652 was already identified as AI progress; do not repeat that question. |
| App-only extensions | C02, AI-035, CARD-022/035, PRF-006/034/039 | Review service orders, merchant setup, secure card display, email-change and support states in the real shell; identify which still need a dedicated design. |
| Full mobile journeys | C03, all segment reviews | Verify actual tabs, back/return behavior, session lock/resume, account replacement and deep links across foreground/background/cold start; fix any demonstrated gaps in the owning segment. |
| Responsive native UI | C03 | Test real small and large Android/iOS devices, landscape, keyboard/IME, safe areas and accessibility text. Widget captures simulate insets and omit OS bars/keyboard and retained shell navigation. |
| Permissions and OS surfaces | C03, Biometrics/Notifications/AI/Transactions/Profile | Check biometrics on physical devices, notifications/deep links, gallery/microphone denial/recovery, native share/PDF and hosted checkout. Existing Android biometric emulator evidence remains valid within its recorded scope. |
| Exact assets and missing states | C05, TXN-019, PRF-035 | Obtain the exact Figma wordmark export, review unspecified light/loading/error/permission variants and approve deliberate reference corrections. |
| Backend/provider outcomes | C04, segment contract exceptions | Use authorized sandbox accounts/providers to verify OTP, KYC, banking/cards, payment reconciliation, billing/entitlements and support/account operations. Plan any consequential real actions explicitly; mocked checks do not prove live success. |
| Product/design exceptions | Segment changes.json registers | Resolve credit allowances, saved-card billing, automatic retail checkout/merchant linking and other documented unsupported integrations with product/backend decisions before implementation. |

Deliverables: a consolidated cross-segment gap list linked to the existing finding IDs; actual device/shell evidence with dimensions and platform; fixes grouped by owning screen; refreshed before/after images for every changed screen; retained provider and asset exceptions. Do not close C01–C05 merely because all segment implementations are available.

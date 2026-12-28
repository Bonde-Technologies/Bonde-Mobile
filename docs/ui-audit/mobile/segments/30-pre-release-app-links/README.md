# Pre-release app links — local implementation review

2026-12-27 · `feat/mobile-figma-ui-remediation` in both mobile and website repositories. **Prepared locally; not deployed. Signing and native verification stay deferred.** INT-009 remains open, with all471 canonical finding objects preserved.

## Read-only paths

Only HTTPS `www.usebonde.com` and these eight exact roots are claimed:

-  `/app/home`
-  `/app/wallet`
-  `/app/cards`
-  `/app/transactions`
-  `/app/notifications`
-  `/app/approvals`
-  `/app/profile`
-  `/app/settings`

No wildcard prefix,detail/action/auth/API/payment/provider callback,apex,staging,custom scheme or HTTP claim is added. Native Android declarations,Flutter ingress,website policy and future AASA components agree. The iOS entitlement names only www; actual AASA/profile verification is deferred.

## Routing and session handling

Trusted public URLs normalize to relative app paths **before** the established auth/onboarding/passcode gates. Queries/fragments are discarded. Unknown origins,credentials in URL,nonstandard ports and out-of-scope paths enter the neutral unavailable-page fallback without echoing input. Rejected intents clear a previous queued read. Cold restore/unlock survives for the same session; expiry,fresh sign-in and account replacement retain their existing discard rules. No transaction or credential action is replayed.

## Website fallback

Approved paths render a generic Continue with Bonde page with Visit website and Get help actions. It neither fetches private account data nor renders incoming queries/IDs. Queries are removed by a same-origin redirect before Next renders its navigation payload. There is no automatic app-open loop,credential form,unconfigured store link or provider handoff. Unknown/action paths remain404; legal pages stay website pages. Referrer and indexing policies are set.

[Before/after gallery](review.html) · [structured results](review.json) · [capture provenance](capture-manifest.json).

## Checks

- 150 mobile routing and compatibility tests passed,including47 public URL policy/ingress cases and existing router/push/session cases.
- 21 real local HTTP GET/HEAD cases passed: eight fallbacks,query stripping,unknown/action/detail rejection,legal pages,HEAD and no served association placeholders.
- Mobile analysis clean and development Android APK builds. APK compilation does not establish signing or domain verification.
- Website lint and TypeScript pass. Local website build passes with Next's supported webpack compiler. Default Turbopack could not bind its worker port in this environment; no build/deployment config was changed for that workaround.
- Four browser viewports (320×568,390×844,844×390,1280×800) show no horizontal overflow and44px actions. Both fallback links were clicked and reached the intended pages; no form was submitted.

Before images are the currently served public404 at www/app/home (deployment commit unverified). After images are a loopback-only local build. The browser provider's client-fitted JPEG raster dimensions differ from requested CSS viewports; both are recorded. Screenshots are actual pages,not design mockups or physical device proof.

## Signing and deployment remain deferred

[Association templates](association-templates/README.md) are documentation-only files outside the website's served tree. Placeholder certificate/prefix values are not published. Android release signing,Apple team/bundle identity and provisioning are unchanged. No login,enrollment,store publication,website deployment,DNS change or external account mutation occurred.

The next gate is to verify actual signing identities and Apple capability/profile when signed-device testing is requested,then fill and review the association files,deploy only when authorized,and verify real OS delivery. This preparation does not close INT-009 or other native/provider/design/asset gates. No next segment is started.

## Reproduce

Mobile: `flutter test test/core/router/public_app_links_test.dart test/core/router/mobile_integration_test.dart test/core/router/app_router_test.dart test/core/notifications/push_navigation_test.dart`; `flutter analyze lib test/core/router/public_app_links_test.dart`; `flutter build apk --debug --flavor dev`.

Website: see `Bonde-Web/docs/pre-release-app-links.md` for local build,loopback preview and `npm run test:app-links`.

Contract: `python3 docs/ui-audit/mobile/segments/30-pre-release-app-links/verify_contract.py`.

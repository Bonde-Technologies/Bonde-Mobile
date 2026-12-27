Current pre-release preparation is complete locally: [scope,tests,before/after and deferred next gate](segments/30-pre-release-app-links/README.md). Signing verification stays deferred; **no deployment or store publication**. INT-009 remains open for actual association/OS acceptance.

Current stage: **pre-release; no Apple/Google deployment or console sign-in requested**. The authentication lookup is deferred. Local URL allowlist,website fallback and routing preparation can proceed; signed-build association validation and release identities remain later gates. [Updated scope](segments/29-public-app-links-readiness/identity-discovery.md).

# Remaining mobile release gates

Review the completed integration pass first. These items remain open; no subsequent implementation is started.

## Public app links — INT-009

Read-only readiness checks are complete: [website, Android/iOS configuration and eight missing-detail items](segments/29-public-app-links-readiness/README.md). Production www is confirmed; association endpoints404, apex redirects308 and staging404. Android release signing still uses debug; Apple team/application identifier prefix and distribution capability/profile require authoritative confirmation. Store URLs are conditional fallback details, not prerequisites for installed-app association. No implementation/deployment yet.


Agree the canonical HTTPS host and supported app paths. Configure Android VIEW/BROWSABLE filters and website `assetlinks.json` using the release package/signing identity; configure iOS associated domains and the website association file using the real team/bundle identity. Verify actual OS launches while terminated,backgrounded,locked and signed out. Internal/push routing tests do not establish website association or universal-link delivery. Credentials and signing identities must come from the existing release setup.

## Native and provider acceptance — C03/C04

Review the exact Android emulator subset recorded in the integration review. Remaining physical Android/iOS,notifications and permission prompts,share/export receivers,hosted checkout and device accessibility checks need their own evidence. Real OTP,KYC,banking/cards,payments/subscriptions/support/account outcomes require authorized sandbox accounts/providers and explicit handling of consequential actions.

## Designs,assets and frame identity — C01/C02/C05

Reconcile the remaining standalone Home/Streaming/AI frame node IDs;review app-only service/merchant/secure-card/support states and missing native/light/error variants. Obtain the exact receipt/About wordmark (TXN-019/PRF-035). Resolve remaining entitlement/card-billing/automatic-retail integration contracts before implementation. Existing findings retain their IDs and historical evidence.

Continue any approved fixes on `feat/mobile-figma-ui-remediation`,grouped by owning screen. Do not start the web redesign or close these gates by reclassifying mocked evidence as live/native success.

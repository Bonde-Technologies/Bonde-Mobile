# Remaining mobile release gates

Review the completed integration pass first. These items remain open; no subsequent implementation is started.

## Public app links — INT-009

Agree the canonical HTTPS host and supported app paths. Configure Android VIEW/BROWSABLE filters and website `assetlinks.json` using the release package/signing identity; configure iOS associated domains and the website association file using the real team/bundle identity. Verify actual OS launches while terminated,backgrounded,locked and signed out. Internal/push routing tests do not establish website association or universal-link delivery. Credentials and signing identities must come from the existing release setup.

## Native and provider acceptance — C03/C04

Review the exact Android emulator subset recorded in the integration review. Remaining physical Android/iOS,notifications and permission prompts,share/export receivers,hosted checkout and device accessibility checks need their own evidence. Real OTP,KYC,banking/cards,payments/subscriptions/support/account outcomes require authorized sandbox accounts/providers and explicit handling of consequential actions.

## Designs,assets and frame identity — C01/C02/C05

Reconcile the remaining standalone Home/Streaming/AI frame node IDs;review app-only service/merchant/secure-card/support states and missing native/light/error variants. Obtain the exact receipt/About wordmark (TXN-019/PRF-035). Resolve remaining entitlement/card-billing/automatic-retail integration contracts before implementation. Existing findings retain their IDs and historical evidence.

Continue any approved fixes on `feat/mobile-figma-ui-remediation`,grouped by owning screen. Do not start the web redesign or close these gates by reclassifying mocked evidence as live/native success.

# Public app links — approved scope and identity lookup

2026-12-27 · `feat/mobile-figma-ui-remediation` · INT-009 still open. No runtime,website,signing or external account changes.

## Approved website scope

The user selected **HTTPS www.usebonde.com only**, **read-only paths**, and a **website fallback**. Bare-domain/staging association and store-install fallback are outside the selected initial scope. No wildcard path claim or auth/payment callback is implied. [Recorded decision](approved-link-scope.json). Exact URL allowlist and fallback-page implementation remain implementation work; current session recovery policy is unchanged.

## Android signing fingerprint

Existing prod-debug and dev-debug APKs both verify with `C=US,O=Android,CN=Android Debug`. Their public SHA-256 is recorded in [local certificate evidence](local-debug-certificates.json), expressly **not approved for production association**. The current Gradle release type still selects debug signing. No release keystore,public release certificate,IPA or provisioning profile was found in the inspected mobile/platform/build/workspace-output locations. This is a scoped local search,not proof no external release material exists.

The available Play Console session opens **Creating a developer account** (`/console/signup`),not an app list. The owning Google account or organization access is needed; no signup,enrollment,payment,invitation or agreement was submitted.

After sign-in to the correct account,select Bonde and verify package `com.bonde`. Open **Play app signing** (current help lists Protected with Play → Play Store distribution → Go to Play app signing,or Protected with Play → Play Store protection → Manage Play app signing; older UI may label this App integrity). Copy the **App signing key certificate SHA-256**,including applicable active/rotated certificates. The upload certificate can differ from what Play installs. If direct release distribution is intended instead,confirm its authoritative release certificate separately. [Official Google instructions](https://support.google.com/googleplay/android-developer/answer/9842756?hl=en).

## Apple details

Source and Firebase confirm bundle `com.bonde`; neither establishes Apple Team ID or the application identifier prefix. The available Apple Developer tab is at sign-in. No owning team,App ID,capability or provisioning profile has been verified.

After sign-in:

1. Open **Membership details** and read the **Team ID**. [Apple Team ID help](https://developer.apple.com/help/glossary/team-id/).
2. Open **Certificates,Identifiers & Profiles → Identifiers**,select the registered `com.bonde` app,and record its bundle ID,App ID prefix and Associated Domains capability status.
3. Confirm the actual application-identifier prefix from that App ID or a matching signed app/profile. Do not assume the prefix equals Team ID; AASA entries use `<Application Identifier Prefix>.<Bundle Identifier>`. Confirm distribution provisioning includes Associated Domains before release acceptance. [Apple association requirements](https://developer.apple.com/documentation/xcode/supporting-associated-domains).

## Current stage — pre-release; no console sign-in needed now

The user clarified that Bonde is not being deployed to Apple or Google yet. The console authentication workflow is stopped. Account signup,enrollment,publishing and store-console sign-in are not required for the next local preparation work. The earlier console observations and instructions above are historical/future lookup guidance,not current user actions.

Keep the approved HTTPS www-only/read-only/website-fallback scope. Next preparation can define the exact URL allowlist and fallback behavior,then implement and test host/path normalization and existing session boundaries locally. Keep signing identity values unresolved rather than inventing them or enabling a debug certificate on the production host.

Actual OS association validation will later need a build signed with the chosen Android certificate and the Apple developer team/App ID/capability/provisioning. A direct-distributed Android build need not use Play App Signing; use its actual approved signer. Signed iOS device validation requires the appropriate Apple identity/profile. Neither step implies publishing in a store. INT-009 remains open until real association delivery is verified.

Only public package,bundle,team/prefix and certificate fingerprint values will be needed at that stage. No account passwords,2FA codes,keystore passwords or private keys are needed in chat.

## Audit and evidence

[Structured identity lookup](identity-discovery.json) · [approved scope](approved-link-scope.json) · [debug certificate evidence](local-debug-certificates.json) · [original readiness review](README.md). All471 canonical finding objects remain exact. Host/scope choice is resolved; production identities and actual native association acceptance remain open. No UI changed,so no before/after image is generated.

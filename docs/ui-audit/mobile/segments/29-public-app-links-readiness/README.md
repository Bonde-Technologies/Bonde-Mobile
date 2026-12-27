Historical readiness record. Current local implementation and remaining gates: [pre-release app links](../30-pre-release-app-links/README.md). Signing remains deferred and nothing deployed.

Stage update: the user is **not deploying to Apple/Google yet**. Console sign-in is deferred; local public-URL and fallback preparation is ready. Actual signing identities remain required for later native association verification,not for starting preparation. See [current scope and deferred identity guidance](identity-discovery.md).

Current update: **www-only HTTPS/read-only/website fallback is approved**. See [identity lookup and next steps](identity-discovery.md). Host/scope choices below are historical readiness questions; production identities remain open.

# Public app links — readiness review

2026-12-27 · `feat/mobile-figma-ui-remediation` · INT-009 remains open. Read-only checks and audit updates only; no app/website behavior, signing or deployment changes.

## Website

The configured public website is `https://www.usebonde.com`. Its root returned200 HTML. Both `/.well-known/assetlinks.json` and `/.well-known/apple-app-site-association` returned404 HTML, as did `/app/home`. The bare domain returns308 redirects to www for all four checked paths. `staging.usebonde.com` returned404 for all four; the cause is not established. These are first responses, without following redirects. [Exact HTTP evidence](public-http-evidence.json).

Website source has no association files or `/app` route; its only configured rewrite proxies `/api/*`. Vercel git deployments are disabled in source configuration; the deployment method/destination must be confirmed for rollout. The selected public store URLs are empty, and missing store buttons are omitted. No private environment values were retained.

## Android release configuration

Production application ID is `com.bonde`; dev is `com.bonde.dev`. The release build type explicitly uses the debug signing config. CI's environment build also builds debug APKs, even for prod. Manifest has MAIN/LAUNCHER only, with no VIEW/BROWSABLE/autoVerify declaration. The authoritative release app-signing SHA-256 certificate fingerprint and secure release-signing setup are not established by inspected source. Do not use a local debug certificate as production association proof.

For Play App Signing, use the public app-signing certificate fingerprint from Play Console; the upload certificate can differ. Android requires a direct HTTPS JSON association response on every declared host. [Android documentation](https://developer.android.com/training/app-links/configure-assetlinks).

## iOS release configuration

Dev/prod both use `com.bonde` and replace each other when installed. No DEVELOPMENT_TEAM is set. The shared entitlement contains only development APNs and no Associated Domains. README delegates signing/provisioning to the Mac. External Apple configuration may exist; it was not inspected here. Confirm the team, registered App ID and actual application-identifier prefix; do not infer the prefix from Firebase or assume it always equals Team ID.

Apple association entries use the application identifier prefix plus bundle identifier, and each associated host must serve its file directly over HTTPS. Enable the capability in the App ID, app entitlement and signing profile. [Apple documentation](https://developer.apple.com/documentation/xcode/supporting-associated-domains).

## Incoming URLs and session policy

The app already uses GoRouter and Flutter native delegates. No third-party link plugin is established as necessary. The internal restoration helper intentionally rejects absolute URLs, credentials/forms are not queued, and fresh login discards a prior session's destination. Public ingress needs an approved host/path mapping and tests using actual incoming HTTPS URLs; internal path tests alone do not prove it. [Flutter documentation](https://docs.flutter.dev/ui/navigation/deep-linking).

## Details needed before implementation

### 1. Website host policy — INT-009-W01

Confirm www.usebonde.com only, or also apex/staging. Recommendation: www production first; do not claim apex or staging until each serves direct association responses.

Known: Configured public site URL is https://www.usebonde.com; apex redirects308 to www; staging returns404.

### 2. Public URL and fallback contract — INT-009-W02

Approve supported read-only paths and browser fallback, signed-out behavior, and whether website legal/marketing pages always stay in browser. Decide separately whether auth/reset/provider callbacks are in scope.

Known: No website /app route exists; /app/home returns404. Internal read paths exist, but are not an approved public URL contract. Existing recovery deliberately drops destinations on fresh login.

### 3. Android release identity — INT-009-A01

Confirm production package com.bonde against Play Console and supply public SHA-256 app-signing certificate fingerprint(s), including active rotation certificates if applicable. Identify Play App Signing vs direct-distributed release certificate. Select the existing secure release-signing setup.

Known: Prod com.bonde; dev com.bonde.dev. Gradle release explicitly uses debug signing. CI environment builds produce debug APKs, including prod. No release-signing lane is established by inspected source.

### 4. Apple identity and provisioning — INT-009-I01

Confirm the Apple team, registered com.bonde App ID and actual application-identifier prefix; enable Associated Domains on the App ID and matching profiles on the signing Mac. Confirm whether dev should keep sharing the production bundle ID.

Known: Both dev/prod use com.bonde; no DEVELOPMENT_TEAM is set in project; shared entitlement only specifies aps-environment=development. README requires external Mac signing. No signed archive/profile was available for validation.

### 5. Association delivery — INT-009-W03

Implement assetlinks.json and apple-app-site-association for the approved host(s), direct HTTPS200 responses and correct content types, without redirect or authentication. Confirm deployment destination and provide deployment verification at rollout.

Known: Neither association file exists in inspected website source; both www endpoints return404 HTML. Only /api/* rewrite exists. Vercel git deployment is disabled in checked-in config, so a code push alone does not establish a deployment.

### 6. Mobile URL ingress — INT-009-M01

Add host/path platform declarations and verify incoming absolute HTTPS URLs map to approved internal read destinations before restoration. Test unknown hosts, encoded paths, query/fragment stripping and current login/unlock/account-boundary policy.

Known: Android only registers MAIN/LAUNCHER; iOS has no associated-domains entitlement. GoRouter is present and native delegates inherit Flutter behavior; no new deep-link plugin is established as necessary. readDestination deliberately accepts relative URIs only.

### 7. Optional store fallback — INT-009-S01

Provide public App Store/Google Play listing URLs only if the approved browser fallback should offer store installation; otherwise choose the current waitlist or another explicit fallback.

Known: Selected local public store URL settings are empty; store buttons omit missing links. No authenticated store console was inspected.

### 8. Release acceptance — INT-009-V01

Validate installed release-signed Android and provisioned iOS builds: terminated/background/foreground, locked/unlocked, signed-out/expired/restored, wrong account, unknown URL and no-app browser fallback. Check Android verification status and Apple associated-domain delivery after deployment.

Known: Previous synthetic router tests and dev APK are not OS association/release proof. This Linux workspace has no Xcode/iOS signing runtime.

## Proposed first scope — not implemented

Use www production first, with a small approved set of read-only app paths and explicit browser fallback. Keep marketing/legal/API and auth/payment callbacks out of the initial claim unless separately agreed. Do not associate debug/dev certificates with the production host by default. Restore/configure staging and decide dev identity independently if staging links are needed. These are proposals, not assumed approvals.

After the details are settled, implement website associations and mobile declarations together, validate files locally, then deploy and test actual release identities on Android/iOS. Keep INT-009 open until that evidence exists. No private signing keys/passwords are needed in chat; only public identifiers/fingerprints and configuration access through the established release process.

## Evidence and audit integrity

[Structured review and source hashes](review.json) · [public HTTP evidence](public-http-evidence.json). All471 canonical finding objects remain exact. Eight readiness items refine INT-009 without creating duplicate findings. Android/iOS source, website source and public probes were checked; no UI changed, so no before/after images were generated.

# Next proposed fix: legacy KYC handoff ownership

Status: implemented on feat/mobile-figma-ui-remediation;awaiting user visual review and native/live validation. [Before/after and verification evidence](segments/16-legacy-banking-handoff/review.html). The original approved scope is retained below. KYC-018/020 now cover legacy setup too;new KYC-021 records reproduced stale caller readiness.

## Concrete gap

KYC-018 already reproduces a bank initiation after its owner is disposed:the old form returns its values,the phone update waits,the screen is disposed,and completing that update still calls bank initiation. This path remains reachable through Banking & activity and wallet/card setup callers. The new KYC route's guards do not protect that separate implementation.

## Implemented bounded changes

- Give the legacy setup chain a captured account/session revision and current-route/lifecycle owner. Recheck after profile load,form dismissal,phone update,bank/cardholder initiation and consent launch. Cancel owned transport and discard abandoned replies after background,cover,disposal,account switch or app lock.
- Make form return/dismissal and stale button callbacks settle once without popping a presenter or cover. Keep required fields,eleven-digit BVN validation and explicit deposit-account consent. Do not introduce NIN collection.
- Apply the confirmed-status rules from KYC-020 to the legacy entry path too:only an explicit absent customer record can mean fresh setup;malformed or unknown status must recover without initiating.
- Prevent repeated setup starts,distinguish accepted/uncertain/rejected requests,and reconcile an existing request before retrying. A network cancellation cannot undo a server-accepted initiation;never replay blindly on resume.
- Verify ensureFinanceReady and the wallet/card callers only continue for their original live owner after authoritative readiness. Preserve existing server-PIN confirmation,financial command idempotency and separate bank/cardholder readiness.
- Keep pending hosted consent recoverable and explicit. Do not auto-launch a browser or create an account from a late/resumed callback. Reuse current status wording where appropriate without redesigning the Banking & activity page in this part.

## Acceptance and evidence

Reproduce the old post-disposal initiation;verify no later mutation for delayed profile/phone/initiation and foreground/cover/disposal/session changes. Test root/pushed Back,repeated/mixed form actions,pending-consent reopen,uncertain status retry and wallet/card return boundaries. Show real before/after recovery-state images and compare320px,notched landscape,150%/200% text and keyboard insets. Use synthetic fixtures only;live KYC/account creation,native hosted-browser and physical-device validation remain separate.

## Following segment

[Home header,balance and verification reminder](next-fix-home-header-balance.md) is prepared for review. No Home implementation has started.

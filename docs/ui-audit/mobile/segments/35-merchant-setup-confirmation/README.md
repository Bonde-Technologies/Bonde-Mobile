# Merchant setup and confirmation

Implemented on `feat/mobile-figma-ui-remediation` against baseline `3d62be9`. [Before/after gallery](review.html) · [checks and provenance](review.json) · [remaining mobile gaps](../../remaining-pre-release-gaps.md).

This is one owning Agent Cards flow: Card Details → merchant setup → evidence review → passcode → refreshed enrollment state → Back to Card Details. Signing, store setup, association deployment and release deployment remain deferred. No real checkout, merchant enrollment, binding, card reveal or money movement was performed.

## Confirmed fixes

- **CARD-041 — opening-session ownership:** capture the originating account/revision before queued navigation. Retire the screen irreversibly on session replacement, clear its draft/evidence, ignore late reads and prevent actions from adopting another session.
- **CARD-042 — current evidence and recovery:** require both current card and enrollment reads before actions. Clear stale evidence during refresh. Keep recovery explicit after failed reads or uncertain command outcomes; refresh only reads and never repeats a command automatically. Recheck expiry/rules version after passcode. Cancellation sends no command. Dispatch invalidates evidence immediately; interruption during the command requires a read on return.
- **CARD-043 — complete state presentation:** separate observed merchants into rounded evidence cards with labeled country, descriptor, amount and request type. Require an independent acknowledgement for the selected identity. Show inline input validation before passcode, plus waiting, expired, confirmed, unavailable, unknown and read-error states explicitly. Expiry updates without manual refresh. Confirmation returns to the owning Card Details through normal Back and preserves card rules and purchase approvals.

CARD-022/035 retain their dedicated-design/provider exceptions; CARD-038/039 have scoped merchant ownership follow-ups. All **478 earlier finding objects remain byte-for-byte equivalent as canonical JSON objects**. Three new findings bring the historical ledger to **481**; that total is not a count of current unfixed bugs.

## Design and contract boundaries

[Account confirmation 1359:24547](https://www.figma.com/design/w7wZnCbK6WARyEf8tmW3mI/BONDE?node-id=1359-24547), inspected at 390×945 with a 16px radius and #141313 background, is a related merchant account-linking identity/confirmation pattern. It does not specify this provider card-enrollment journey. The original Agent card 110:8144 review remains supporting evidence. Dedicated card-enrollment design and user visual approval remain open; no exact parity is claimed from an unrelated account-linking frame.

The existing backend requires a MERCHANT card, current rules version, explicit passcode and a 10-minute enrollment window. A declined checkout supplies candidate identity/authorization evidence. Binding references the exact candidate and enrollment; the server remains authoritative for account ownership, expiry, revocation and evidence hashes. A typed name never authorizes a merchant. Identity confirmation does not approve payment, bypass limits, link a retail account or implement automatic checkout.

The enrollment response supplies BOUND status, intended label and all observed candidates, but no chosen candidate or bound identity field. The UI labels the intended merchant honestly and does not infer the bound identity from the first candidate. A durable exact-identity confirmation receipt needs an authoritative API field or explicit approved reconciliation contract.

Starting a new window deliberately replaces the previous pending window, with that consequence explained at the action. Successful commands are followed by a read; success UI depends on returned enrollment state. Transport uncertainty requires a fresh read before another attempt.

## Validation and image interpretation

`review.json` records the final check results and hashes. Three baseline assertions reproduce the original stale-read/session defects; their current equivalents pass. The affected suite includes all merchant regressions plus Cards, routing and secure-display regressions. Analysis and a local development APK are checked separately. This is a debug build, not release-signing verification.

Both capture phases render actual archived/current Flutter widgets with synthetic repositories and sessions. Geist, Inter, MaterialIcons and SDK Roboto are loaded. In **both** phases, the capture theme supplies native Android Roboto for otherwise unspecified Material button fonts, because the widget-test default renders them as Ahem squares. Source widgets, labels and layout remain unchanged in the archived phase. Current merchant actions explicitly use Geist. This normalization is capture-only; exact native typography remains acceptance work.

The eleven configurations cover 320/360/390/414/430px phones,568px landscape,600px foldable width, side-notched landscape,100–200% text and a 300px keyboard inset. Top and lower images are complete viewports at different scroll positions. Confirmation and start actions must be reachable and hit-testable; a scrolled-off heading in a lower image is not clipped layout. Keyboard insets are simulated; native keyboard/status/navigation UI is not rendered. Fixtures use fixed 2030 expiry for valid windows and 2020 for expired windows; these are synthetic examples.

## Still open and proposed next segment

User visual approval, dedicated enrollment designs, physical/iOS accessibility/keyboard/WebView behavior and actual declined-checkout/enrollment/binding outcomes remain acceptance work. C02 remains partial; C03/C04/C05 and INT-009 remain open or deferred. No signing, deployment or provider acceptance is implied by local tests.

**Next proposed: Secure card display and return handoff**, as one complete segment. Reconcile provider-frame loading/expiry/failure, explicit reveal, covering routes/background/session replacement, Back to the originating card, read refresh/re-entry and compact/landscape/keyboard/large-text placeholders and errors. Review CARD-040 and associated card design exceptions against retained evidence before deciding which further gaps are confirmed. Use synthetic providers; preserve sensitive-data expiry and clipboard rules. Native hosted-provider acceptance remains separate. No work on that next segment is included here.

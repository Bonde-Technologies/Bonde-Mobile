# KYC submission receipt and status timeline — implemented scope

Status: implemented,awaiting visual review. [Receipt review and gallery](segments/15-kyc-submission/review.html). Original scoped gaps remain below. Next proposed is [legacy handoff ownership](next-fix-kyc-legacy-handoff.md);not started.

## Recorded gaps

- KYC-010: Figma's rounded Document submitted sheet has a Close control,layered orange check,28px heading and centered copy. Current KYC uses an ordinary processing/status view. Add a dedicated responsive receipt only when the server has acknowledged the request;do not show it for a timeout or mere local validation.
- KYC-011: implement a clear,accessible timeline grounded in the actual server contract. The approved journey collects BVN only;never mark NIN/ID received or verified. Distinguish submitted details,required hosted consent,processing,review and banking readiness. The available aggregate bankStatus does not prove every illustrated provider sub-step.
- KYC-012: implement the receipt's Back to home and Close behavior without duplicate/stale route pops. Close,barrier,drag and system Back must leave an explicit recovery destination. Wait for dismissal completion before navigation;discard handoffs after background,cover,disposal or account change.
- KYC-016: Figma contains two repeated progress panels. Reconcile them as design variants and use one truthful timeline,not two duplicate checklists.
- KYC-013/014: preserve ready versus cardholder completion,review,unknown status,load failure and pending-consent recovery. Banking ready is not equivalent to complete card setup. Do not invent a24-hour guarantee without a supported provider/service promise.

## Flow checks

Accepted request → required consent → return/reconcile → processing/review/ready;reopen an existing request without starting another;failed launcher and failed consent/status lookup retry;delayed/malformed replies;rapid mixed receipt exits;root and pushed navigation from Home,Settings and Edit profile. Do not auto-launch an external browser from a delayed status reply.

## Responsive acceptance

Before/after Flutter captures at320–600px,notched landscape,150%/200% text and keyboard/safe-area insets. Close and primary action remain reachable,natural text wrapping/scrolling,no render exceptions. Widget/API/launcher fixtures remain synthetic. Native hosted-browser behavior,physical Android/iOS and live provider/account verification remain separate.

## Related tracked follow-up outside this receipt part

The legacy Banking & activity form and wallet/card callers remain unchanged. The archived KYC-018 owner-loss mutation also applies there. Scope that shared legacy handoff separately instead of claiming the new KYC route fixed every financial entry point.

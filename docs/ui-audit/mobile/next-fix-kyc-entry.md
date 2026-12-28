# KYC entry and identifier cards — implemented scope

Status: implemented, awaiting visual review. User selected the existing banking journey:active BVN,explanatory NIN,then legal details and consent. [Review and gallery](segments/14-kyc-entry/review.html). The original scoped gaps remain below;the [submission receipt](next-fix-kyc-submission.md) is next and has not started.

## Differences to address first

- KYC-001/002: `/app/kyc` currently opens Banking & activity and then a draggable Identity & bank setup sheet. Figma opens a full page titled Your BVN & NIN Details with a Back control. Give the KYC entry its intended page hierarchy while preserving the separate banking activity screen and pending-consent recovery.
- KYC-005/006/007: replace the continuous generic input stack with identifier cards, icons, explanations, external labels, 12px input corners and reference borders/fills. Review readable/reveal behavior for the BVN; never place real identifiers in captures, logs or accessibility announcements.
- KYC-008: reference Continue is a56px orange pill at the bottom. Keep it reachable with small screens, safe areas, keyboard and large text; show validation and request state without clipping.
- KYC-003/004/009/013: Figma asks for BVN and NIN together, while the implemented Flutterwave banking flow requires legal/contact/address details, BVN and explicit hosted consent; cardholder completion is separate. Check the complete mobile/backend/provider contract before changing collection or payload. The generic DTO accepting BVN or NIN does not establish support for collecting both or using NIN in this banking flow.
- KYC-015/017: retain actual eleven-digit validation instead of Figma's fourteen-digit BVN example. Replace ambiguous “receive the database” privacy wording with accurate scope grounded in the supported service.
- KYC-014: retain and improve loading, invalid-input, offline/retry, unavailable capability, pending consent and review states. Protect Back, repeated taps, background/disposal and account changes; do not submit or create accounts on navigation alone.

## Contract decision to settle during the next part

The design and current banking integration describe different data collection and consent. First establish whether product wants a separate identity-verification journey or a redesigned entry to the existing banking journey. Prepare the supported UI and concrete contract findings before requesting any genuinely missing decision. Do not introduce a second mandatory identifier with no supported use, hide required fields/consent, label verification complete from a request acceptance, or perform live KYC/account creation during visual checks.

## Acceptance checks

Real before/after Flutter captures at320–600px, notched landscape,150%/200% text and keyboard insets; Back and consent-resume destinations; exact identifier validation; single submission; explicit recovery and current-session ownership. Tests use synthetic data and controlled providers. Native hosted-browser and live-provider verification remain separate.

## Following part, not included yet

KYC-010/011/012/016: Document submitted receipt, truthful timeline/status, dismissal and Back to home. Treat duplicate Figma progress panels as reference variants pending reconciliation. No fabricated receipt, received-NIN state, time guarantee or verified status.

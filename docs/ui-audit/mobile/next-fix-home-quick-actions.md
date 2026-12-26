# Next proposed fix: Home quick-action tiles and destination handoffs

Status: implemented, awaiting visual/native/live review. [Quick-action before/after and checks](segments/19-home-quick-actions/review.html). Original approved scope is retained below. Continue on feat/mobile-figma-ui-remediation.

## Recorded gap: HOM-011

Figma's Fund Wallet, Create Card, Approvals and Activity tiles are48×48px with12px corners, #1B1B1D fill and a1px white10% border. Artwork is32×32px. At the audited viewport, the app renders37.8px tiles and18px artwork, with10.8px corners and no border. Labels sit beneath the tiles but use a single ellipsizing line.

## Proposed bounded changes

- Reinspect the four reference tiles, artwork, labels, gaps and inset alignment. Match the48px tiles,32px artwork,12px corners and border using existing assets.
- Keep the four actions in the current order. Use a four-column row when it fits; allow wrapping labels or a two-column arrangement for narrow screens and enlarged text. Keep the entire labelled control focusable and tappable with an accessible button name.
- Verify each action opens its existing destination:Fund Wallet,Create Card,Approval Center and Transactions. Preserve existing banking readiness,server-PIN and approval gates;one shortcut tap must never itself create a bank/card/payment operation.
- Test repeated taps,Back/return,unknown cover and session replacement. Reuse the owned navigation boundary introduced in part1;record any independently reproduced gap before expanding its scope.
- Capture matching before/after at320px–600px,foldable/notched landscape,150%/200% text and safe-area/keyboard insets. Verify labels,hit targets,order and destination-return behavior.

## Acceptance

All four labels remain readable;icons and borders match the reference at390px;controls remain reachable at large text;each shortcut opens exactly one correct destination;return refresh belongs to the original Home owner. Show images and update the audit before the next part.

## Later parts and retained decisions

Insight/Talk/composer (including the inactive Home chat entry),recent transactions and bottom navigation remain separate. No sample percentage,days-remaining statistic or KYC deadline should be invented. The compact verification reminder keeps existing phone-first priority;alternate peach-promotion conditions still need a product/data decision. Native texture/device fidelity and live data remain separate from controlled widget evidence.

# Next proposed fix: Home header, balance and verification reminder

Status: implemented,awaiting visual/native/live review. [Home part1 before/after and checks](segments/18-home-header-balance/review.html). Original approved scope is retained below. Continue on feat/mobile-figma-ui-remediation.

## Part 1 of Home

| Findings | Observed gap | Proposed change |
|---|---|---|
| HOM-001–003 | Avatar is a 36px circle instead of 40px with 14px corners/border; greeting omits Hi, and changes weight/size; horizontal insets differ. | Match avatar container, greeting hierarchy and 16px screen insets; allow long names and large text to wrap without losing notifications access. |
| HOM-004–006, 008 | Balance card geometry, padding, amount typography, gradient/grain and ACTIVE badge differ. The empty card retains a populated footer. | Match populated 358×144 reference, radius 20, padding 16h/24v and Geist 34/900 at the reference viewport. Grow naturally for accessibility and constrain larger widths. Render empty geometry/badge based on confirmed account state. |
| HOM-007, 009–010 | Daily change is shown in Figma but absent from the wallet model; visibility convention needs review; Figma USD is sample data while funding is NGN. | Keep actual API currency and amounts. Verify visible/hidden toggle and accessible labels. Show change only when backed by authoritative data; do not fabricate percentage/day values or substitute dollars. |
| HOM-020–022 | Identity banner copy, size, illustration and Verify control differ. Figma also has a peach deadline promotion; app has phone/identity carousel and email recovery states. | Match the compact dark banner with truthful banking copy and correct KYC route. Preserve email, phone, passcode and provider gates. Confirm which alternate promotion applies before implementing it; do not copy the sample July 2023 deadline. |
| HOM-025–026 | Loading, stale/offline/partial failure and meaning of empty Home need explicit acceptance; Figma samples retain populated statistics at zero balance. | Verify original-account refresh/loading ownership and truthful balance visibility. Treat zero balance, no activity and unverified account independently. Preserve actual empty/error/retry behavior without copying sample statistics. |

Reference nodes:[populated Home](https://www.figma.com/design/w7wZnCbK6WARyEf8tmW3mI/BONDE?node-id=259-5511),[empty Home](https://www.figma.com/design/w7wZnCbK6WARyEf8tmW3mI/BONDE?node-id=399-16005),[header/alternate empty](https://www.figma.com/design/w7wZnCbK6WARyEf8tmW3mI/BONDE?node-id=944-15527). Refresh the live design inspection before implementation; the rows above preserve the recorded audit observations.

## Fix order and acceptance

1. Capture populated, hidden, zero-balance, unverified, loading/stale/error states before editing. Reinspect Figma elements and existing authoritative API data.
2. Fix header and balance geometry/type/decoration, with naturally growing layouts and reachable notification/visibility controls.
3. Fix the compact verification reminder and KYC handoff priority/return, using the existing approved BVN banking journey and Settings/Profile destinations.
4. Verify 320px–600px widths, notched landscape, 150% / 200% text, long names/large amounts and safe areas. Confirm no account data leaks through stale refresh after session replacement or disposal.
5. Show real matching before/after images, record retained product/data decisions and update the audit before the next Home part.

Open design/data decisions:dark compact versus peach promotion conditions; whether a real deadline/daily-change field exists; the precise ACTIVE/empty meaning and visibility convention. The existing audit does not establish a live deadline or a daily-change API contract.

## Later Home parts

Quick-action tiles, Insight/Talk composer, recent transactions and bottom navigation remain separate bounded parts. The current part changes only Home header,balance/reminders and their ownership boundaries. This first part may exercise header notifications and KYC navigation without redesigning their destination segments.

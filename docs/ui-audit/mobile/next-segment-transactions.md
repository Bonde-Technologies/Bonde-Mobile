> Implementation now available:[complete Transactions and Receipts review](segments/26-transactions-receipts-complete/review.html). Original29 plus3 current ownership/history findings. Visual/native/provider sign-off and exact wordmark asset remain pending. Historical proposal below.

# Next segment: Transactions and Receipts

Status: not started. Review Wallet first. All29 existing differences will be handled together on `feat/mobile-figma-ui-remediation` after the user proceeds.

Scope: transaction list/search/filter; detail screens for settled,pending,failed and approval-linked activity; receipts and related actions;loading,empty,error and session/route recovery. Reconcile standalone Figma in-progress frame by node ID before implementation.

Proposed work: compare every state with its Figma reference and preserve a baseline;fix hierarchy,spacing,icons,typography,status colors and receipt composition;wire exact-record navigation,filter/reset/search,owned returns and truthful financial outcomes;verify actual supported copy/share/download actions without invented provider references;check the full11-configuration matrix including200% text,notched landscape and keyboard insets;update audit and show consolidated before/after.

Acceptance: server status and approval status remain distinct;operation IDs never masquerade as transaction IDs;missing receipt fields remain unavailable;duplicate/late taps cannot switch record or account;filters and paging do not resurrect stale rows;native share sheets and live provider settlement remain explicit device/provider checks. No monetary/account mutation will be used for mock verification.

| ID | Area | Recorded gap |
|---|---|---|
| TXN-001 | Transaction background token | TransactionColors.background is #121212 on list, details and receipts. |
| TXN-002 | Search field wording and reference variants | Search transactions is used consistently and the filter remains a suffix of the field in both populated and empty states. |
| TXN-003 | Search field shape and icon sizing | Shared BondeTextField renders a capsule with a noticeably larger search icon; field spacing and width differ at 390px. |
| TXN-004 | Transaction row geometry | Compact shared card uses width 354px, radius 18px, horizontal padding 14.4px, vertical padding 16.2px, leading/text gap 12.6px and border #2C2C2E. Row placement and list spacing differ. |
| TXN-005 | Feed text and status-badge styling | Titles and amounts appear heavier; timestamp typography differs. Status chips are more saturated, with visibly stronger outlines and smaller corner shapes. |
| TXN-006 | Credit feed interpretation | Amount green is based on isCredit, and a status pill is passed for every record including credits. |
| TXN-007 | Filter sheet size and scrolling | Sheet maximum height is 80% of viewport. At 390x844 the lower categories need scrolling while the footer stays pinned; surface, corner radius and vertical spacing also differ. |
| TXN-008 | Date filter wording and initial values | Labels are Start date and End date with DD/MM/YY placeholders when unset, and an invalid-range message is implemented. |
| TXN-009 | Direction defaults and clearing a selection | The default direction is null (neither selected); after choosing a direction, clearing just that criterion requires Reset, which also clears dates/status/category. |
| TXN-010 | Filter buttons and controls | Apply Filter has the shared smaller corner radius and different position; radio sizes, labels and spacing differ. |
| TXN-011 | Empty-state proportions | Panel starts higher and extends lower in the isolated 390x844 view, the content cluster sits lower and the action is wider; font sizes, wrap and illustration scale differ. |
| TXN-012 | Empty-state Make a transfer destination | _makeTransfer pushes AppRoutes.fundWallet, which resolves to FundWalletScreen titled Fund Wallet and starts a deposit flow. |
| TXN-013 | New subscription detail support | TransactionRecord has no new-subscription kind/branch. A PAYMENT carrying subscription facts falls through to generic Payment, description and total, omitting the designed subscription breakdown. |
| TXN-014 | Detail heading, spacing and visible content | Success artwork is reused, but compact typography and spacing change the hero, divider and activity positions. Purchase detail card/footer require scrolling on 844px, and top toolbar/title/back sizing differs. |
| TXN-015 | Detail value weights, rows and dividers | BondeDetailRow uses weight 500 for regular values, producing a heavier value column; label/value widths, line wrapping, row padding and dash appearance differ. |
| TXN-016 | Linked-card icon and panel geometry | TransactionCardPanel uses the selfDestruct PNG (visually a different angled/double-line glyph) for every linked card, including active merchant-locked cards; corners, tile/header sizing and panel padding differ. |
| TXN-017 | Receipt access added beneath details | All detail types append a centered View Receipt text button below the disclaimer, including pending and failed records. |
| TXN-018 | Receipt paper, printer slot and typography | Paper and slot span more of the content width; logo and amount start higher, values render heavier, receipt copy widths and divider spacing differ. Share controls and help footer positions also differ. |
| TXN-019 | Receipt wordmark asset | Receipt uses assets/logo/logo.png; captured orange wordmark has visibly different letterforms from the reference. |
| TXN-020 | Receipt date/time formatting | transactionDate uses DateHelpers.full, producing 16 Oct 2026, 02:30 PM with the current default date format. Profile settings can further change the date format. |
| TXN-021 | Receipt versus selected-record currency | Receipt preserves the selected record currency/amount, so the mocked USD purchase receipt is$349.00 rather than the reference naira sample. |
| TXN-022 | Funding currency inconsistency in artwork | All monetary values use the record currency; an NGN funding fixture renders a naira hero and naira rows. |
| TXN-023 | Provider-fee and receipt expansion states | Model can additionally expose deposit/provider fees, VAT, pending provider-fee confirmation and additional charges. Funding receipts with depositFee or any processingFee can expand to the full activity breakdown rather than the short reference receipt. |
| TXN-024 | Date-filter timezone differs from display timezone | DateHelpers honors the profile timezone, while TransactionFilter.matches uses device-local createdAt.toLocal(). A timestamp near midnight can display on one day yet be excluded when filtering for that displayed day. |
| TXN-025 | Declined status filter interpretation | The model and feed can display Declined, but the Failed filter checks exactly Failed, so Declined records are only reachable through All status. |
| TXN-026 | Help destination and reference completeness | Get help opens an informational Transaction help bottom sheet containing status, transaction ID and Copy transaction ID; it does not directly open a support conversation. |
| TXN-027 | Pending/failed/declined detail and receipt reference coverage | Details and receipts adapt headings/icons, amount labels and security footer for non-success records; sharing remains available. |
| TXN-028 | Metadata availability, dates and historical card facts | Rows only render when metadata strings are supplied; optional card lookup can fill missing snapshots from the current owned-card record. Subscription dates/billing periods are displayed as supplied strings rather than consistently formatted dates. |
| TXN-029 | Reference duplicates and loading/error/search-result designs | Sample data is conditional on metadata.demo. The app additionally implements search-no-results, skeletons, retry and share-error feedback. |

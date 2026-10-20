# Transaction flow

The Transactions tab loads authenticated history from `GET /transactions` and
follows every page before applying search and status filters. This matches card
activity and lets search cover titles, transaction types, merchant and IDs across
the full history. Pull to refresh reloads history. Empty, loading and retry states
use the existing Bonde components.

Home, wallet, card activity and chat checkout links reach
`/app/transactions/:id`. The detail screen fetches that owned record from
`GET /transactions/:id`. View Receipt opens
`/app/transactions/:id/receipt`, which fetches the same ID and supports direct
navigation without requiring an in-memory extra. These routes remain behind the
existing session/passcode gates.

## Display contract

Amounts retain the API's decimal strings, use the transaction currency and derive
credit/debit direction from `type` (`DEPOSIT` is credit). No totals or exchange
rates are calculated. SUCCESS plus APPROVED is Successful; FAIL is Failed;
DECLINED approval is Declined; other combinations remain Pending. Non-successful
receipts say Transaction amount, rather than claiming a settled debit or credit.
Dates display in the device timezone.

Existing transactions work with no metadata. Additional detail fields are read
from an explicit metadata allowlist. Metadata is never dumped wholesale, and
missing fields are omitted rather than filled with reference/sample data.

`metadata.transactionType` selects these optional extended layouts. Producers
should use PAYMENT for subscriptions/purchases and DEPOSIT for credited
reversals/refunds; display metadata does not itself move money or create a
subscription/credit purchase/refund service.

| transactionType | Optional metadata fields |
| --- | --- |
| ONE_TIME_PURCHASE | merchant, item, itemPrice, shipping |
| SUBSCRIPTION_RENEWAL | displayTitle, service, plan, billingPeriod, renewalAmount, nextRenewalDate |
| ONLINE_SERVICE_PAYMENT | merchant, service, bookingReference, serviceAmount, taxesAndFees |
| WALLET_FUNDING | fundingMethod, sender, amountTransferred, fundingFee, fundingFeeRate, totalPaidBySender |
| PURCHASE_REFUND | merchant, originalPurchase, originalTransactionId, originalAmount, destination |
| PAYMENT_REVERSAL | merchant, originalTransactionId, originalAmount, reason, destination |
| PREMIUM_SUBSCRIPTION | merchant, serviceProvider, plan, billingFrequency, planPrice, tax, subscriptionStartDate, nextBillingDate |
| AI_CREDIT_PURCHASE | merchant, package, creditsPurchased, bonusCredits, totalCredits, packagePrice, paymentMethod |
| AI_CREDIT_REFUND | merchant, package, originalTransactionId, originalAmount, destination, creditAdjustment |

Metadata display values are strings; monetary values are unformatted decimal
strings in the transaction currency. Generic transactions optionally show
merchant, item, paymentMethod, bankName, accountName and reason. Full transaction
IDs are always visible and copyable; original IDs are copyable when supplied.

The nine layouts follow the references in `screens/transactions`. Deposits fall
back to Wallet funding; payments with an item or booking reference select the
corresponding purchase/service layout. Totals come from the transaction amount.
`transactionReference` optionally supplies the public, copyable reference;
otherwise the transaction ID is shown. Only `demo: true` shows Sample data.

An optional `card` metadata snapshot contains name, last4, type, origin and status
(the corresponding flat cardName/cardLast4/cardType/cardOrigin/cardStatus fields
are also supported). Only a four-digit last4 is accepted. For linked records
without a snapshot, the detail request reads the owned card and its locks through
the existing card repository. No credential endpoint is used. Missing card data
does not prevent viewing a transaction. Receipt summaries omit the card panel and
full activity breakdown, matching the supplied receipt design.

## Receipt actions

Image export captures the complete receipt card at 2x resolution. PDF export
embeds that same image so the app fonts, currency symbols, status and all details
match. Both open the native share sheet through share_plus; web uses its file
sharing/download fallback. Sharing errors use the global feedback service, and
repeat taps are disabled until sharing finishes. No app-initiated message is sent.

Get help opens contextual guidance and a copyable transaction ID. A support ticket
service/contact destination is not configured in this app; this action does not
claim to contact support. No new backend/schema changes are required. The
subscription/refund layouts appear only when the transaction producer supplies
the corresponding metadata.

## Verification

Transaction tests cover API pagination/identity, search across pages, effective
status filters, errors/retry/empty states, detail-to-receipt navigation and back,
clipboard, rendered PNG/PDF export and long values on a 320px viewport with
increased text size. Native share-sheet delivery still requires a device check.


## Transaction filters

The filter sheet combines optional start/end transaction dates, Inflow/Outflow,
status and category with the search text across every loaded page. Date bounds
include the full selected local calendar days. Reversed date ranges disable
Apply Filter. Dates start unset; no sample dates restrict real history.

Completed means the same settled SUCCESS + APPROVED state shown as Successful
on transaction rows. Failed matches failed records, Pending includes unresolved
approval, and All status also includes declined records. Inflow uses DEPOSIT;
the other existing transaction types are Outflow.

Categories prefer metadata.walletCategory, matching the wallet analytics
contract, with metadata.category as a fallback. Transport includes the existing
TRAVEL code; Bill & utilities includes ELECTRICITY; Dining matches DINING.
Health, Shopping and Groceries match HEALTH, SHOPPING and GROCERIES. Uncategorized
records remain visible with All; category is never inferred from merchant names.

Apply commits the draft, reopening restores the applied values, and closing
without applying discards edits. Reset clears dates, direction, status and
category in the draft; Apply then restores unrestricted history. Search text
stays unchanged by Reset. The filter icon highlights when a restriction is active.


## Shared layout and refresh behavior

The list, detail and receipt screens use BondeScaffold and BondeRefreshable,
including initial empty and error states. Refresh catches API failures so its
indicator completes and a later pull can recover. Returning from a transaction
refreshes the retained list; returning from a receipt refreshes its detail page.
Search and applied filters survive a list refresh.

Spacing, text, icons and receipt geometry use the existing dsW/dsH/dsR/dsSp
helpers. Tablet content and bottom sheets respect BondeMetrics.maxContentWidth;
filter and help sheets stay below 80% of screen height and scroll internally.

The transaction empty state reuses EmptyState with its existing illustration
and BondeButton. Page loading composes the existing SkeletonBox/SkeletonListRow widgets into
list, detail and receipt placeholders; no logo loader is used. Status badges reuse
BondeStatusChip, and detail/receipt rows share BondeDetailRow, extracted from
the existing wallet row. WalletDetailRow delegates to the same shared row.
Clipboard feedback remains centralized through UiFeedbackService.

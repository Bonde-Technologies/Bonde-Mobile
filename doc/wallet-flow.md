> Historical route notes. Current banking routes and financial verification requirements are documented in [live-finance.md](live-finance.md).

# Wallet flow

The Wallet tab and Home's Fund wallet action use the real wallet flow. It reuses
BondeScaffold/AppBar/back button, BondeBalanceCard, BondeButton, BondeTextField,
BondeTransactionTile, the global snackbar, and EnterPasscodeScreen. The PNG
illustrations/actions are registered from assets/icons/wallet/.

## API contracts

- GET /wallet: authenticated user's available balance and wallet currency.
- GET /transactions: paginated owned transactions for wallet activity, pending
  deposits, reserved pending withdrawals, and analytics. Amount sums use integer
  minor units; records from other currencies are excluded from monetary totals.
- GET /wallet/budget: user-scoped monthly budget target, UTC calendar-month
  settled outgoing spend, reset date and owner card allocations. Allocation
  usage is computed from settled payments in this month, not lifetime card spend.
- PATCH /wallet/budget: persists a positive decimal monthlyBudget on the user's
  wallet. It is a planning target; card payment restrictions remain controlled
  by each card's rules. Budget Allocation opens the existing Edit Rules screen.
- PATCH /wallet/transactions/:id/category: saves a supported spending category
  for an owned outgoing transaction. An atomic JSON-key update preserves other
  payment/provider metadata and does not modify balances, amounts or statuses.
- Analytics fetches every page of owned activity and filters calendar weeks
  (Monday–Sunday), months and years in the device's timezone. Bar/donut charts,
  category percentages and prior-period comparisons use settled outgoing amounts
  in the wallet's currency. Searchable category selection persists through the
  API; uncategorized items update after saving.
- GET /wallet/deposit-account: provider-created bank details, currency and expiry.
  Funding amount entry does not itself credit the wallet or invent a transfer ID.
  Credits arrive through the existing provider webhook.
- GET /wallet/banks: supported Nigerian banks from Flutterwave.
- POST /wallet/resolve-account: { bankCode, accountNumber }; displays the verified
  name from the provider before enabling Continue.
- GET /wallet/bank-accounts: accounts saved by the authenticated user.
- POST /wallet/bank-accounts: verifies the bank/account again and saves provider
  names under the authenticated user, deduplicated by user + bank + account.
- DELETE /wallet/bank-accounts/:id: owner-scoped removal.
- POST /wallet/withdrawals: { amount, currency, bankAccountId, narration? } for
  saved accounts, or bankCode/accountNumber for one-time recipients. The backend
  checks saved-account ownership and reads payout details from its own record.
  Decimal money stays a string. Wallet balance is checked before confirmation;
  the server remains authoritative. A successful passcode/biometric check calls
  the transaction callback once. PENDING is shown as in progress; SUCCESS as
  successful; FAIL as failed. A provider acceptance does not imply settlement.

Saved recipients are stored in withdrawal_bank_accounts with a foreign key to
the authenticated user profile and are available across devices. Their owner
comes from the bearer token, never from a client-supplied user ID. The save checkbox can be
turned off to withdraw to a recipient without saving it. Wallet data refreshes
on return from funding/withdrawal, successful withdrawal initiation, and pull to
refresh. Transaction-ID and funding-detail copy actions use the global snackbar.

## Provider setup and validation

Apply the withdrawal-bank-accounts and wallet-monthly-budget migrations
(`pnpm prisma:deploy`) and restart
the backend to enable saving and listing user-linked accounts. Funding,
bank verification and withdrawals need configured Flutterwave credentials. The
local development fallback for agent cards does not simulate wallet money.

Current bank resolution uses Flutterwave name enquiry, with authenticated provider verification in the backend.
Only provider test accounts can be resolved with sandbox credentials.

Automated checks cover API payloads, pagination, exact currency sums, recipient
isolation, funding navigation, searchable banks, provider errors, insufficient
funds, authorization and pending result handling, plus constrained keypad layouts.
Live provider transfers have not been performed. The DB-backed funding e2e run
requires the dedicated local Postgres/Redis test services.

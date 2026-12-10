> Historical audit of an earlier implementation. Current financial operations use Sudo and Flutterwave through `/api/finance`; see [live-finance.md](live-finance.md).

# Agent card backend wiring review

Reviewed 12 October 2026 against the mobile app and backend source in this workspace. This is a source and automated-test review, not a live authenticated provider test.

## Connected paths

`CardsRepository` is registered in dependency injection and uses the authenticated API client, including bearer-token and refresh interceptors. The cards list, detail screen, and create wizard are registered in the app router.

| UI feature | Backend requests | Result |
| --- | --- | --- |
| List, search, status filter, pagination | `GET /cards` | Connected; rules filters run locally over loaded cards. |
| Card details and recent transactions | `GET /cards/:id`, `/locks`, `/merchants`, `/categories`, `/transactions` | Connected. Optional section failures fall back to empty sections; failed lock reads can display Standard. |
| Standard creation | `POST /cards` | Connected; no lock is attached. |
| Self-Destruct creation | `POST /cards`, then `POST /cards/:id/locks` | Stores `SELF_DESTRUCT` with `usageLimit`. |
| Merchant-Locked creation | Create, lock, then merchant requests | Stores `MERCHANT` and allowlist entries; picker suggestions come from a bundled catalog. |
| Time-Locked creation | Create, then lock request | Stores `TIME` with UTC `start` and `end`. |
| Category-Locked creation | Create, lock, then category requests | Stores `CATEGORY` and selected categories with `isAllowed: true`. |
| Budget-Locked creation | Create, then lock request | Stores the monthly limit, top-up/notification preferences, and `BUDGET` config. |
| Pause and resume | `PATCH /cards/:id/pause`, `/resume` | Connected. Controller routes legacy provider-issued cards to provider block/unblock operations; local cards change database status. |
| Destroy | `POST /cards/:id/cancel` | Connected for local and issued cards; server requires zero balance and uses issuer termination for issued cards. |
| Delete | `DELETE /cards/:id` | Available after destruction. Server verifies ownership, cancelled status, and zero balance. Transactions and approvals remain in the ledger. |

## Remaining gaps

1. **Resolved: editing updates the existing card.** Edit Rules now reuses the step 2 controls, preloads the card's current configuration, and saves through `PATCH /cards/:id/rules`. The backend transaction updates the selected lock, limits, preferences, and allowlists together, preserving unrelated locks and usage counters. Details refresh after saving, and the list refreshes on return.
2. **Creation does not issue a spendable provider card.** The wizard calls `POST /cards`, which generates and stores a local card number. Provider issuance lives at `POST /cards/issued` and requires funding and billing details that the wizard does not collect. Mobile funding, withdrawal, and provider transaction-sync operations are also absent from these screens.
3. **Rules are persisted, without an enforcement path.** The reviewed backend stores locks and allowlists, but payment/provider processing does not evaluate usage limits, merchant/category restrictions, time windows, or spending caps. Automatic self-destruction and budget-threshold alerts are not implemented. The issued-card funding path does not consult `allowTopUp`.
4. **Creation is a sequence of independent writes.** A lock/allowlist failure leaves an already-created card behind. Retrying the wizard creates another card rather than resuming or rolling back the partial creation.
5. **Home does not refresh after creation.** The cards list refreshes after the create wizard returns. The home quick action pushes the wizard without refreshing the home cubit on return.

Backend request wiring exists for creation, reading, and editing of every type, but the complete promised card behavior is not implemented. Provider issuance, enforcement, and partial-write recovery during creation still need separate implementation work.

## Validation

- Mobile card suite: 94 tests passed, including repository requests, all six create variants, list/detail loading, and lifecycle actions.
- Backend unit suite: 577 tests passed across 51 files.
- Flutter analysis of the card feature and its tests: no issues.
- No live authenticated API/provider calls or database e2e suite were run.

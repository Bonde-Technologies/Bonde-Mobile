# Card capacity and availability flows

The two references in `screens/card` are creation-capacity sheets. The create
wizard reads `GET /cards/creation-access` on entry and before continuing or
submitting. Free permits one live Standard card and two live rule-based cards.
Cards that are paused still occupy a slot; expired or cancelled cards do not.
Counts cover every owned card, independently of list pagination/search/filters.
A full selected type blocks that type; users can close the sheet and choose a
card type that still has capacity. Excess cards are retained after a downgrade;
no card is deleted, paused or destroyed by checking eligibility.

Create requests carry `ruleType` so the backend reserves the correct slot before
subsequent lock setup. Local creation and first-lock conversion are serialized
on the owner's profile row and recheck capacity within the transaction. Existing
card management, wallet funding and history stay available. The issued-card
endpoint also checks capacity before calling the external issuer.

`GET /cards/:id/availability` checks ownership, expiry, self-destruct usage and
current UTC-month approved successful PAYMENT amounts for the monthly budget.
Per-transaction maximums are not compared with lifetime totalSpent. An actual
checkout refusal for that cap offers card-rule review. Card details show expiry
or usage/budget guidance with links to card history, replacement creation or rule
editing. These notices do not simulate a payment or automatically change status.

View all existing cards resets the Cards filter/search. Card history reuses the
existing responsive Cards screen as a selector that opens each card's history.
Sheets scroll internally, are capped at 80% of screen height and respect the
shared tablet content width. API reads use skeletons and can be retried/refreshed.

Upgrade/Renew opens authenticated card-plan information. Subscription billing,
pricing and payment completion are not implemented in the existing backend, so
this flow never charges, grants Premium or claims a successful renewal.

## Backend deployment

Deploy the backend migration `20261021000100_card_access` before the mobile
update. It adds `profiles.card_plan` (default FREE),
`profiles.card_plan_expires_at`, and `cards.creation_lock_type`. Existing card
rows, balances and histories are retained. Plan fields are trusted server-side
entitlements; the self-service profile API cannot write them. Premium expires
when its stored expiry is reached; no expiry means an ongoing entitlement.
Subscription fulfillment must update those fields when billing is implemented.

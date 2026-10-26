# Live wallets and cards

Build with `--dart-define=BONDE_LIVE_FINANCE=true` to route the wallet, cards,
creation, funding, withdrawals, rule editing and approvals to the live finance
flow. The server's `/finance/overview` is authoritative for programme availability.
Network failures never fall back to sample balances or locally generated cards.
Existing development builds retain the old flows; the production API rejects
legacy financial mutations, so deploy a matching app version before rollout.

NGN available funds, card allocations and holds appear separately. Identity setup
collects legal identity/billing details and completes Safe Haven's identity OTP.
The app shows the real receiving account only after provider creation. Withdrawals
select a bank by name and resolve its account holder before passcode confirmation.
Sensitive requests and responses under `/finance/` are excluded from HTTP logs.

Every financial command is reviewed with its fee and confirmed using a server-
verified passcode. A command and idempotency key are retained in encrypted storage
through uncertain network outcomes and across restarts. Use the same action to
recover the same operation; a different command waits for its outcome. Provider
acceptance remains processing until the backend confirms the final result.

Merchant-locked cards select identifiers from the user's verified activity.
Category choices use the server's conservative MCC mappings. Time windows are
submitted in UTC. Approved purchases require a checkout retry within five minutes;
approval does not override hard card rules or available allocation.

Card details use Secure Proxy in a restricted WebView. No native JavaScript
channel reads the provider iframe. The view closes after 90 seconds and when the
app backgrounds. Validate the provider's iframe origins and real-device rendering
before production; platform WebView support is required.

USD balances are represented separately, but USD cards, loading/unloading and
conversion remain unavailable until Sudo's complete programme is verified. No
estimated or inverted FX rate is used. Physical cards and ATM access are excluded.

See `Bonde-Backend/docs/sudo-safehaven.md` for backend setup, worker scheduling,
provider validation requirements and the release boundary.

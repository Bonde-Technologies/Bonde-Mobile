# Wallets, banking and programmable cards

The existing screens use Sudo and Safe Haven through the backend finance module.
There is no alternate finance hub, build flag, alternate payment-provider client or sample
financial write path. Provider availability comes from server capabilities.

- Home and wallet show the NGN ledger balance. Card allocations and held funds
  remain separate. Monthly insights use settled live activity for the current
  UTC month rather than lifetime card spend.
- Wallet → Banking & activity handles legal identity, Safe Haven identity OTP,
  provider account details, operation status and interrupted action recovery.
- Fund Wallet displays the verified permanent NGN Safe Haven deposit account.
- Withdraw resolves the recipient, displays the configured fee, and binds the
  exact amount, fee and destination to a server-verified passcode proof.
- Create Card submits one complete Sudo issuance request and its rules. The
  review confirms the issuance fee; a fee change requires another review.
- Card Details allocates funds, returns available funds to the wallet, changes
  rules, pauses/resumes and closes cards through finance commands. Provider
  lifecycle results can remain processing; refresh for the confirmed state.
- Card credentials open in Sudo Secure Proxy using a scoped session. The native
  app never receives PAN or CVV. Backgrounding and timeout close the display.
- Approval Center and Approval Detail show card authorization requests. Approval
  grants one matching merchant retry within five minutes; it cannot override a
  hard rule or insufficient allocation and does not itself complete a purchase.
- Approved chat purchase proposals open card preparation. The user completes the
  purchase at the merchant checkout with a funded virtual card. Provider events
  supply actual transaction status and receipts in activity.

Financial commands retain their command and idempotency key in encrypted storage
until the server confirms the result. Lost responses must be recovered using the
same operation. A different action waits for the previous action's outcome.

Merchant restrictions use identifiers from the user's provider-verified activity.
Category restrictions use the backend MCC mapping. Time windows use UTC.
USD issuance, funding and conversion remain disabled until programme validation.

Release the matching backend and app together. Apply the ledger migration,
configure the scheduled worker and provider callbacks, and validate sandbox
issuance, deposits, allocation, purchase authorization/capture, refund, withdrawal,
reversal and interrupted request recovery before enabling customer access. See
`Bonde-Backend/docs/sudo-safehaven.md` for provider setup and activation gates.

Profile verification and the home verification banner now use the same Safe Haven
onboarding, with BVN or NIN as supported by that programme. The previous standalone
identity verification client is removed. The dashboard cache uses a new namespace
so sample balances from older app versions cannot be hydrated into this flow.
Internal card allocations and returns do not count as spending in analytics.

Bank verification uses Safe Haven identity OTP before Sudo cardholder setup. Separate
Termii SMS verification is not required. An email-verified session and contact phone
in international format are required. Safe Haven sends the code to the phone linked
to the BVN/NIN; the app-phone verification flag remains unchanged. A confirmed bank
account stays visible if card setup needs a retry. Refresh/reconcile an uncertain
account creation before retrying it.

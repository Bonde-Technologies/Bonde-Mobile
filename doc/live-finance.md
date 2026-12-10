# Live finance: Flutterwave + Sudo

The backend uses Flutterwave for hosted BVN consent and verification, permanent NGN deposit accounts,
withdrawals and bank-transfer checkout. Sudo issues cards; the ledger and passcode proofs
remain authoritative. Banking setup requires explicit consent and does not use an app SMS OTP.

The app displays verified bank/account details, waits for asynchronous setup, and uses matching
verified identity details for Sudo cardholder creation. Wallet payment remains available for
AI credits and Premium. Hosted checkout is restricted to the Flutterwave checkout host; returning
to the app triggers server reconciliation and never grants credit on its own.

Data and TV vending is disabled until a replacement supplier is configured. Existing receipts
remain readable. Historical provider records are preserved and cannot be relabeled as current.

Provider secrets belong only in the backend manifest. Mobile `.env.vercel.json` retains its
existing main API URL; no payment-provider keys are placed in the app.
See `Bonde-Backend/docs/flutterwave-sudo.md` for activation gates and cutover checks.

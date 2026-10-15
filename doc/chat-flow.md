# AI chat flow

The home chat card opens `/app/chat`. Sending a request from home opens the same screen with the request as its initial message. History is at `/app/chat-history`; existing conversations open `/app/chat/:chatId`.

## Display and actions

- One product renders its full review card inline. Approving it opens the existing passcode/biometric flow, records approval and opens payment preparation.
- Multiple products render a compact list. Selecting a row opens that exact product in a review bottom sheet using the same full card widget.
- Modify pre-fills the composer. Cancel records a declined decision before approval. Approved items offer Continue to payment so checkout can be resumed.
- Feedback uses the global snackbar. Voice input is not integrated.

## Backend contract

All requests use the existing authenticated API client:

| Endpoint | Purpose |
| --- | --- |
| `GET /chats?q=...&page=...&pageSize=100` | Search and paginate owned conversations |
| `POST /chats` | Create a conversation |
| `GET /chats/:id/messages` | Paginate conversation messages |
| `POST /chats/:id/messages` | Save the user's message |
| `POST /chats/:id/respond` | Generate or retrieve the reply to `{ "messageId": "..." }` |
| `POST /chats/:id/messages/:messageId/items/:itemId/decision` | Record `{ "decision": "APPROVED" }` or `DECLINED` |

Assistant message content contains a JSON envelope:

```json
{
  "version": 1,
  "replyTo": "user-message-uuid",
  "text": "Here are the matching options.",
  "items": [{
    "id": "server-generated-item-uuid",
    "title": "Product title",
    "merchant": "Merchant name",
    "amount": "49.99",
    "currency": "USD",
    "authorizedLimit": "50.00",
    "imageUrl": "https://merchant.example/product.png",
    "specifications": { "Color": "Black" },
    "approvalId": "server-purchase-approval-uuid",
    "decision": "PENDING"
  }]
}
```

`imageUrl`, `authorizedLimit`, `specifications`, and `approvalId` are optional. An item without an approval request cannot be approved. Plain assistant text remains supported; user-authored JSON cannot render actionable product cards.

### Payment preview modes

Each item can additionally include a `preview` object. Its required `mode` selects the layout in both the inline card and selected-item review sheet. Items without a preview retain the original product specifications layout. No mode selector or sample purchase data is inserted into the user flow.

| Mode | Preview fields |
| --- | --- |
| `RETAIL` | `selection` (string map), `delivery`; item `specifications` supply material, fit and other details |
| `FLIGHT` | `flightNumber`, `stops`, `duration`, `departure`, `arrival`, `travellers`, `baggage` |
| `SUBSCRIPTION` | `plan`, `attributes` (string map), `billing`, `period`, `recurringAmount`, `renewalDate`, `renewalTerms`, `autoRenew` |
| `SOFTWARE` | `plan`, `seats`, `features` (string array), plus the subscription billing and renewal fields |

All modes support optional `subtitle` and `breakdown` strings. Flight endpoints contain `code`, `airport`, `date`, `time`, and optional `note`. Endpoint dates and times are display strings in airport-local time, including the timezone; the client does not convert them to the device timezone.

For example, a software item may include:

```json
"preview": {
  "mode": "SOFTWARE",
  "subtitle": "Recurring software license",
  "plan": "Pro • individual plan",
  "seats": "1 seat",
  "billing": "Monthly",
  "period": "20 Oct–19 Nov 2026",
  "recurringAmount": "15.00",
  "features": ["Premium templates", "1 TB cloud storage"]
}
```

The item `amount` remains the payable total and the amount checked against the server approval. `recurringAmount` is display metadata in the item's currency and never replaces that total. The UI requires renewal acknowledgement before enabling approval for subscription/software previews with `autoRenew: true`; this is a local review acknowledgement, not a recurring payment mandate. Recurring billing execution is not integrated.

The backend validates modes, nested flight endpoints, bounded display fields, string maps, feature lists and positive recurring rates before persisting an assistant reply. Preview metadata survives decisions and reopening chat history.

Failed reply generation preserves the user's message. Retry targets that existing message, and the server returns a persisted reply when one already exists. Decisions validate ownership, approval association, amount, currency and any supplied spending limit. The client sends item identity and decision only.

## AI integration status

The backend's `ChatAgent` is an integration boundary. Its default implementation returns HTTP 503 with a friendly unavailable message. No production sample results, external AI provider, merchant search, or checkout execution are configured.

Recommended next integration: an OpenAI adapter with structured responses and server-side tools for merchant search. Merchant APIs must confirm current prices and availability. Trusted backend tools should create purchase approvals and enforce spending rules; the model must not invent approval IDs or perform payment execution directly. Approval recorded through this flow is not evidence that a payment succeeded.

Tests cover home navigation, reply retries, single and multiple result layouts, selected-item identity, local authentication before approval, decision errors, history search and narrow layouts. Backend tests cover ownership, response validation, retry persistence and approval matching.

## Payment preparation and checkout

After approval, the user can create a one-time card or select an existing Agent Card. One-time setup displays the generated name, merchant restriction, maximum spending limit and one-use limit before continuing. Existing cards come from the authenticated cards API; expired/inactive cards are excluded and their shared card faces use variants derived from their actual locks.

The screen uses `assets/icons/chat/payment_image.png`. Checkout progress is polled from the backend every three seconds while the screen is open. Polling stops on terminal status, an error or disposal. Cancellation waits for the backend outcome. Closing a screen does not claim that a pending payment was cancelled.

| Endpoint | Purpose |
| --- | --- |
| `POST /chats/:id/messages/:messageId/items/:itemId/checkout` | Start with `{ "method": "ONE_TIME" }` or `{ "method": "EXISTING", "cardId": "..." }` |
| `GET /chats/:id/messages/:messageId/items/:itemId/checkout` | Resume/check the same checkout |
| `POST /chats/:id/messages/:messageId/items/:itemId/checkout/cancel` | Request cancellation and return confirmed provider status |

Responses include `transactionId`, `status` (`PREPARING`, `PROCESSING`, `SUCCESS`, `FAILED`, `CANCELLED`), `method`, `amount`, `currency`, `merchant`, and optional `cardId`, `cardLast4`, `reference`, `completedAt`, `oneTimeClosed`. The backend checks chat/item/approval ownership, approval status, quote and selected card eligibility. Method selection is claimed under a transaction row lock and preserved in transaction metadata without replacing other metadata. Repeated start requests check the existing attempt instead of issuing another card or charge.

The success sheet uses `assets/icons/chat/payment_success.png`. Only reconciled transaction SUCCESS may produce a paid receipt. The one-time closure notice appears only after the actual card is CANCELLED. Done/close returns to chat; View Receipt opens the existing transaction detail route. Transaction ID copying uses the clipboard and global feedback.

**Integration boundary:** `ChatCheckoutGateway` defaults to a 503 unavailable response before creating a checkout claim. No real merchant checkout or one-time issuance adapter is bound yet. A production adapter must issue a real merchant-restricted, one-use card, enforce all card rules and wallet constraints, use the transaction ID as its stable idempotency key for issuance/payment/recovery, reconcile through the real payment pipeline, and close a one-time card after success. The existing local development card fallback is not a live payment issuer. The screens are complete and tested with injected test gateways; production never simulates success on a timer.

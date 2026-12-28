# Consolidated current-state inventory

Baseline `269cf1d`, 2026-12-27. Completed before production edits. 104 Screen/Sheet/Page/Shell widget declarations across all app features, 29 fresh capture families and the 492 historical findings are indexed in [inventory.json](inventory.json). This is a source/state inventory, not a claim of exact pixel or native acceptance for every state.

## Confirmed combined corrections

- **PRF-055 Credit pack selection**: Cards lack keyboard/radio semantics; refreshed catalogue can leave stale selection actionable; no dedicated empty state. Panel tint/spacing need match owning pack frame. Semantic, focusable radio cards with selected outline, catalogue-valid Continue and empty guidance; use existing Profile panel color.
- **PRF-056 Billing returns**: Billing, credits and plan parents do not refresh after nested purchases or billing-email edits. Await owned navigation then refresh parent authoritative summary/catalogue.
- **PRF-057 Manual renewal**: EXTERNAL_MANUAL row invokes automatic-subscription cancellation endpoint. Read-only manual-renewal guidance; persistent cancellation uncertainty with read-only summary recovery.
- **PRF-058 Purchase outcome recovery**: Cancel response is ignored and current order cleared even when server returns SUCCESS; Change retains cancelled ID; transient errors disappear. Validate latest and cancel responses; retain terminal outcomes and IDs on uncertainty; persistent read-only status recovery and busy controls.
- **PRF-059 Hosted checkout**: Unawaited WebView setup/load has no caught failure/timeout; queued opening captures ownership only after mount; no explicit recovery action. Capture opening session lease; await bounded setup, conceal on retire/cover/background, handle errors with return-to-purchase action; strict return origin.
- **PRF-060 Billing history recovery**: Pending-order cancellation has no selected current status recovery; terminal records without receipt are inert. Related-pattern selected-order sheet with safe read-only refresh, explicit pending cancellation, persistent unknown state and correct terminal status.

## Visible design and contract exceptions

- Orange splash selected by user; email-only login; legal links use website.
- Email verification uses 4 digits and phone uses server-required 6; reference labels/copy are inconsistent.
- Biometric illustrations never establish authentication. OS prompt, enrolled modality and authoritative server enrollment govern results.
- BVN is active, NIN explanatory; existing bank endpoint requires legal details and Flutterwave consent, as approved.
- AI uses supported assisted merchant/bill checkout; retail auto-checkout/account linking integrations unavailable. Inter Medium substitutes unavailable PP Neue York.
- Agent Cards remain separated per user instruction. PAN/CVV stay protected rather than matching exposed Figma sample values.
- Amounts, credits, entitlements, fees and availability come from API; reference per-credit arithmetic is inconsistent.
- Bank transfer and wallet are supported billing methods; Figma new-card/account payment integration is not invented.
- Loading/error/empty/recovery, secure hosted display, merchant setup, avatar and service/support extensions follow related design patterns where no exact dedicated frame was identified.
- Light theme and responsive reflow extend dark fixed-size frames; no claim of dedicated Figma approval for every extension.

## Acceptance boundaries

- Physical Android/iOS native acceptance is not established by widget fixtures.
- Live provider outcomes, delivery and permissions require authorized acceptance.
- Signing, association publication, deployment and stores are deferred.

Additional baseline-confirmed shared gap **PRF-061**: Geist lacks U+20A6; Inter includes it. Add an explicit bundled glyph fallback. This was identified from the collected pre-change captures and source/font tables before editing the theme.

# Secure card display and return

Implemented on `feat/mobile-figma-ui-remediation`, baseline `a5b59e2`. [Before/after gallery](review.html) · [checks/provenance](review.json) · [remaining mobile gaps](../../remaining-pre-release-gaps.md).

The owning flow is Card Details → explicit Reveal → passcode → scoped provider session → concealment → originating Card Details. All provider controllers, tokens and card resources used for these checks are synthetic. No real card data was revealed or copied. Signing, store configuration and deployment remain deferred.

## Confirmed fixes

- **CARD-044 — bounded loading and recovery:** await and catch WebView setup/load failures; provide loading feedback and a 20-second host-load timeout. Main-frame, subframe and a non-sensitive script-failure flag conceal the provider view, clear its DOM and show an explicit return action. Late callbacks cannot restore a failed/closing view. Retry returns through Card Details for a new authorized session; it never reloads the old token automatically.
- **CARD-045 — opening owner and deadline:** carry the opening account/revision lease into the queued destination. Validate the returned token, provider identity and sandbox/production environment before mounting. Capture the local 90-second privacy deadline before requesting the token; native and document expiry respect the remaining time. Ancestor-route overlays, backgrounding, session replacement and Back conceal the display; late initialization cannot load the token after departure.
- **CARD-046 — state presentation and return:** use the existing rounded dark card patterns for loading, failure and hidden states, with readable guidance and scrolling actions. Refresh the originating card after an owned return and explain normal closure or expiry. Remove only the secure route after bounded native clearing; a hidden root view has a working Cards destination.

The existing masked-face, explicit passcode, provider-only PAN/CVV, restricted navigation/CSP and no automatic clipboard-copy contracts remain. CARD-006/007/008/035/038/040 carry scoped follow-ups. All **481 prior canonical finding objects remain exact**; three new findings bring the historical ledger to **484**, not a count of current unfixed defects.

## Design and provider boundaries

[Card Details(Self-destruct), 631:51892](https://www.figma.com/design/w7wZnCbK6WARyEf8tmW3mI/BONDE?node-id=631-51892) was inspected at 390×847.36, 16px radius and #141313 background, with vertical scrolling. It is the exact owning-screen reference. The temporary secure-provider screen and its asynchronous states remain app-only related-pattern extensions. The sample full PAN/CVV artwork does not authorize moving sensitive provider data into ordinary Flutter card faces. Dedicated secure-display design and user visual acceptance remain open.

The backend verifies passcode and app-card ownership, returns a scoped token and the external provider card ID, and uses `Cache-Control: no-store`. It does not supply explicit token expiry metadata. The request-bound 90-second deadline is a local privacy limit; it does not establish the provider token's actual TTL.

Host-document completion does **not** establish that the provider fields loaded successfully. The view explains how to recover if fields remain blank. Real SDK readiness/error behavior, token expiry, provider copy controls and enlarged text inside cross-origin fields need authorized provider/native acceptance. The failure channel accepts only `failed`; it carries no PAN/CVV, token, navigation or payment intent. A page-resource error does not certify complete coverage of provider business errors.

## Evidence and responsiveness

Both phases render the actual archived/current Flutter screens with bundled Geist, Inter, MaterialIcons and SDK Roboto. Native Android Roboto is supplied for otherwise unspecified Material button fonts in **both** capture themes, avoiding test-only Ahem squares. The archived bodies retain import relocation only; exact source and capture hashes are recorded. The provider area is a **clearly labeled synthetic placeholder**, not a screenshot of real provider fields. No native PAN/CVV appearance is claimed.

Eleven configurations cover 320/360/390/414/430px phones, 568px landscape, 600px foldable width, side-notched landscape, 100–200% host text and a 300px keyboard inset. Top/lower images are complete viewports at different scroll positions. Return controls must be reachable and hit-testable. The passcode portion uses real keyed controls and normal scrolling on compact screens; no callback bypass is used for capture authorization. OS status bars, keyboards and native cross-origin fields are not rendered.

Four baseline assertion failures reproduce missing loading, subframe-error, explicit return and timeout recovery. Current regression coverage includes initialization failures, late callbacks, request deadlines, queued sessions, root overlays, expiry, Back, repeated lifecycle events, root recovery and refreshed Card Details with closure/expiry feedback. `review.json` records final counts, analysis and the local development APK result. A debug build is not release-signing verification.

## Remaining acceptance and next proposed segment

C02 remains partial. Dedicated secure-provider designs, user visual approval, physical Android/iOS WebView behavior and actual provider outcomes remain open; C03/C04/C05 and INT-009 are not closed. No signing verification, store publication, push or deployment was performed.

**Next proposed: Profile media and avatar handoffs**, as one complete owning flow: profile entry, source selection, preview/crop, upload progress/failure, cancellation, account/session ownership and return with refreshed profile. Compare retained Profile Figma patterns before calling further differences confirmed, and check compact/landscape/keyboard/large-text layouts. Use synthetic files and APIs. Actual gallery/camera/crop permissions and storage delivery remain separate acceptance. No work on that next segment is included here.

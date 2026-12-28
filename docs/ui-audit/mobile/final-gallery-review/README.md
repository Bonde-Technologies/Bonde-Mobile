# Full gallery review: evidence and scope

[One live remaining checklist](../remaining-mobile-checklist.md) · [Review snapshot](review.json) · [Every family/widget/history record](coverage.json) · [Original full gallery](../segments/39-consolidated-final-mobile-fix/review.html).

This is a review of baseline `b412266`, not another implementation segment. No app source, tests, native configuration, website, signing or deployment was changed. The previous implementation evidence remains intact.

The review found 8 fix/evidence groups. Most consequential: Agent Cards still overlap 32px despite the earlier separation claim; pack typography/actions/surfaces remain compacted relative to exact Figma tokens; compact large text breaks headings and financial amounts into fragments; the checkout recovery screenshot has unreadable button glyphs and an unrepresentative root-route fixture. Fourteen grouped app-only/adapted visual approvals, six native/provider validation groups and three deferred release gates remain in the same checklist.

## Measured evidence

Fresh read-only Figma inspection selected the actual text/component layers, not only whole frames:

| Reference | Measured tokens | Local evidence |
| --- | --- | --- |
| Signup heading 165:5651 / copy 165:5652 |Geist 30/700 and 14/400|[Heading](reference/signup-heading-inspector.txt),[copy](reference/signup-copy-inspector.txt)|
| Signup action 165:5672 |56px height,16px/600 label,28px radius|[Frame](reference/signup-button-frame-inspector.txt),[text](reference/signup-button-text-inspector.txt)|
| Home balance 259:5527 |34px/900,144px card,20px radius,24px vertical/16px horizontal padding|[Text](reference/home-balance-text-inspector.txt),[card](reference/home-balance-card-inspector.txt)|
| Pack heading 1812:28704 |28px/700|[Inspector](reference/pack-heading-inspector.txt)|
| Selected pack 1812:28700 |127px height,20px padding,16px radius,6px gap,#FF4B00 border|[Inspector](reference/pack-selected-card-inspector.txt)|
| Unselected pack |147px height,16px gap|[Inspector](reference/pack-unselected-card-inspector.txt)|
| Pack primary action 1811:28389 |56px height,16px/600 label,28px radius,#FF4B00 fill|[Frame](reference/pack-action-frame-inspector.txt),[text](reference/pack-action-text-inspector.txt)|

[Current widget measurements](component-measurements.json) were collected with the actual widgets, real bundled fonts and synthetic owner/API state. Home is measured under a representative top-aligned parent, not a root widget forced to screen height. The diagnostic harness only records geometry; it does not alter production styles or make provider requests. Its [final run](component-measurements-final.log) passes.

## What was inspected

- All 617 standard-size gallery entries via 21 contact sheets, linked individually in [contact-index.json](contact-index.json).
- 76 compact/200% state samples via 3 sheets in [compact-contact-index.json](compact-contact-index.json).
- Full-resolution card list, Home/Wallet amount wrapping, biometric heading fragments, checkout error and receipt concerns.
- Fresh Figma layer measurements above, prior owning/reference images and the existing source/state/contract audit.
- The previous full 11-configuration geometry/flow evidence is referenced, not rerun or promoted to pixel-level approval. Not all 6541 variants were manually pixel-compared.

A receipt logo partly offscreen in a scrolled capture was checked at full resolution; it is clipped scrolling content, not evidence that the resolved Bonde wordmark regressed. The shared Brand.primary already matches #FF4B00. Signup and Home’s sampled font/action/card metrics already match. These are deliberately not inflated into new fixes.

Scoped This page searches: Billing history returned two text layers; Support ticket returned no results; generic ticket returned icon/group matches in the visible results. These searches do not prove the global absence of dedicated alternate-named frames. Existing exact dark Appearance, Language and Notifications frames remain owning references; light/recovery/crop/provider extensions still require explicit acceptance.

## Preservation and boundaries

The 499 canonical historical findings are retained verbatim. New FGR review IDs group observations and refer back to existing history; approval/validation/deferred groups are not new defect counts. The single Markdown checkbox list is authoritative; JSON files are a dated snapshot and traceability index.

No Figma document content was edited. No real account/provider/payment action, OS permission change, signing verification, association publication, push, merge, store action or deployment was performed. Signing and deployment remain deferred.

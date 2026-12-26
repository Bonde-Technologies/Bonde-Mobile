# Biometrics result sheets — implementation review

Status: implemented, awaiting visual review. [Before/after gallery](segments/07-biometrics-results/review.html) · [Exact checks/limitations](segments/07-biometrics-results/review.json).

BIO-014–019 and the actual-result background alignment BIO-022 are implemented. BIO-035 was reproduced: two Retry callbacks invoked twice and removed the underlying scan route. One-shot/current-route settlement, completed-transition callbacks and a scan-owner Back guard address it. New BIO-036/037 cover accessible/inset-aware controls and callback ownership/timing.

The generic failure message still needs native outcome classification (BIO-023). Native capability/prompt and enrollment reconciliation remain pending.

Next: [Detailed native plan, starting with capability and error states](next-fix-biometrics-native.md). Review before proceeding.

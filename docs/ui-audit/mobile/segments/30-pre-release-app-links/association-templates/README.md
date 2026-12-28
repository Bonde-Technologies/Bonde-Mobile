# Unserved association templates

These are documentation-only templates, not files in the website public directory or route handlers. Do not deploy placeholders. Signing verification remains deferred; no debug certificate is authorized on www.

After the actual public Android app-signing SHA-256 and Apple application identifier prefix are verified, fill copies and review them. Host the resulting files at the approved www HTTPS well-known endpoints directly with JSON content types. Keep AASA components and native/Flutter/website exact-path scope in sync. The Android manifest already limits this initial scope to eight exact paths. No apex/staging/custom scheme/HTTP or auth/payment/provider callback is claimed.

There is no release-signing, Team ID, provisioning, credential or deployment change in this preparation. Actual OS verification and signed iOS capability/profile validation remain pending. Store publication is not required for local preparation and is outside this task.

# Splash and Onboarding — completed implementation review

Orange Splash retained. Remaining code gaps are addressed; updated images are ready for visual review. Open [review.html](review.html) for before/after comparisons at nine viewport/text/safe-area configurations and actual Android emulator captures.

The gray caption was replaced with readable white text on a subtle backing, with5.51:1–8.10:1 endpoint contrast. Entrance is1.2 seconds after first frame; reduced-motion skips animation; completion is safe/exact-once and cancelled after disposal. System Back now steps through later onboarding pages, and carousel navigation respects reduced motion.

The illustration accurately keeps Approval Center. Figma's Funding History heading over approve/decline content is recorded as a reference copy error; the bitmap and real app feature were not renamed.

63 current widget/capture checks passed, including nine configurations, plus7 Android native entry-preview checks. Static analysis passed. The normal full-app Android debug build also passed using lib/main.dart, and standard APK output contains the full app. Native cold-start entry, OS bars/insets, Next, system Back, Skip, Sign Up and Login were verified on an Android17/API37 emulator. Preview destinations are stubs, with no account/backend operations. iOS runtime, physical-device checks and release/full-app live startup performance remain unverified.

Native gradient is generated from the same Flutter token; regenerate using `bash tool/regenerate_entry_splash.sh` from the mobile package. Android12+ system-splash constraints remain platform controlled. NormalTheme uses the orange launch fallback before the first Flutter frame.

Three additional flow gaps,ONB-012,ONB-013 andSPL-008, were added and implemented: system Back, reduced-motion navigation and slow session restoration. All387 original records were preserved;390 records are now tracked. Current visual approval remains pending.

[Next segment: Login & Signup gap list](../../next-segment-login-signup.md). No Login/Signup implementation has begun.

Final regression:105 entry/router/gate tests passed, including a reproduced slow-restore case. The completed Splash waits for session resolution; the existing auth guards are unchanged. The normal Android debug app was rebuilt after this fix.

# Splash and Onboarding — visual review

Status: awaiting user visual review. Orange Splash selected by the user.

Open [review.html](review.html) for all four screen comparisons and seven viewport/text configurations. The screenshots use real assets and Geist with matching viewport/safe-area/text settings before and after. They are widget renders, not device screenshots.

15 original findings have changes implemented pending review. SPL-007 has the fake indicator removed but needs native verification; SPL-006 timing and ONB-008 artwork remain open. Two additional review items track orange-caption contrast and native launch transition. Original findings are retained in the master audit.

Latest final layout capture/entry run:46 checks passed. Final responsive geometry/reachability run:14 checks passed. Static analysis: no issues. An earlier entry/router matrix run passed123 cases; these runs overlap and must not be summed. Native launch generation completed; no device cold-start validation was performed.

The seven configurations cover320×568,360×640 with150% text,390×844,414×896,430×932 with200% text,568×320 landscape and600×960 foldable-width. Portrait actions at normal text remain visible; enlarged text and landscape can scroll, without suppressing text scaling. Sign Up, Login, Next, Back and swipe behavior are covered by the entry checks.

Before capture source snapshots and the reproducible capture harness are in[harness](harness/). Native launch remains a solid orange startup surface; Flutter owns the gradient/logo animation. No later app segment has been changed.

# Support ticket details and contact handoffs

2026-12-27 · `feat/mobile-figma-ui-remediation` · baseline `93ee141`.

[Before/after gallery](review.html) · [checks and provenance](review.json) · [finding changes](changes.json) · [remaining gaps and next proposed segment](../../remaining-pre-release-gaps.md).

Figma Help & support **1764:23289** specifies search, four FAQ topics, popular questions, an in-app Contact support action and privacy advice. The inspected frame is 390×1046 hug, minimum847, radius16 and #141313. Its browser screenshot, inspector and profile-layer inventory are retained in `reference/`. No dedicated ticket/form/reply frame was identified in that inventory. These additional states use the established profile panels, typography, actions and owned-request patterns; dedicated design and user visual acceptance remain open.

| Area | Confirmed fix |
| --- | --- |
| Contact creation | Explicit Send request opens the server-returned UUID. Feedback appears from the owning page with the app font. An acknowledged response without a usable identity returns to requests with feedback rather than inventing a destination or resending. Cancel sends nothing. |
| Validation and draft | Trimmed subject3–255 and message5–4000 code-point limits match the API; reply1–4000. Sending freezes the submitted inputs. Failed drafts remain editable and validation/error feedback stays visible. |
| Ticket details | Selectable source request ID, status, created/updated dates and message bodies, with clear sender/date hierarchy. Empty, resolved and unavailable-status states are explicit. Resolved requests offer Contact support. Direct Back returns to Help before Home; pushed Back preserves the normal stack. |
| Reply outcome | POST acknowledgement produces Reply sent before refreshing. A failed read retains separate sent feedback; Try again only reads and does not resend. Send failure keeps the draft and a persistent inline error. |
| Help availability | A history failure has its own retry and no longer removes FAQ, search or Contact support. Empty request history is explicit. |
| Account ownership | Profile pages capture their opening enrollment revision before reading. A same-account replacement retires old data and pending reads. An open contact form hides old draft controls when its opening action retires; a late create cannot hand off into the next account. Existing repository/action fences remain. |

PRF-044–046 record new contact,conversation/recovery and history-isolation gaps. PRF-034/040/041 carry scoped reference/ownership follow-ups. All475 prior canonical objects remain exact;478 historical findings are tracked. This does not make478 current unfixed defects or close the full mobile audit.

Four tests reproduce the old contact handoff,history outage,transient reply error and same-account read gaps against archived baseline source. The final affected suite has324 passing Profile,routing and notification tests,including17 new Support regressions. Production/affected-test analysis is clean and the local development APK builds. The gallery contains208 before and208 after viewport PNGs;107 capture cases per phase pass,plus final standard/large-text404 captures. The capture matrix includes open/pending/resolved/empty conversations,Help/history,form and acknowledged creation,send failure,successful send with read failure,and loading/error/missing-request states. Every current send control is checked for hit-testability in the corresponding lower viewport.

Eleven configurations cover320/360/390/414/430px portrait,568×320 short landscape,notched844×390 landscape,600×960 foldable,100–200% text,safe areas and keyboard insets. Captures use real archived/current Flutter widgets and bundled fonts with identical synthetic API fixtures. Top/lower images preserve full viewports;offscreen scroll content is not clipped layout. System bars/real keyboards,physical/iOS behavior,real support delivery and the admin reply lifecycle remain native/backend acceptance work.

The inspected design supports in-app contact. No email,telephone or external contact destination is added or guessed. Tests intercept all API calls;no real support request or reply was sent. Release signing verification,store setup,association publication,push and deployment stay deferred. Backend,website,native configuration and dependencies are unchanged.

Reproduction commands and checks are in `review.json`. Run the before/current capture harnesses with Flutter test;current uses `--dart-define=PHASE=after`. Baseline reproduction intentionally fails the four named assertions;the current suite must pass. `harness/package_evidence.py` packages original PNGs into the gallery/manifests and comparison sheets. `verify_evidence.py` verifies baseline bodies,source/reference/capture hashes,audit preservation,checks and scope.

Next proposed segment: Merchant setup and confirmation from Card Details. Reconcile intended identity,unknown/pending/confirmed states,evidence,explicit consent,Back/retry/account ownership and responsive layouts. Provider enrollment and real declined-checkout evidence remain separate acceptance work. No changes to that segment were made here.

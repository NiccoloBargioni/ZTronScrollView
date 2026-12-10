---
name: feedback-parity-without-appeal
description: "The user refuses fixes that cost native behaviour elsewhere (SHEET-s3's pager cost, D74); exact ScrollView parity; if pure SwiftUI can't, evaluate Introspect / reflection / UIKit at 100 % coverage, scoped to the one case; private API: build the public route, document the private one (D77)"
metadata:
  node_type: memory
  type: feedback
  originSessionId: 30ead14a-de7f-421e-96de-bf3e670d705e
  modified: 2026-11-03T22:51:39.120Z
---

On 2026-11-02 the user refused SHEET-s3. It made the pan exclusive from iOS 18 for vertical views, which fixed 18.x sheets but stopped a native `TabView` page pager from turning on 18.x. The user's words: "Parità con ScrollView. Esattamente stesso comportamento senza appello." This is recorded as D74 in Orchestration.md. D31 (UIKit observer on 15–16) and D60 (opt-in UIKit pan for two scenarios) follow the same pattern.

On 2026-11-03 (D77, item 29) only a PRIVATE `CALayer` key gave exact 17+ parity on 15–16; the public route (scoped UIKit probe + public flag) fixed the item but left three older 15–16 blend differences and a per-frame cost. The user: "Go public route but documents the exact route strategy in case one day someone wants to change this".

On 2026-11-03 (D76) the user accepted the scoped UIKit raster engine for a crisp `.keepTextMagnified` header. It lives in `ScalingHeader/UIKit/` and was chosen after six pure-SwiftUI routes were measured impossible. With D77′'s probe there are three scoped UIKit exceptions (D31, D77′, D76), all written as one amendment in M8b-s9. The skeptic's open gaps are build acceptance items, not limits.

On 2026-11-03 (D84) the user accepted D40 "per parità con nativa". They added: a `DatePicker` or wheel `Picker` in a scroll view must be able to collect input, or it is inert. So a drag that starts on one is absorbed by the control and never scrolls the content, on every OS and in every topology. D40's remaining cases (18.x, nested inner / pager page / container) are required fixes, open items 37 and 38.

**Why:** behavioural parity with native is mission-critical. A fix that trades one native behaviour for another is not a fix. Private API puts every app that links the library at App Review risk, so it is not built, but the exact route must not be lost.

**How to apply:**
- Never offer a trade-off that loses native behaviour in another topology as the solution, not even with a recommendation to accept it.
- Offer a path scoped to the failing case instead. Try pure SwiftUI first. Otherwise use Introspect, reflection or UIKit, with 100 % test coverage, active only in that case.
- When only private API reaches exact parity: build the public route, and commit the private route's mechanism, measurements, spike patch and switch steps into the repo (docs/design/), with SPEC pointing to it. What only the private route closes is recorded as the user's decision, not as a known limit.
- SPEC S2 / S16 and the CLAUDE.md non-negotiables change only after the user accepts the evaluated design.

- Cost parity too (user, 2026-11-07, on D76): a main-thread cost per frame above native's for the same content is not acceptable ("20% more cost with respect to native is unacceptable"). Judge the TOTAL against native at the median and p95, run for run, not only the engine's increment; a pre-existing slow frame on the same path (C2) counts.
  **Why:** parity means native feel, and a dearer frame drops frames under load. **How to apply:** every perf criterion states total <= native; an increment-only criterion is never the whole bar.

Related: [[feedback-no-animation-skips]], [[feedback-contested-behaviour-becomes-api]], [[sheet-drag-sharing-on-18x]], [[uikit-pan-spike-facts]].

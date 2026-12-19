# ITEM134-s0 handoff · 2026-12-19 · Fable 5.1 · design only (session on `main`, user "Design fix for item 134 and the wheel picker finding", then "pick another open item that's a gap in parity and has been proven hard to fix")
Status: done (docs only). Nothing built, nothing run; no branch touched. The designs are on `main`; the items they fix live on
`claude/item132-diagonal-offset` (item 134) and `claude/clever-gates-ecddbc` (item 133); item 135's gap is on `main`.
Changed:
- `docs/design/ITEM134-silent-lift.md` (new): item 134. Proposed D122: a drag that never engages (D121: still waiting at the lift,
  or failed by the 27.0 cutoff) is a tracking touch that ended: no `willBeginDragging` / `willEndDragging` / `didEndDragging`, no
  `.interacting`, the content gate never closes; the release runs as today. One Bool (`ReleaseRequest.engaged`) from `PanSession`
  to `PanCoordinator.performRelease`; the proxy path and D60's `.settle` unchanged. §3 = the native rows to measure first with
  ITEM130-s1's `trace-callbacks.patch`; §5 = the unit / UI rows and the gate.
- `docs/design/ITEM133-flip-reruns.md` (new): item 133. By the readouts (one extra content body per flip in fresh processes, green in
  the full suite, red at the base) it is D43's early-process window (SwiftUI re-runs a just-met `@State` view once per parent update
  for any environment key for 2–4 s), not a library change. §4 confirms it (`_printChanges`, a native twin, a warm-up); §5.1 warms
  the type in the test as `SheetYieldTests.flagCostsNothingBeyondAnyKey` does, oracle unchanged; §5.2 = the library fix if §4 names
  a writer instead.
- `docs/design/ITEM135-press-under-drag-while-editing.md` (new): the second request. Parity row 69's gap (DBG-s3b Open 1, D72 (5), SPEC
  S12 "Gap, documented"), now open item 135: on 18+ a Button pressed before a drag fires on lift while a text input is edited. About 40
  pure-SwiftUI lever variants failed in DBG-s3b, and SwiftUI's one recognizer per hosting view rules out every outside cancel but
  native's own. Proposed D123: a scoped custom `UIGestureRecognizer` through `UIGestureRecognizerRepresentable` on 18+,
  `cancelsTouchesInView`, whose `.began` is D121's engagement; default on for non-zoomable views on the SwiftUI path; spike first
  (§4, rows E1–E8), the user's two answers (§7), then the build at 100 % coverage. Scoped out and listed: zoomable views while
  editing, a native vertical page, a sheet, 15 / 16.
- `docs/progress/wheel_picker_fixes_handoff.md`: dated 2026-12-18 (it was written in that session's evening, headed 2026-12-19);
  pointers to both designs under item 134 and item 133.
- `Orchestration.md`: status line, open item 135, session log.
Decisions: D122 proposed, not taken (the build session takes it after §3's measurement). The decision sits on the session's
engagement, not on `pendingBegin`: the sheet proxy's lift and an engaged drag clamped at an edge keep their callbacks natively. D123 proposed, not taken: a default-on UIKit route amends
D60's "a view without it builds no UIKit object" and needs the user's yes on the design's §7.
Open:
- Item 134: §3's rows D and E (a catch with no movement, a catch then a drag that never engages): natively unknown; D60's answer is the
  default. Whether `cancelForSheetYield`'s `endDragWithoutDeceleration` speaks the end callbacks for a never-engaged drag.
- Item 133: which `PickerDeclineTests` sibling went red once (ITEM130-s1 did not name it).
- Item 135: whether `cancelsTouchesInView` on a representable recognizer ends a SwiftUI Button's press (§4 (a); the window route is
  the fallback); the pinch on a zoomable view while editing (scoped out, §3.3).
- Still waiting for the user, unrelated: the pickers' default (S3, `docs/progress/PICKER-s4.md`).
Next:
1. `docs/progress/wheel_picker_fixes_handoff.md` steps 1–3 on `claude/clever-gates-ecddbc` (merge, one 60° constant, the 27.0 fitted-page row).
2. Item 134: `ITEM134-silent-lift.md` §3 (one UI lane, 4 OSes), then §4 + §5; item 133: `ITEM133-flip-reruns.md` §4, then §5.1 or §5.2.
3. The handoff's step 4 gate on the merged code, then the docs (SPEC S6 / S11 / S12, item 132's design, Orchestration items 133 / 134, D122).
4. Item 135: `ITEM135-press-under-drag-while-editing.md` §4 (one lane, 18.5 / 26.5 / 27.0 + 17.5 baseline; can run on the item 132 branch), §7 to the user, then §3 + §5.
Tests: none run (design only).
Usage: not read.

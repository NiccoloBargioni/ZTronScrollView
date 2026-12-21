# ITEM134-s0 handoff · 2026-12-19 · Fable 5.1 · design only (session on `main`, user "Design fix for item 134 and the wheel picker finding", then "pick another open item that's a gap in parity and has been proven hard to fix", then "Design another one, same criteria", then 2026-12-21 "design another one", then "One more")
Status: done (docs only). Nothing built, nothing run; no branch touched. The designs are on `main`; the items they fix live on
`claude/item132-diagonal-offset` (item 134) and `claude/clever-gates-ecddbc` (item 133); item 135's gap is on `main`; item 11's residuals are on `main` (physics package); item 136's API and item 137's measured gaps are on the
unmerged chrome branch `claude/m8-2-7-chrome-763730` (M8-s3 / M8-s7, 2026-11-09).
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
- `docs/design/ITEM11-release-estimator.md` (new): the third request. Item 11's three residuals after BTN-s1–s3 (parity row 68
  "approximate"): G3 the start-velocity estimator (ours a 100 ms fit anchored at the lift, UIKit the mean of its last three 50 ms pan
  velocities; −11 … +10 % on short drags, hold-dependent on 27.0), edge-clamped drags near the gate resting where native flings, and
  the two-axis stop (ours per axis, native on the vector speed: a slow axis stops ≈ 5 pt early). Proposed D124: UIKit's moves-only
  estimator as the release velocity, the gate quantity and the spring-back seed; one shared stop time for two natural axes; §3 measures
  first on this Mac's 18.2 / 26.4.1 with the native probe (`ButtonDragSweepUITests`, `CalibrateUITests`), M3 compares ZTron's
  `DragGesture` stream with UIKit's on the same drag (the known 5–14 % stream difference is the risk); the calibration pins are
  re-pinned only to native's fitted values. BTN-s3's notes folder (1.7 MB of `.bds` logs and scripts) is to be copied into the repo.
- `docs/design/ITEM136-dismiss-keyboard.md` (new, 2026-12-21; corrected the same day): the fourth request. `scrollDismissesKeyboard` /
  `ScrollDismissesKeyboardMode` is built on the unmerged chrome branch `claude/m8-2-7-chrome-763730` (M8-s3, 2026-11-09:
  `Chrome/DismissKeyboard.swift`, parity row 37; `.immediately` = the content gate's `.disabled` pair on a recognized drag; native modes
  measured, `.automatic` = `.none`), nothing of it on `main`; `.interactively` = `.immediately` there (M8-s3 Open 2, options (a) / (b) / (c)
  not picked) and the dismissal was never measured beside native (Open 1). The first version of the file said M8-3 was never started;
  the correction rewrote its status, §1, §2, §4.1, §4.2, §7 and §8. The hard half: the keyboard following the finger is UIKit's
  machinery inside `UIScrollView`. Proposed D125 = option (c): D87's proxy `UIScrollView` (on `claude/clever-gates-ecddbc`) with
  `keyboardDismissMode = .interactive` as the drag source while a text input is edited and the mode is interactive, hosted by the hit
  route outside sheets too (18+; option (b), resign at the keyboard's top edge, as the 17.x interim); a Foundation-only keyboard-frame
  monitor. Measure the built modes beside native first (§3 N1–N5, P2), then P1 (does UIKit track the keyboard for the proxy). Also: a K13
  note in `ITEM135-press-under-drag-while-editing.md` §6 (the proxy did not end a SwiftUI Button's press on 27.0: evidence against item
  135's mechanism, to measure).
- `docs/design/ITEM137-large-title-status-tap.md` (new, 2026-12-21): the fifth request ("One more"). UIKit's large-title collapse /
  re-expansion and the status-bar tap to top do not follow a ZTron view: measured by M8-s7 on the same chrome branch (27.0: native
  168 → 116 pt at a 60 pt drag + release, ours stays; ours collapses only past ~52 pt and never re-expands; 17.5: nothing below 26; the
  tap moves native, not ours), left as Open 1 with options (a) / (b) / (c) for the user since 2026-11-09. Proposed D126 = (b) generalized:
  D98's `EdgePocketScrollView` on every OS as the one disabled `UIScrollView` UIKit's chrome observes (mirrored within the pocket's
  reach; `setContentScrollView(_:for:)` only if UIKit does not observe it below 26), a new `scrollsToTop` member forwarded to
  `scrollToTop(animated:)`, the band snap at release as a release target by native's measured rule, the inset handoff jump-free. Measure
  first on 18.2 / 26.4.1 (§3 M1–M7).
- `docs/progress/wheel_picker_fixes_handoff.md`: dated 2026-12-18 (it was written in that session's evening, headed 2026-12-19);
  pointers to both designs under item 134 and item 133.
- `Orchestration.md`: status line, open items 135, 136 (rewritten with the correction) and 137, item 11 pointer, session log (2026-12-19 and
  2026-12-21 rows).
Decisions: D122 proposed, not taken (the build session takes it after §3's measurement). The decision sits on the session's
engagement, not on `pendingBegin`: the sheet proxy's lift and an engaged drag clamped at an edge keep their callbacks natively. D123 proposed, not taken: a default-on UIKit route amends
D60's "a view without it builds no UIKit object" and needs the user's yes on the design's §7.
D124 proposed, not taken: it changes every fling by 1–2 % and the pinned calibration, so it waits for §3's measurement and the user's yes.
D125 proposed, not taken: the proxy outside sheets is a new scope for D87 and needs P1 and the user's yes; it is M8-s3's option (c).
D126 proposed, not taken: it widens D98's SPEC S2 exception from 26+ to every OS and resolves M8-s7's Open 1 as option (b); needs §3 M1–M2
and the user's yes. Both designs have the chrome branch's merge as step 0.
Open:
- Item 134: §3's rows D and E (a catch with no movement, a catch then a drag that never engages): natively unknown; D60's answer is the
  default. Whether `cancelForSheetYield`'s `endDragWithoutDeceleration` speaks the end callbacks for a never-engaged drag.
- Item 133: which `PickerDeclineTests` sibling went red once (ITEM130-s1 did not name it).
- Item 135: whether `cancelsTouchesInView` on a representable recognizer ends a SwiftUI Button's press (§4 (a); the window route is
  the fallback); the pinch on a zoomable view while editing (scoped out, §3.3).
- Item 11: whether `DragGesture` samples can reproduce native's start velocity within ±3 % with a moves-only estimator (§3 M3); native's
  stop rule when one axis bounces while the other decays (M5).
- Item 136: P1 (does UIKit's interactive keyboard dismissal track a proxy scroll view placed by the hit route, hit-testing off); the
  built `.immediately`'s timing beside native (N2); the 17.x interim; the chrome branch's merge (six weeks behind `main`).
- Item 137: whether UIKit's bar observes a disabled scroll view below 26 without `setContentScrollView` (M2 iii); whether the status-bar
  tap reaches a disabled scroll view (M2 v); native's snap rule and band (M1); the inset handoff on our side (M4); the scroll-edge
  appearance below 26 (M6).
- Still waiting for the user, unrelated: the pickers' default (S3, `docs/progress/PICKER-s4.md`).
Next:
1. `docs/progress/wheel_picker_fixes_handoff.md` steps 1–3 on `claude/clever-gates-ecddbc` (merge, one 60° constant, the 27.0 fitted-page row).
2. Item 134: `ITEM134-silent-lift.md` §3 (one UI lane, 4 OSes), then §4 + §5; item 133: `ITEM133-flip-reruns.md` §4, then §5.1 or §5.2.
3. The handoff's step 4 gate on the merged code, then the docs (SPEC S6 / S11 / S12, item 132's design, Orchestration items 133 / 134, D122).
4. Item 135: `ITEM135-press-under-drag-while-editing.md` §4 (one lane, 18.5 / 26.5 / 27.0 + 17.5 baseline; can run on the item 132 branch), §7 to the user, then §3 + §5.
5. Item 11: `ITEM11-release-estimator.md` step 0 (copy the BTN-s3 notes into `docs/progress/ITEM11-s1-data/`), §3 (one lane, 18.2 / 26.4.1), §7 to the user, then §4 + §5 (physics first, host tests).
6. Item 136: step 0 (the chrome branch's merge), then `ITEM136-dismiss-keyboard.md` §3 (one lane, the built modes beside native + P2), then P1 on the proxy branch.
7. Item 137: after the same step 0, `ITEM137-large-title-status-tap.md` §3 M1, M2, M4, M6 (one lane, native rows first), then the user's answers (§7).
Tests: none run (design only).
Usage: not read.

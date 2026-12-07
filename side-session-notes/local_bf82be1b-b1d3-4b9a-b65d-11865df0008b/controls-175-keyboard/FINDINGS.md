# testControlsUsable on 17.5 — root cause and fix (debugger session, 2026-10-20)

Fix + regression test = commit `e8c5674` on branch `claude/determined-lederberg-7907ea` (worktree `/Users/admin/Documents/ZTronScrollView/.claude/worktrees/determined-lederberg-7907ea`),
parent main `dbee893`; then `cb275d7` (handoff `docs/progress/DBG-s2.md`, new file) and `ef69afa` (Orchestration open item 10 + log row, STATE row).
`patches/` here has the three as `git format-patch` files. Against main `ecca598` the code commit merges cleanly (`git merge-tree`); the bookkeeping commit conflicts textually in
`Orchestration.md` and `docs/progress/STATE.md` (append-only lines: keep both sides). The only line the fix changes in `ZTronScrollView.swift` is
`.modifier(PositionTicket(ticket: ticket))` → `.background(PositionTicketLeaf(ticket: ticket))`, so it can be applied by hand in a checkout whose `ZTronScrollView.swift` has other
sessions' uncommitted edits (a cherry-pick would refuse there).

## One-paragraph answer
`PositionTicket` (8ad77c2) was an identity `GeometryEffect` wrapped AROUND the whole scroll container. On 17.5 (and 18.5) that makes SwiftUI interpolate the
keyboard-avoidance layout per frame; the viewport observer's first reading pairs the NEW keyboard inset with the OLD frame (raw 360 pt, bottom inset 230,
frame still at y 262), the library opens a resize (360 → 590), the resize watch writes phase `.animating`, `TransformHost` blocks its content
(`allowsHitTesting(false)` + `.disabled`), SwiftUI calls `-[UIView setUserInteractionEnabled:NO]` on the focused UITextField and UIKit resigns it. Fix: the
ticket is a background leaf (`PositionTicketLeaf`), not a wrapper.

## Evidence (files in this folder)
- `uikit-stack-wrapper-fails.log`: UIKit notifications + the call stack at `UITextField.textDidEndEditing`:
  `-[UITextField resignFirstResponder]` ← `-[UIView setUserInteractionEnabled:]` ← SwiftUI display-link update. The field's superview chain is identical at begin
  and end and `window != nil`: it is not re-hosted, its interaction is switched off.
- `lib-trace-wrapper-fails.log` (temporary library logs: observer raw values, `applyViewport`, `resizeTick`, `writePhase`, `TransformHost.body blocked`):
  `applyViewport size (377,360) -> (377,590) safe.bottom 0 -> 230`, `resizeTick probe=(377,360) viewport=(377,590) animating=true`,
  `writePhase idle -> animating`, `TransformHost.body blocked=true phase=animating resizeOpen=true`, `KeyboardWillHide` 30 ms after `WillShow`. The observer's
  global y goes 262 → 250 → 238 → 228 → 222 → 220 (SwiftUI interpolating) and back to 262 after the resign.
- `lib-trace-no-wrapper-passes.log` / `lib-trace-leaf-passes.log`: at `KeyboardWillShow` one callback with the FINAL layout (y 94, safe.bottom 0), then y 111 at the
  second `WillShow`; no `applyViewport`, no phase change, the field keeps focus.
- `diagnostics-and-x1.patch`: the temporary logging (ControlsScreen UIKit notifications, library logs) plus the X1 variant; `git apply` on dbee893. NOT for commit.
- `exp.sh`, `suite.sh`: the runners (one test ×N / several suites through `scripts/test-demo-ui.sh`; `WT=` worktree, `DD=` derived data, `ITERS=`).

## Experiments (17.5 iPhone 15 clone, preferred path)
| variant | result |
|---|---|
| dbee893 (main) | 0/5 |
| 8ad77c2's four body modifiers removed | 5/5 |
| only `.modifier(PositionTicket)` (no `.transaction`, `onAppear`, `onChange`) | 0/5 |
| `.background(PositionTicketLeaf)` + `.transaction` + `onAppear` + `onChange` (= the fix) | 5/5, 5/5 forced |
| fix + app-level wrapper around the ZTronScrollView in the demo: none / `.offset(0)` / `.compositingGroup()` | 3/3 each |
| fix + app-level `.scaleEffect(1)` / `.rotationEffect(.zero)` | **0/3 each** (same symptom: the library is still fragile to ancestor effects) |

| fix + H1 (`TransformHost.blocked` without the resize watch: `phase == .animating && !metrics.resize.isOpen`) + `.scaleEffect(1)` / `.rotationEffect(.zero)` | 3/3 each, scroll view idle at `y=0` afterwards |
| drag on the scroll view while the TextField has focus (temporary test `testZZDragWhileFocusedKeepsKeyboard`), ZTronScrollView | **0/3 on 17.5, 0/3 on 27.0**: the drag resigns the field ("Neither element nor any descendant has keyboard focus"; `keyboards.count` 0) |
| same drag, the demo content in a native `ScrollView` | 3/3 on 17.5 and 27.0 (`keyboards.count` 1): native keeps the focus on a drag |

`experiments-wt-exp.patch` = the scratch worktree's diff against dbee893 (fix + app-wrapper switch `-ZTronControlsWrap offset|scale|rotation|opacity|compositing|native` read by ControlsScreen,
`ZS_CTL_WRAP` pass-through in PanUITests, the H1 line, the drag test). Run with `TEST_RUNNER_ZS_CTL_WRAP=<w> ZS_CTL_WRAP=<w> exp.sh …`.

## Other OS versions
- dbee893, new keyboard test: 17.5 0/3, 18.5 0/3 (same "no keyboard focus" error). Fixed tree: 17.5 5/5 (both paths), 18.5 3/3, 27.0 5/5 (both paths).
  `testControlsUsable` fixed tree: 26.5 3/3, 27.0 forced 5/5, 27.0 preferred 10/10 (an earlier 2/5 at host load ~700: the first toggle tap was lost, line 125).
- 18.5: `testControlsUsable` fails EARLIER, at the slider drag (`PanUITests.swift:131`, slider stays 0.2), at b0ab38a (before 8ad77c2), at dbee893 and with the fix.
  Independent of this work; 17.5, 26.5 and 27.0 pass that step. Not investigated.

## Follow-up worth a session (M8 keyboard)
The M3b content gate (`TransformHost`: `.allowsHitTesting(!blocked).disabled(blocked)`) resigns a focused UIKit text field whenever it closes: measured for a resize watch (this bug) and
for a plain drag (17.5 and 27.0, 0/3; a native `ScrollView` keeps the focus 3/3 on both); by the same code path an animated scroll does too (not measured). It contradicts M8-chrome §4
(`scrollDismissesKeyboard` `.automatic` = `.never`, "<17: no public way to resign focus"). Either block touches with a
hit-absorbing overlay instead of disabling the content, or keep the resize watch's `.animating` out of `blocked` and treat a (size, inset) pair that moves in lockstep as an
inset change. The `.scaleEffect` / `.rotationEffect` rows above are the reproduction for apps.

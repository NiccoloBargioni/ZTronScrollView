# DBG-s3 — the content gate vs a focused UIKit text field (final, 2026-10-20)

Code + tests + docs: branch `claude/ecstatic-ramanujan-bd7af2` (worktree `.claude/worktrees/ecstatic-ramanujan-bd7af2`), commits b409f3f/00c6dc9/b9215cf (DBG-s2 cherry-picks),
1a9be45 (gate rework + tests), a1cba39 (editing-path tests, docs), 86ae809 (monitor read, gap wording). Handoff: `docs/progress/DBG-s3.md`; decision D34 in Orchestration.md.

## Oracle
`keyboards.count` / `hasKeyboardFocus` read DURING a lock are unreliable. The oracle is the count of editing sessions that began / ended
(`UITextField` / `UITextView` Begin/EndEditing notifications, DEBUG counters `editing.begin` / `editing.end`, shown as `edit=<begun>/<ended>` in the demo's Info line).
`edit=1/0` after a scroll = the field was never resigned, not even for an instant.

## Levers applied by the APP to the content while a field is focused (17.5 and 27.0 identical)
| lever | session ended | afterwards |
|---|---|---|
| `.disabled(true)` | yes | never back |
| `.allowsHitTesting(false)` | yes | SwiftUI re-focuses after hit-testing returns (`edit=2/1`), the keyboard flickers away for the whole lock |
| GestureMask `.none` | no | |
| overlay shield (clear, contentShape, onTapGesture) | no | |

## What each lever reaches (one tap each on Button / Toggle(dx .93) / TextField; static = applied from launch, dynamic = flipped before the taps)
| lever | 17.5 | 27.0 |
|---|---|---|
| `allowsHitTesting(false)` | all three blocked | all three blocked |
| `.disabled(true)` | all three | all three |
| GestureMask `.none` | Button blocked; Toggle/Field work | Button WORKS; Toggle/Field work (also 18.6, 26.5 in the pan-on-Button test) |
| shield overlay (inside the content, over the viewport, or with zIndex) | Button blocked; Toggle/Field work | all three blocked |
| high-priority zero-distance drag ("eater") | all three | Button + Field blocked, Toggle works |

## The press that began under the finger (pan on a Button) vs the catching tap
- Ending a press that is already running (`PanUITests.testPanStartingOnButtonScrollsWithoutFiring`): `.disabled` everywhere; mask on 17.5 only (not 18.6, 26.5, 27.0); hit-testing, shield (even held to the lift), high-priority pan (`splitHigh`), `.gesture(pan)` never.
- `testCatchDuringDecelerationDoesNotFireButton` flings FROM A BUTTON, so it contains that press: every first-matrix "hit-only fails the catch" was the press, not the catch.
  Even a fling started in the 4 pt gap between rows can sit on a Button (the Button's hit region reaches into the gap): the editing catch test uses an animated scroll instead.
- The catch itself needs hit-testing (or the shield while editing); no hold until the lift and no grace period is needed (3/3 catch runs without the hold on both OS).

## Final design (ContentGatePolicy)
Not editing: `allowsHitTesting(false)` for new touches (moving / dragging), `.disabled` for a recognized drag only.
Editing (TextEditingMonitor, UIKit notification names as strings): shield overlay for new touches + mask for the press under the finger.
Gap: iOS 18+ (18.6, 26.5, 27.0), editing, a Button pressed before the drag fires on lift. 17.5 fine. 15/16 not runnable here.

## Other findings
- Animated scroll (`setContentOffset(animated:)`), a fling's deceleration and the resize watch's `.animating` evicted the field too (not measured by DBG-s2): fixed.
- Static `allowsHitTesting(false)` blocks everything from launch; the shield blocks UIKit-backed controls on 27.0 only.
- XCUI `element.tap()` waits for the app to idle (a 4 s resize animation delays it); coordinate taps do not. In zsh an unquoted `$var` is not word-split (use `${=var}`).
- `-test-iterations 1` makes xcodebuild exit 64; omit it for one run.
- iOS 18.x `PanUITests.testControlsUsable` fails at the slider step (slider stays 0.2) before and after this work (DBG-s2 Open 2).
- Host load 400-800 from other sessions loses the first tap now and then (testControlsUsable, 1 of 5 at the base gate on 27.0 too).

## Files here
`experiments-gate-variants.patch` (every library/demo/test variant tried, NOT for commit), `red-before-27.0.txt` / `red-before-17.5.txt` (old gate + oracle, new tests: 27.0 3 red, 17.5 5 red),
`green-pan-*.txt` (first green runs), runner scripts (`run.sh` = one xcodebuild per call with GATE / WRAP / PANMODE env, `matrix3.sh`, `matrix5.sh`, `static.sh`, `ctl5.sh`).

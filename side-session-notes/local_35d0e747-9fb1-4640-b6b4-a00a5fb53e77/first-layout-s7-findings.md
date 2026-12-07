# FIRSTLAYOUT-s1 · findings (2026-10-22) — D48, branch claude/dreamy-gagarin-5b45a9 (c55cc75, on the DBG-s7 branch e589aeb)

Result: a ZTronScrollView in a medium-start sheet on iOS 18.x opens at offset 0 (was 169, one didScroll). Proposal: the user has not confirmed D48.

Measured (DEBUG event log with run-loop turn id + ms; scratch patch, not committed; `-ZTronScreen scrollDisabled -ZTronSDSheet -ZTronSDMedium`):
- 18.0 / 18.5 / 18.6 and 18.5 --forced: setViewport 402x713.7 -> setContentSize 402x2640 -> setViewport 402x375.7 -> resize watch "never-animated" tick, ALL in one turn (@t0), 35 / 47 / 54 / 33 ms.
- 17.5: setViewport 28x0 (ignored: zero height) then 393x365 (first layout), one turn, 15 ms. 26.x / 27.0: one layout (402x381.3).
- probe.frames (effect evaluations) read 1 -> 4 -> 6 inside that turn: not a "drawn frame" counter.

Rule: ZTronScrollState.isInFirstLayoutTurn (set with the D18 hop at the first non-zero viewport; cleared by endOfTurn() and beginIntervention()) + continueFirstLayout.
Design note: docs/design/S7-first-layout.md. Handoff: docs/progress/FIRSTLAYOUT-s1.md (verification block). Review findings F1-F5 are in the handoff.

Verification: unit 674/674 on 27.0 and 17.5; Resize+ScrollDisabled+Sheet UI 84/84 on 18.5, 17.5, 27.0 preferred and --forced (20 skipped by design when forced); the 3 sheet-start tests also on 18.0/18.2/18.4/18.6/26.0/26.5.
Merge preview against claude/sweet-payne-efd027 (SHEET-s3, D47): code auto-merges, only the 4 docs conflict (both append).
Lessons: (1) host-load unit flakes (ChromeLeaf scripted run, ScrollTo hosted animation, PositionTests settingTheID) pass alone; (2) a persistent non-default `focus` on a closed ResizeCommit makes the DEBUG ResizeJumpMonitor compare frames at different focus points (false jump=1 at the first rotation frame); (3) `4 * 376` inside #expect against a CGFloat compared unequal to 1504.0: write literals or tolerances.
Clones used (all deleted): fls-175 fls-u175 fls-180 fls-182 fls-184 fls-185 fls-186 fls-260 fls-265 fls-270 fls-u270.

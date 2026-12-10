# cost4-T: C2 row (engine-off vs NT, header texts grown) on the branch tip

Base 2da5dc7 (no D76 engine). Scratch worktrees: wF (fold candidate: 6f23e73 = cost3-V PART 3 mapped, + d801184 ContentHitGate),
wt (diagnostic toggles, never folded), t0 (clean 2da5dc7), t0h (2da5dc7 + the patch's Demo/ZTronScrollViewDemo files only:
the tip with the cost harness, for A2), tp (tip fa4278b, apply check). Simulators s4t-27 (iPhone 18 Pro, 27.0) and s4t-175
(iPhone 15 Pro, 17.5); ids in cost4-T-sims.env. Patch: cost4-T.patch (git diff 2da5dc7 d801184, 10 files).

## Item 1: HeaderFittingContentTests.aPinchOnAZoomableFollowingViewKeepsTheSeam (attributed, fixed)

- Bisect on 17.5 (toggles ct / hdr / clk / gate over the mapped PART 3): only `gate` (HeaderHitGate placement back inside the
  header's layer group) restores the pass. Per-sample dump (ZT4DUMP, scratch test edit in wt): at the end of the animated
  zoom-back in `.headerFollows` one sample has the content drawn at c = 360.12 vs the header 419.12 (seam -59 pt) on 17.5;
  on 27.0 the content is absent from the presentation tree for one sample.
- Cause: the CONTENT's own D11 hit-testing flip (`ContentInteractionGate`, `.allowsHitTesting(!blocked)` inside the content
  transform) re-configures the content's drawn layers in the frame where `blocked` flips back (motion end). On the clean tip
  the header's flip did the same to the header in the same sample, so both layers were stale together and the test never
  compared that frame; moving the header's flip out of its layer group (HeaderHitGate, round 3) exposed the content's defect.
  Pre-existing on the tip, exposed by the mapping.
- Fix (d801184, pure SwiftUI): `ContentHitGate`, the hit-testing half of the content gate as its own one-Bool leaf ABOVE the
  transform host's geometry modifiers (transform, shape shift, completion observer); `ContentInteractionGate` keeps only
  `.disabled(blocked)`. Same hit area (everything between the two positions is geometry), same D11 semantics.
- Result: 17.5 seam 0 over 49 frames on both paths, PASS; 27.0 PASS (the one-sample absent content at the motion end is
  still seen in the 27.0 dump with the fix: the test tolerates it, it is on the clean tip too: pre-existing, open note).
  17.5 full hosted target (921 tests) on wF vs t0: same failure set after alone re-runs (see Hosted).

## Item 2: first-use types left cold

- Miss logger (lldb on ConformanceState::cacheResult, main thread only) at the first pull on 27.0 p and 27.0 f, topAligned
  and `-ZTronSeamFitting follows`: 0 main-thread misses with PART 3. HeaderStretchLiftBase/Shift and HeaderLiftBase/Shift
  share the warmed TransformVector / ContentShape animatable types, so nothing is left cold. AG LayoutDescriptor lookups
  run on a utility-QoS thread (not main). No further warm needed.

## Item 3: the residual first pulled frame (attributed, NOT closed)

Start-row profile (median busy per row r-1 / r0 / r1 / r2, 27.0 p Debug, n):
- NT  0.12 / 4.62 / 0.29 / 4.43  (native spreads its first change over r0 AND r2; total ~9.5 ms)
- F   0.11 / 4.84 / 0.69 / 1.73  (wF; total ~7.4 ms: LOWER than NT's, but concentrated in r0)
stL = max of the 4 rows, so F's r0 alone decides: 4.84 vs NT's max 4.62-5.57 (median per run).

Toggle A/B (D1, 27.0 p Debug, n, interleaved, loads < 30; diag app T2 = wt with toggles, bundle .cnt; reps 1-5 clean,
reps after 04:43:40 overlapped cost4-E's batch (lock incident) and are dropped):
| toggle (vs U = diag app untoggled) | r0 med | paired | reading |
|---|---|---|---|
| U | 6.15 | - | diag build costs ~1.3 ms over F (toggle reads) |
| Ud: no `.disabled` flip (content + header) | 5.04-5.08 | 1/5 above U | -1.1..-1.3 ms: the `.disabled` environment flips are the residual |
| Uf: fade overlay not animated while not drawn | 7.30 | 4/4 above U | worse (+1.5 ms): rejected |
| F (wF, no toggles) | 4.84 | 0/5 above U | - |
D2 (content-only vs header-only `.disabled` split): see below.

Attribution: the C2 pull is an app-animated `scroll(to:)` (phase .animating, no finger), so `blocked` flips true in the
first pulled frame and BOTH `.disabled(true)` transforms (content: ContentInteractionGate; header: HeaderInteractionGate)
change `isEnabled` for every view below them in that frame. Native (NT) has no such flip: UIScrollView never disables its
content, and a programmatic animated setContentOffset does not even cancel content touches. HeaderFallbackFrame /
HeaderTranslation / Selector Hashable: no first-use misses (item 2); CA commit column of the meter is ~0 in every row
(useless as a measure: commits happen outside the run-loop observer window). xctrace Time Profiler stalled 13 min under host
load 200-300 and produced an empty export; the toggles replaced it.

Cut NOT adopted (design delta, for the user): give `.disabled` only to the drag-recognized case and keep hit-testing for
every motion:
- hit-testing (ContentHitGate / HeaderHitGate): unchanged, `(decelerating || animating) && !isTracking || isDragging`
  (a catching touch still never reaches a Button: it is hit-tested while blocked).
- `.disabled` (ContentInteractionGate / HeaderInteractionGate): `isDragging` only (a Button under the finger is still
  cancelled when a drag is recognized).
Semantic / visible change: during an app animation or a deceleration, controls are no longer in the disabled state: they do
not take the disabled state (a styled control that draws `isEnabled == false` differently would draw it during motion on the tip today and no longer with the cut; not checked on screen in this session; native never disables), and a press that started BEFORE
an app-animated scroll began is no longer cancelled (native UIScrollView does not cancel it either). That is a look change
against the clean tip (A2 vs tip would differ on screens with dimmed controls during motion) and a D11 semantic change, so
by the project's rule it is an API option (old behaviour default) or a user decision, not something to fold silently.
It removes ~1.1-1.3 ms of r0 on the app-animated C2 pull (Ud), which would bring F's r0 to ~3.6-3.8 ms < NT's 4.4-4.6.
For a finger pull the drag-recognized flip stays (native cancels touches there too).

Not done: redistributing the flip into r1 (it would lower stL, but it moves the cancel one frame late: a lift in that frame
fires the Button; refused as "late").

## C2 verdicts (F = wF Debug vs NT, 27.0 p Debug, V27pD 06:40-07:00, 16 reps x n f L M interleaved/rotated, loads <= 28)
| speed | window med F / NT | window p95 F / NT | stL pairs above | stL med F / NT | stL p95 F / NT | verdict | stLc |
|---|---|---|---|---|---|---|---|
| n (1 s at 1 s) | 1.47 / 4.34 PASS | 2.22 / 5.86 PASS | 5/16 p .96 | 4.34 / 4.63 | 7.58 / 6.48 | FAIL (pooled p95) | FAIL (p95) |
| f (0.3 s at 1 s) | 1.51 / 4.08 PASS | 2.89 / 5.83 PASS | 10/16 p .23 | 4.72 / 4.52 | 10.60 / 5.71 | FAIL (med, p95) | FAIL |
| L (1 s at 4 s) | 1.59 / 4.40 PASS | 2.43 / 5.79 PASS | 6/9 (measured to 9: 7 void, meter lead 0.20-0.29 s) | 5.68 / 4.72 | 8.02 / 5.92 | FAIL | FAIL |
| M (0.3 s at 4 s) | 1.37 / 4.05 PASS | 2.75 / 5.98 PASS | 3/13 (measured to 13: 3 void, lead) | 4.52 / 5.09 | 8.40 / 14.11 | PASS | FAIL (p95) |
Start rows (r-1/r0/r1/r2 med): F 0.14 / 4.34-5.68 / 0.67-0.76 / 1.55-1.76; NT 0.14-0.17 / 2.89-3.08 / 0.22-0.28 / 4.43-4.56.
The C2 row is NOT closed on 27.0 p Debug: F's r0 sits at NT's costliest start row (r2) on the median and above it in the tail.
NOT measured (cost.lock held back-to-back by cost4-E / cost4-A 05:02-06:40; timebox): 27.0 p Release, 27.0 f, 17.5 Debug /
Release. Round 3 (cost3-V) on the same off path: 17.5 PASS with margin (native's first change 7.9-8.6 ms), 27.0 f FAIL.
Void reason to fix in the harness: at the 4 s pulls the meter starts 0.4 s early by wall clock but the pull lands only 0.20-0.29 s
after it (launch latency): start the L/M meter at 3.4 s.

## A2 (0 px vs the clean tip with harness, t0h) and S4
- 27.0 p Debug and 27.0 f: wF (.f) vs t0h (.t0h), bundle ids explicit: 0 px at rest on 8 screens (proof, refresh, profile,
  banner, zoom, targets, controls, seamlab); 0 px at the 360 pt hold (3.0 s) and after release (7.5 s) in the seam lab pull
  for topAligned, `-ZTronSeamFitting follows`, stretch + header text, 2 launches each. Sanity: hold vs after differ by 1.59 M px.
- S4 (seam-lab counters at 0.8 s and 6 s, through the pull): content.body 1, header.builder 2 (f: 1), header.content 1 equal;
  header.frame +1 on wF (the warm's one appear re-evaluation, as cost3-V); the pull adds the same 2 header.frame on both.
- 17.5 A2: not run (timebox).

## Hosted suites
- 17.5, full ZTronScrollViewTests target (921 tests), wF vs t0, under load 170-350, then failures re-run alone:
  both trees fail aRuntimeOverflowChangeFollowsTheSameSequence (pre-existing) and
  aResetThatSwiftUIAnimatesCarriesTheIndicatorWithTheContent (alone too, both trees: pre-existing). Load flakes that hit one
  tree in one run and the other in another (rowChangeTicks, aFollowingHeaderGrowsAndShrinksWithItsContent, ...). Forced-path
  differences in the full run (aSwitchDuringAFingerPull, aKeyboardMovesFittingContent, aStretchingHeaderKeepsRowsCurve,
  aStretchingHeaderGrowsWithAnAnimatedOptionChange) pass alone on both. aPinch...KeepsTheSeam passes on wF. As green as the tip.
- 27.0 p, 10 suites touching the change (HeaderFittingContent, DrawnCatch, CatchArming, ScalingHeaderHosted,
  HeaderStretchContent, HeaderSlideBehind, HeaderFadeHosted, Transform, HeaderPullBehavior, ViewAligned): wF 93/93 PASS,
  t0 93/93 PASS (load < 40).
- HeaderUITests: NOT run this round (machine-wide UI lock held by UIKITPAN-s4 at every attempt 04:00-07:00). Round 3 ran
  20/20 on the same PART 3 (without ContentHitGate); ContentHitGate keeps the same hit area, so a re-run on the fold is required.

## Lock incidents (mine)
1. ~01:5x: my queued profbatch set its EXIT trap before taking cost.lock; killing it removed cost4-E's lock (logged then).
2. 04:42-04:51: cost4-A's trap removed my D1 lock at 04:42; cost4-E took it at 04:43:40 while D1 still ran; at 04:45:37 my D1
   exit trap removed cost4-E's lock; a mis-argued D2 plane then took the free lock ~04:47 (ran nothing) and its kill removed it.
   Fixed at 05:0x: every trap of mine removes a lock only when its owner file names my pid (`mine()` in env.sh). D1 reps after
   04:43:40 dropped.

## Harness (15.9 bugs)
- vv4.py (replaces verdict2): rows de-duplicated by stamp (first kept), verdicts per speed only; pooled 1 s / 4 s lines are
  printed as "(info)" and never decide; voids reported with reasons (load, lead < 0.3 s, nostart, short meter, host stall
  busy - cpu > 100 ms); stLc beside stL; a lane short of reps prints "[measured to N reps]".
- a2.sh: every launch passes the bundle id explicitly (A and B), status bar frozen.
- unit.sh / ui.sh: `-collect-test-diagnostics never` on every hosted / UI run.
- Locks: trap set only after the lock is taken, and it removes the lock only when the owner file names this script's pid.

## M1 lane (real iOS 15.0 / 16.0): what to check
1. ContentHitGate + HeaderHitGate on the 15/16 path (compositingGroup instead of geometryGroup): run
   HeaderFittingContentTests (whole suite, both paths) and look at aPinchOnAZoomableFollowingViewKeepsTheSeam: seam 0 in
   every sample of the zoom-back, no sample with the content or the header missing / off by a header height.
2. D11 behaviour by hand or via HeaderUITests + the content Button tests: a tap during a deceleration / app animation does not
   fire a content or header Button (catch); a drag that starts on a Button scrolls and the Button does not fire on lift;
   a tap at rest fires. testHeaderButtonCatchDuringBounceDoesNotFire in particular.
3. FirstUseWarm at appear on 15/16: no visible frame at appear (warm is an animated zero-duration change in never-drawn
   values: TransformVector.w, the header share outside [0,1], the clock warm tick); compare a screenshot at rest against the
   clean tip: 0 px.
4. The C2 row on 15/16 (seam lab, -ZTronSpikePull 360, texts grown; NT = costnative): stL F vs NT, n and f, >= 8 reps, plus
   the start-row profile (r0 vs NT's r0 / r2), with and without the `.disabled` toggle (wt's ZT4_OFF=cdis,hdis) to confirm the
   attribution on the real 15/16 SwiftUI.

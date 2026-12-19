# Item 11 · Release physics residuals: the start-velocity estimator (G3), the gate for edge-clamped drags, the two-axis stop (design, ITEM134-s0, 2026-12-19)

Status: design, not built; nothing was run for it. Parity row 68 (`docs/parity-matrix.md:68`) is "approximate (UIKit's rule matched
since BTN-s3; estimator G3 differs)"; Orchestration item 11 (l.208) lists what is still open. Oracle: a native `ScrollView` (a
`UIScrollView`) measured with the demo's native probe. Next free decision number at the time of writing: D124 (D122 and D123 are
proposed for items 134 and 135). Physics changes are Fable's under D16 (Orchestration l.614).

## 1. The item, and why it is proven hard

After BTN-s1, BTN-s2 and BTN-s3 (2026-10-23 … 25, D49 revisions 1 and 2, P1 + P2 + P3 landed) the release follows UIKit's measured
rule: only touch moves enter, a 250 pt/s gate on the vector of the pan velocity over the scrolling axes, every scrolling axis
decelerates from its own component. Three measured differences remain (`docs/progress/BTN-s3.md` Open 1–3, l.105–123):

| | Native (BTN-s2 rules, `docs/progress/BTN-s2.md:20-32`) | Ours today | Measured gap |
|---|---|---|---|
| R1, the start velocity (G3) | the deceleration starts at ≈ the mean of the pan's last three `velocity(in:)` samples (±3 % on 9 profiles, 270–4200 pt/s), above the `.ended` value on eased-out ends (fast preset: 691 vs 552) | an exponentially weighted least-squares slope over the last 100 ms, weights nearly uniform (`τ = 1 s`), evaluated at `min(max(lift, newest), newest + 1/60 s)` | −11 … +10 % on short XCUI drags (17.5 / 27.0), −24 % on 18.6's 4000 pt/s drag; within 1–2 % on the 27.0 calibration flings. On 27.0 the result depends on the hold: a 4000 pt/s drag flings 2128 / 1873 / 1988 pt for holds 0 / 0.05 / 0.25 s, native ≈ 2350; the centre fast drag held 0.05 s 339–351 vs 445. 17.5 is hold-invariant (2132 at every hold) |
| R2, edge-clamped drags near the gate | a drag that runs off the screen edge at 225–300 pt/s flings; `velocity(in:)` for a clamped drag is NOT the 50 ms displacement (BTN-s2 rule 3's exception) | the gate quantity is the displacement over the last 50 ms before the newest sample (`gateVelocity`), which under-reads a clamped drag; it rests | every remaining miss of the BTN-s3 sweeps (17.5 4 of 86, 27.0 5 of 86) and the 14 of 230 replayed native timelines in BTN-s2 |
| R3, the two-axis stop | the deceleration ends when the VECTOR speed falls under ≈ 10 pt/s, so a slow axis travels its full `0.4995 · v` pt | each axis stops when its own component falls under 10 pt/s (`Decay.duration`), leaving ≈ 5 pt untraveled per axis | the slow axis of a 15° / 75° drag stops ≈ 5 pt early (BTN-s3 l.90–98, "not changed") |

The fourth residual on the list, 27.0's one-axis `ScrollView` refusing a 75° pan, is item 132's D121 (the 60° cutoff) and not part of
this design.

Why three sessions left it: BTN-s2 (l.73–75) scored UIKit's estimator better on its drags (mean |Δd| 16 pt vs 37) but wrote "Not now
(G3)": it "moves every calibrated fling", and ZTron's own sample stream differs from UIKit's (`DragGesture` samples vs `UITouch`:
1339 vs 1411 pt/s on the same 1500 pt/s drag on 17.5, 3173 vs 3698 at 4000 pt/s on 18.6), so the estimator cannot be copied from
UIKit without a re-calibration on that stream (BTN-s3 Next 1). The recorded fingers are delivery-time stamped, so replays of
high-load runs are approximate (BTN-s3 l.62–63), and XCUI's drag-to-drag variance (±10 pt/s at the gate) blurs single runs. The
problem is a measurement problem before it is a formula problem; this design is mostly the measurement.

## 2. Today's path

- Estimator and gate, `Packages/ZTronScrollPhysics/Sources/ZTronScrollPhysics/VelocityTracker.swift`: the estimator (l.7–13), P1's
  evaluation point (l.15–19), P2's gate (l.20–24), the calibration note "the native release velocity equals the unweighted
  least-squares slope over the last 100 ms within 1 % on every recorded fling" (l.26–29); `window` l.50, `liftTolerance` l.53,
  `minimumDecelerationVelocity` l.56, `gateSpan` l.58, `timeConstant` l.60; `velocity(at:)` l.105–107, `ungatedVelocity(at:)`
  l.111–144, `gateVelocity` l.147–170 (displacement over the last 50 ms before the newest sample, interpolated, clamped to the
  oldest), `lastMotionVelocity` (the spring-back seed); `PointVelocityTracker` l.179–240 (vector gate, per-axis ungated fit).
- Release, `Sources/ZTronScrollView/Gesture/ReleasePipeline.swift`: `velocity(tracker:liftTime:fallback:enabledX:enabledY:gated:)`
  l.28–37; `endDrag` l.80: natural releases gated (l.86), `finger` l.92–94, the catch's fling acceleration per axis l.95–98, the
  spring-back seeds l.102–104, one `ReleaseInput` per axis with `settings.thresholds` l.106–109, `motion(_:target:at:)` l.52–56 →
  `ReleaseSolver.resolve` per axis, `beginDeceleration(x:y:at:)` → `ZTronScrollState.swift:1360` (`ClockMotion(x:y:kind: .deceleration)`).
  The tick samples each axis on its own (`ZTronScrollState.swift:1064-1067`: `settled = sx.isSettled && sy.isSettled`).
- Stop rule, `Decay.swift`: a natural decay ends where `|v|` falls under `thresholds.velocity` (l.21–26, `duration(thresholds:)`
  l.89–93 = `time(toSlowTo: 10)`, `stopPosition` l.98–100, ≈ 5 pt short of the analytic rest at `.normal`: `k = −1000 · ln 0.998 ≈
  2.002 s⁻¹`, `10 / k ≈ 5 pt`); `AxisMotion.sample(at:)` settles each axis at its own duration (`AxisMotion.swift:51-55, 77-78`);
  `RestThresholds` (`Fundamentals.swift:67-81`): velocity 10 pt/s, distance 0.5 pt, `negligibleReleaseVelocity` 20 pt/s.
- Samples, `PanCoordinator.swift:355-357`: `tracker.add(start + translation, at: time)` from every `.dragChanged`
  (`DragGesture.Value.time` on the SwiftUI path; the shell's clock on D60's UIKit pan path); the lift `PanSession.swift:15-16, 185,
  269` (`.dragEnded(translation:time:fallbackVelocity:)` → `ReleaseRequest.liftTime`; `fallbackVelocity` = `DragGesture.Value.velocity`,
  17+, used only with < 2 samples).
- Oracle harness, all in the repo: `Demo/ZTronScrollViewDemo/ButtonDragScreen.swift` (native lane `BDNativeProbe`, l.97–106: `T` every
  `UITouch` with its timestamp, window x and coalesced count; `P` every pan callback with `velocity(in:)` x / y and translation, at
  `.ended` `dec=` and `off=`; `O` offsets by KVO; ZTron lane `bd.info` with `vel=` the `willEndDragging` velocity and the lift offsets
  `liftx` / `lifty`, l.84); `Demo/ZTronScrollViewDemoUITests/ButtonDragSweepUITests.swift` (opt-in `TEST_RUNNER_ZS_BD_SWEEP=1`; modes
  `presets` / `threshold` / `calibration` / `diagonal`; `ZS_BD_SPEEDS` / `_HOLDS` / `_STARTS` / `_ANGLES` / `_AXES` / `_REPEATS`);
  `ButtonDragUITests.testDragRunningOffTheScreenEdgeFlingsLikeNative` (l.87, asserts 0.7–1.3 × native); `CalibrateUITests` (l.73–76,
  `TEST_RUNNER_ZS_CALIBRATE=1`) + `CalibrateScreen` writing `Documents/cal/<variant>-<gesture>.json` (uptime, offset, phase, finger
  events), `scripts/fetch-calibration.sh`, `scripts/compare-calibration.py` (fitted v₀, r, distance); the pinned fixtures
  `Packages/ZTronScrollPhysics/Tests/ZTronScrollPhysicsTests/NativeCalibrationTests.swift:13-36` (27.0: fast fingers → native 3457,
  medium → 1350, slow held → 0, top / edge bounces).
- Old data and scripts, NOT in the repo: `~/Library/Application Support/Claude/side-session-notes/local_9890573b-2b15-4809-ad49-822d4fc15041/btn-s3/`
  (1.7 MB: `cmp.py`, `diag.py`, `replay.py`, `fixtures.py`, the `.bds` sweep logs `m17` / `m27` / `mh17` / `mh27` / `diag*` / `p3diag*`,
  `cal-btns3`, the A/B logs). They are 17.5 / 27.0 lanes of the old Mac. Step 0 of the build copies them into
  `docs/progress/ITEM11-s1-data/` so they survive the next machine move (ITEM130-s1's data kit is the precedent).

## 3. Measure first (S1): what UIKit computes, on this Mac's lanes

This Mac runs iOS 18.2 and 26.4.1 only; the numbers above are 17.5 / 18.6 / 27.0. Every row below runs native and ZTron on the same
private clone, interleaved, ≥ 3 repeats, medians (BTN-s3's A/B method); the native lane's `T` / `P` / `O` readouts are the ground truth.

- **M1, the per-callback pan velocity.** Fit `velocity(in:)` at every `P` entry against candidates computed from that drag's `T`
  stream up to the same touch: (a) displacement over the last 50 ms, interpolated (today's `gateVelocity`); (b) the slope between the
  newest touch and the newest touch at least 50 ms older, no interpolation; (c) the slope between the last two touches; (d) (a) or
  (b) over moving touches only (a touch whose location did not change neither updates the velocity nor enters the span: the
  hypothesis for R2, where the clamped tail of an off-screen drag repeats one location). Score: median and p95 of |candidate −
  `velocity(in:)`| over all `P` entries, on-screen drags and clamped drags separately (`presets` with the `edge` start and
  `threshold` rows are the clamped ones). The candidate with the lowest clamped-drag error that keeps the on-screen error within
  BTN-s2's ±2 % is the gate quantity.
- **M2, the start velocity.** Fit native's post-lift `O` offsets with `r = 0.998` (as `compare-calibration.py` does) to get v₀; compare
  with the mean of the last three `P` velocities, the last two, the last one, and a time window (the mean of the `P` velocities in
  the last 50 ms, which differs from "three" on a 120 Hz device): which one is within ±3 % on every profile, `presets` ×
  `threshold` × `calibration` × `diagonal`. BTN-s2's "three" is the hypothesis; the sample-vs-time question decides BTN-s3 Next 2.
- **M3, ZTron's stream against UIKit's.** On the ZTron lane the demo installs the same never-recognizing observer `BDTouchObserver`
  (demo code, logging only) beside the `DragGesture`, so one drag yields both `T` (UIKit) and `S` (what `tracker.add` received: time,
  position) streams. Compute M1's winner and M2's winner on both streams for every drag: the systematic difference per OS
  (BTN-s2: −5 % at 1500 pt/s on 17.5, −14 % at 4000 on 18.6) is either a timestamp artefact (frame time vs touch time: the `S`
  times cluster on frame boundaries while `T` times do not) or a position artefact (coalescing / prediction). The design takes the
  estimator that reproduces native's v₀ from the `S` stream; if that needs a stream-specific form (a different span, a correction
  for frame-stamped times), it is written down with the measurement, never a per-OS constant.
- **M4, the hold rows.** The 27.0 hold dependence (2128 / 1873 / 1988) is most likely the evaluation point: with a hold, `e = newest +
  1/60 s` moves the 100 ms window's start later and drops the oldest, fastest sample of an eased-out drag; 17.5 is invariant because
  its `onEnded` time equals the last change's. Under an estimator anchored at the moves the hold cannot enter; the rows confirm it
  (`presets` holds 0 … 1 s on 18.2 and 26.4.1, ZTron vs native, one number per speed within the repeat spread).
- **M5, the two-axis stop.** `diagonal` sweeps (0–90° × 350–700) on the two-axis `ScrollView`: the travel per axis after the lift,
  native vs ours, with the stop time per axis from the `O` stream; expected: the slow axis's untraveled remainder is `≈ 5 · sin θ`
  pt natively (vector rule) and ≈ 5 pt on ours. Also one row where one axis crosses an edge and bounces while the other decays:
  does native stop the decaying axis on the vector including the spring's velocity, or on its own? (Decides §4.3's scope.)
- **M6, the gate decisions.** Re-run BTN-s3's comparison (`cmp.py`) on the new lanes: wrong fling / rest decisions native vs ours,
  before and after the build (today 4–5 of 86, all clamped near the gate).

Decision rule: the formula that gives 0 wrong decisions of N on-screen and clamped, a v₀ within ±3 % of native's fitted value on every
profile (BTN-s2's native-to-native precision), no hold dependence beyond the repeat spread, and the slow axis within 1 pt of native.

## 4. The rule (proposed D124)

### 4.1 Estimator E (R1, R2)
The release velocity on an axis is the mean of the pan velocity at the last three move samples, where the pan velocity at a sample
is the finger's displacement over the 50 ms before it (today's `gateVelocity`, evaluated at that sample instead of only at the
newest; interpolated, clamped to the oldest sample, and over moving samples only if M1 (d) wins). With two samples it is the pan
velocity at the newest; with fewer, 0 (the gesture fallback as today). The lift time never enters: `ungatedVelocity(at:)` keeps its
signature for the callers and ignores `liftTime`; `liftTolerance` and `window` go, `timeConstant` goes with the least-squares fit.
The gate stays `|(gx, gy)| ≥ 250` over the scrolling axes, with `g` = the pan velocity at the newest (moving) sample, so the gate and
the start velocity are one family of quantities, as in UIKit. `lastMotionVelocity` becomes E ungated (UIKit seeds the spring-back
with the pan's velocity: one estimator for both paths, BTN-s2's "cleaner alternative", l.66–68); scroll-target behaviors and the
paging knob see E ungated, as they see the fit today. The catch's fling acceleration runs after it, unchanged.

### 4.2 Why this and not a tuned fit
The fit's three free constants (window, τ, the evaluation point) were calibrated on three 27.0 flings; every residual of §1 is a
drag those constants did not see (short, eased-out, held, clamped). UIKit's quantity has no free constant but the 50 ms span and
"three", both measured; and its anchoring at the moves removes the lift-time semantics (`DragGesture.Value.time` differs between
17.5 and 27.0, `ReleasePipeline.swift` comment at `start = now()`) from the physics altogether. If M3 shows the `S` stream needs a
stream-specific form, that form is the one with a measured reason, not a re-tuned window.

### 4.3 Two-axis stop S (R3)
When both axes decay naturally (no target, `landsOnRestPosition == false`, no edge hand-off on either) they share one stop time:
`t_stop = time(toSlowTo: thresholds.velocity)` of a `Decay` whose initial velocity is `hypot(vx, vy)` (both axes share `k`, so the
vector speed is `|v₀| · exp(k t)`), and each axis settles at `position(at: t_stop)`: the slow axis's remainder becomes `≈ 5 · sin θ`
pt, native's. Mechanism: `AxisMotion.decay` gains an optional `settleTime` (absolute) that `sample(at:)` and `endPosition` honour
instead of `decay.duration`; `ReleasePipeline.endDrag` sets it on both motions after `motion(ix / iy)` when the condition holds
(l.126–127). With a target, a hand-off or a spring on either axis each axis settles as today (M5's edge row may extend the shared
stop to "the decaying axis stops when the vector including the spring's velocity drops under 10 pt/s"; if native does that, it is
a second associated value, the spring's velocity being closed-form too). Pixel snap unchanged.

### 4.4 Calibration and pins
`NativeCalibrationTests` pins today's numbers (fast 3454.0056, medium 1344.1487, edge 1335.2071, 1e-6 relative) as regression
values, not as the oracle. E changes them by the 1–2 % BTN-s2 measured; they are re-pinned only to values that equal native's fitted
v₀ (3457 / 1350 / the edge fixture's native) within the fit's ±1 %, with the fixtures re-recorded on 18.2 and 26.4.1 through
`CalibrateUITests` (native and ZTron lanes) so that the pinned fingers are this Mac's. The bounce-back seeds (`topFingers` /
`topBounce`, `edgeBounce`) have native data too: the same rule.

### 4.5 SPEC and docs
SPEC S6 "Release velocity" (l.309–320) amendment 3: the estimator and the gate quantity as measured (M1 / M2's winners, with
their numbers), the moves-only anchoring stated as the rule; S6 "Rest" (l.329): the vector stop for two natural axes. Parity row 68
→ full, or the measured remainder with its number. `PHYSICS-calibration.md` release row and the new fixtures' OS.
`docs/progress/BTN-s3.md` Open 1–3 → pointers here. Orchestration item 11 closed, D124.

## 5. Tests (build)

- Physics (host, `scripts/test-physics.sh`): `VelocityTrackerTests`: the three-sample mean on the recorded `T` fixtures equals
  native's v₀ within 1 % (fast, medium; slow held → gate 0), lift invariance (holds 0 / 0.05 / 0.25 / 1 s give one value), two
  samples → the newest pan velocity, one → 0, moving-samples-only gate on a clamped tail (a 300 pt/s drag whose last 4 samples
  repeat one location flings; today it rests), 60 vs 120 Hz streams of the same finger agree within 2 % (or M2's time window if
  "three" fails there); `MotionTests`: a 15° two-axis decay's slow axis settles at `position(at: t_vec)` with remainder `5 · sin 15°`,
  both axes settle in the same frame, the shared stop is not applied with a hand-off or a target; `NativeCalibrationTests` re-pinned
  per §4.4.
- Library (`scripts/test.sh -only-testing:ZTronScrollViewTests/ReleasePipelineTests`): the spring-back seed is E ungated; a target
  behavior sees E ungated; `TargetsUITests` / the paging rows for the behaviors' velocities.
- UI (18.2 / 26.4.1, native twins): `ButtonDragUITests.testDragRunningOffTheScreenEdgeFlingsLikeNative` tightened to the repeat
  spread (today 0.7–1.3 ×); new `testFastDragHeldBrieflyFlingsLikeNative` (the hold rows of M4); new `testClampedDragNearTheGateFlings`
  (R2, commanded 275 / 300 off the edge); `ButtonDragSweepUITests` stays opt-in and records the §3 numbers in the handoff.
- The whole demo UI suite on both OSes (every fling changes): PanUITests, ZoomUITests, NestedPagerUITests, RefreshUITests,
  TargetsUITests, PagerUITests, UIKitPanUITests (the UIKit pan path feeds UIKit-timestamped samples: E should match native directly
  there, a check row on 26.4.1 with `.inNativeScrollView`).

## 6. Cost, risk, scope

- Cost: E is O(samples) once per release, cheaper than the fit (two passes today); the tick is unchanged. Nothing per frame.
- Risk: the `S` stream (M3). If `DragGesture` samples cannot give native's v₀ within ±3 % with any moves-only form, the residual is
  documented with the measurement and the two candidate routes for a later decision: UIKit timestamps where the library already
  has them (D60's pan on 26+, D31's observer on 15–16), and `SpatialEventGesture` timestamps on 18+ once SPEC S2's iOS 28
  re-measurement allows it. No per-OS constant is introduced.
- Devices: XCUI drags are the only fingers here; ProMotion and a resting finger (BTN-s3 Open 4) stay a device check, which is why
  M2 settles "three samples" vs "50 ms" from the sweep data (the 120 Hz question is decidable from timestamps alone).
- Not in scope: the 75° refusal (D121), native's `willEndDragging` velocity for a gated release (BTN-s2 Open 5, not observable
  from the pan), item 134's release callbacks (D122 touches `performRelease`, not the tracker; the two merge independently).

## 7. Decision for the user

1. D124: adopt UIKit's estimator (the mean of the pan velocity at the last three moves, 50 ms spans, moves only) and the vector
   stop, re-pinning the calibration fixtures to native's values on this Mac's OSes. The alternative, keeping the least-squares fit
   and fixing only the lift anchoring and the clamped gate, leaves R1's −11 … +10 % on short drags: listed, not recommended.
2. Whether a 20-drag "release parity" sweep per OS (native vs ours, opt-in today) joins the milestone-end gate.

## 8. Order

0. Copy the BTN-s3 notes (`.bds` logs, `cmp.py`, `diag.py`, `replay.py`, `fixtures.py`) into `docs/progress/ITEM11-s1-data/`. 1. §3
(one UI lane, 18.2 and 26.4.1, native and ZTron interleaved; demo-only change for M3's observer). 2. The user's answers to §7. 3. §4.1
+ §4.3 in the physics package with §5's host tests, then the pipeline (`lastMotionVelocity`, `settleTime`), `NativeCalibrationTests`
re-pinned per §4.4. 4. UI rows and the full suites. 5. SPEC S6, parity row 68, `PHYSICS-calibration.md`, BTN-s3 pointers,
Orchestration (item 11, D124), handoff. Independent of items 131–135.

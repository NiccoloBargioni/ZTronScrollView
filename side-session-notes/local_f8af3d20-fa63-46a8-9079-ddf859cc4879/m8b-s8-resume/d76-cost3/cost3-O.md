# cost3-O: D76 cost round 3, engine-off path (C2 first pulled frame, appear, V7)

Base 7f57020 (branch tip ce73fa1 has no `Sources/` commit after it: the patch applies as is). Scratch worktree
`.../scratchpad/s8/d76-cost3/cost3-O/wt`, final library state = scratch commit b2638dc (b13deef, identical).
Patch: `cost3-O.patch` (library + demo meters vs 7f57020), `cost3-O-library.patch` (library only, 5 files).

## Outcome: open
C2 is cut from 2.3-2.6x native to native's level. On 27.0 p the start frame went from 9.8-11.7 ms to 3.7-4.7 ms
median (native 4.3-5.5).
- **Passing rows.** 27.0 p Debug f and L pass 13.12 with 16 pairs. 27.0 p Release n and L pass with 12 and 14 pairs.
- **Failing rows.** Two rows fail on pooled tails only, with the sign test passing in both:
  - Debug n: median 4.69 vs 4.37, p95 8.10 vs 7.46, 7 of 15 above.
  - Release f: p95 7.14 vs 6.46, 6 of 15 above.
- **27.0 forced Debug (16 pairs) fails.** Start-frame median is 5.9-7.0 against NT 4.5-4.9, with 11-14 of 16
  pairs above (head forced was 11-19).
- **Not run.** The 17.5 lanes and the forced Release lane were not run in the timebox: the machine sat at load
  100-900 for most of the afternoon, and the cost lock was shared with cost3-E.
- **Pulled frames.** Median and p95 pass everywhere by about 3x: 1.0-1.2 ms against native 3.9-4.3, and p95 1.7-2.2
  against 5.6-6.0.

## Attribution (C2, 27.0)
1. **First-use conformance lookups.** Measured with an lldb miss logger on `ConformanceState::cacheResult`. cost2-S's
   logger also counted cache hits, so it was flawed. On head, 7 main-thread misses fall on the first pulled frame
   (p), and 9 when forced:
   - SwiftUI's first animation of each animatable leaf type resolves `AnimationFinishingDefinition` (via
     `AnimatableAttributeHelper` -> `swift_dynamicCast` -> extended existential). The types are HeaderSlotLayout,
     ContentTransform, HeaderFadeOverlay, HeaderStretchEffect and `_ClipEffect<HeaderStretchClip>`. Forced adds
     HeaderFallbackFrame and HeaderTranslation.
   - The frame clock's first schedule change looks up `Equatable` for the existential (kind 0x303) and for
     AnimationTimelineSchedule.
   - In Debug this is about 5-6 ms of the 10-12 ms start frame.
2. **Header text re-display at every motion edge.** Measured with an lldb `-[CALayer _display]` logger.
   - Both header text CGDrawingLayers (the 360x197 paragraph and the 181x29 title) re-display on the first frame of
     the pull and again at release start. The cause is HeaderInteractionGate's `.allowsHitTesting(!blocked)` flipping
     inside the header's layer group on the phase edge. cost2-F found the same with the engine on.
   - The profile of the start window [-20, +40] ms over 10 runs shows CA display at 1.9 samples per run, against
     native 1.2.
   - The re-display at each motion's end (at the final scale) stays; it does in native too.

## The change (library, pure SwiftUI, imports unchanged)
- **HeaderHitGate** (HeaderFrameModifier.swift, HeaderHost.swift):
  - The hit-testing half of the D11 gate moves outside the layer group: `.modifier(HeaderHitGate(state:))` after
    HeaderSlotReader.
  - The `.disabled` half stays in HeaderInteractionGate. Moving `.disabled` too was tried (lldb D2) and changes
    nothing in the re-displays.
  - The hit area is the same, because everything the gate now also covers (background, fade) has
    `allowsHitTesting(false)`.
  - lldb D1 shows no DISPLAY at pull start or release start.
- **FirstUseWarm** (new Render/FirstUseWarm.swift). An animated, zero-duration change at appear, inside the appear
  transaction, in values that are drawn identically by construction:
  - **HeaderFrameModifier**: `@State warm = 1`. While it is nonzero, wake() writes `layoutShare` outside [0, 1]
    (-1 or 2). The only reader, `HeaderLiveInput.layoutStretch`, clamps it, so every drawn value is bit-identical.
    `onAppear` -> `warm = 0`. HeaderTranslation's animatableData is now `AnimatablePair(offset, layoutShare)`, so
    the 15 path warms too.
  - **ContentTransform**: a spare animatable scalar `TransformVector.w` (it is in `+`, `-`, `scale` and
    `magnitudeSquared`; `within` ignores it). TransformHost holds `@State warm = 1` and sets it to 0 on appear.
  - **FrameClockDriver**: `@State warmTick = true` keeps the TimelineView unpaused for one tick. That tick returns
    before the counters and before `step` while the clock is off, so `clock.tick` is unchanged.
  - Result: 0 main-thread misses at the pull on 27.0 p (MFIN). Forced has 1: `Hashable` for ObjectiveC.Selector,
    from a generic metadata demangle, not ZTron code; head has it too.

## Checks (27.0, final build)
- **0 px vs engine-off head.** Lossless `simctl io screenshot`, with the status bar frozen at 9:41, at rest (2 s),
  during the 360 pt hold (6 s) and after the release (12.5 s). Both 27.0 p and forced give 0 px and max delta 0.
  - Between launches the home indicator alone differs by 6449 px. That happens head vs head too, so it is noise.
- **S4 / A4 counters** (`-ZTronSeamCounters`) through appear, pull and release:
  - content.body 1, header.builder 2 and header.content 1, as on head;
  - header.frame +1 at appear (the warm re-evaluates the frame leaf once), then the same +1 per motion as head.
- **Unit suites** (scripts/test.sh under the unit lock, 27.0, 11 suites, 129 tests): TransformTests, LayoutHostTests,
  PinchPanTests, HeaderStretchContentTests, HeaderStretchScaleTests, HeaderLayoutFrameTests, HeaderFallbackSlotTests,
  HeaderFadeHostedTests, HeaderSlideBehindTests, HeaderReviewD16Tests and HeaderMathTests.
  - Everything passes except `HeaderFallbackSlotTests.aRuntimeOverflowChangeFollowsTheSameSequence` at q 0.5
    (preferred and forcedFallback). It fails identically on head 72ab52c, so it is pre-existing.
- **Not run: A1-A8 UI rows and the steps harness.** The change touches no gesture or UI path except the header's hit
  gate placement. cost2-F's `testHeaderButtonCatchDuringBounceDoesNotFire` is the sensitivity test for that, and it
  should be run under the UI lock before landing.

## Rejected
- **Gate split alone (p27g, 3 pairs).** It barely moves the start frame: 11.6, 13.8 and 14.7 for n, f and L. The
  lookups dominate.
- **Warm without the gate split (p27d, 8 pairs).** It halves the start frame but still fails: start-frame median
  5.0-5.4 against NT 4.3-4.6, with 5-6 of 8 pairs above.
- **Warm deferred 50 ms after appear (asyncAfter).**
  - The appear frame was better: Debug max-frame median 74.3 against 80.3 with the warm in the appear transaction
    and 79.4 on head.
  - Refused because `HeaderStretchContentTests.anAnimatedSwitchMorphsInsideTheFrame` fails deterministically:
    `mid.count < 10`.
  - Cause: the hosted test never drains the main queue, so the warm never resets. A `stretchContent` switch
    animated before the reset then interpolates from the out-of-range raw share and morphs in fewer frames. That is
    a visible window, so it is excluded.
- **Sub-pixel nudge.** Refused in round 2; not used.

## Appear frame (27.0 p Debug, matched screen, 2 batches of 8 interleaved runs)
"Max-frame" is the costliest frame of the appear window; "window-sum" is all busy time in that window.

| batch | NTs (native ScrollView) max-frame median | head (off) max-frame median | final (O) max-frame median | O above head |
|---|---|---|---|---|
| 1 | 24.9 | 70.9 | 79.9 | 5/8 |
| 2 | n/a | 79.4 | 80.3 | 4/8 |

- Pooled over both batches, 9 of 16 are above head (p 0.40), which is not significant.
- Window-sum medians: 85.6 and 85.7 for O, against 75.0 and 83.5 for head.
- By construction the warm adds its lookups (about 5 ms in Debug) to the appear transaction. The data cannot
  separate that from noise, because the appear frame itself ranges 64-134 ms.
- The appear frame is about 3x native (NTs 25 ms) on head already. That is pre-existing and outside C2.

## V7 (steady pull window +100..+900 ms, 27.0 p Debug, xctrace, 9-11 runs)
- **Totals.** off is 57 samples per 48 frames, about 1.2 ms per frame. With the warm it is 59. Native is 188, about
  3.9 ms per frame, almost all glyph rasterization.
- **Breakdown of the off path per frame.** Most of it is SwiftUI's own display-link render and AttributeGraph
  update.
  - ZTron code is ContentTransform.effectValue at 8.4 samples per run. 5.9-7.1 of that is the DEBUG closure #3:
    `transform.fast/slow` counters, a `notes` string interpolated every slow frame, and
    `ResizeMath.intent` / `normalizedCenter` per frame. **This is Debug-only.**
  - FrameClockDriver tick and `step` / `probeTick`: about 2.2 samples per run (shipping).
  - HeaderSlotLayout placement: 1.7-2 samples per run (shipping).
- **Shipping estimate.** About 1.0 ms per frame, of which ZTron code is under 0.1 ms. The Release pulled frames
  confirm it: median 1.0, against Debug 1.1-1.2.
- **Not cut.** I found no shipping per-frame work that can go without changing what is drawn. A Debug-only option
  is to make the `transform.slow` note lazy, which saves about 0.12 ms per Debug frame.

## C2 rows (stL = start frame: last row ≤20 ms before the pull + the next 3, de-duplicated; ms; final O vs NT)
| lane | speed | pairs | O stL med / p95 | NT stL med / p95 | sign above | verdict | pull med / p95 O vs NT |
|---|---|---|---|---|---|---|---|
| 27.0 p Debug | n | 15 | 4.69 / 8.10 | 4.37 / 7.46 | 7/15 | FAIL (pooled) | 1.22 / 2.16 vs 4.12 / 5.67 PASS |
| 27.0 p Debug | f | 16 | 3.71 / 6.91 | 4.32 / 12.48 | 4/16 | PASS | 1.12 / 2.08 vs 3.98 / 5.98 PASS |
| 27.0 p Debug | L | 16 | 4.44 / 7.96 | 4.50 / 20.34 | 9/16 | PASS | 1.20 / 2.02 vs 4.21 / 5.68 PASS |
| 27.0 p Release | n | 12 (4 void) | 4.18 / 6.18 | 4.75 / 12.72 | 3/12 | PASS | 1.14 / 1.84 vs 4.32 / 5.81 PASS |
| 27.0 p Release | f | 15 (1 void) | 4.05 / 7.14 | 4.33 / 6.46 | 6/15 | FAIL (pooled p95) | 0.99 / 1.93 vs 3.85 / 5.57 PASS |
| 27.0 p Release | L | 14 (2 void) | 4.37 / 26.65 | 5.45 / 58.19 | 4/14 | PASS | 1.00 / 1.70 vs 4.20 / 5.73 PASS |
| 27.0 f Debug | n | 16 | 5.89 / 9.12 | 4.46 / 4.96 | 14/16 | FAIL (sign + pooled) | 1.50 / 2.29 vs 4.28 / 5.88 PASS |
| 27.0 f Debug | f | 16 | 6.73 / 9.22 | 4.92 / 6.12 | 11/16 | FAIL (pooled) | 1.29 / 2.83 vs 4.12 / 6.07 PASS |
| 27.0 f Debug | L | 15 (1 void) | 7.00 / 10.16 | 4.64 / 6.64 | 14/15 | FAIL (sign + pooled) | 1.35 / 2.18 vs 4.13 / 5.68 PASS |
| 27.0 f Release, 17.5 Debug / Release | - | not run (timebox) | | | | | |

27.0 forced residual (unattributed):
- lldb shows no DISPLAY at pull start on forced (DF1) and 1 main-thread miss (Selector Hashable, also on head).
- xctrace start window [-20, +40] ms, 5-6 runs each: O 5.5 samples per run, NT 7.4, head 17.0. Under the profiler,
  the forced start window is at native level and the remaining meter excess (about 1.5-2.4 ms) does not show up as
  main-thread samples. The next step is a busy-meter + signpost breakdown of the forced start rows: which of the
  4 rows is high, and whether it is the frame before the pull.

Head before (p27d, 27.0 p Debug, 8 pairs):

| speed | head (off) stL med / p95 | NT stL med / p95 | pairs above |
|---|---|---|---|
| n | 9.76 / 11.67 | 4.26 / 4.90 | 8/8 |
| f | 11.73 / 18.52 | 4.53 / 5.07 | 8/8 |
| L | 11.30 / 37.53 | 4.75 / 5.80 | 3 pairs, 3/3 |

Loads per run were < 30; void = host stall (an interval or a frame > 100 ms in the windows, start rows included) or
a meter lead < 0.3 s.

## M1 15.0 / 16.0 checklist (not run here)
1. 15 path warm: the header15 `onAppear` sets warm to 0, and HeaderTranslation's pair includes the share. Check
   0 px at rest, hold and after against head, with `-ZTronForceAllFallbacks` and on a real 15.0 runtime.
2. The `compositingGroup` layer group on 15-16 with HeaderHitGate outside it: run the cost2-F catch test, so that a
   bounce catch does not fire the header button.
3. Run the C2 row with 8 or more pairs: n and f on 15.0 and 16.0 Debug.

## Risks
- The out-of-range share is a by-construction invariant: every reader of `layoutShare` must clamp. Today the only
  reader is `HeaderMath.layoutStretch`. A future reader that does not clamp would draw the warm.
- The warm needs an animated transaction at appear. A container created inside a `disablesAnimations` transaction
  would not warm (it would be no worse than head).
- The appear transaction carries about 7 more conformance lookups. These are one-time per process for each type
  (the cache is global), so only the first container pays them.

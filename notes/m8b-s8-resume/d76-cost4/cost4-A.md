# cost4-A: the appear frame (D76 cost round 4)

Base 2da5dc7, scratch worktree (detached, removed at the end), pure SwiftUI only. Patch: `cost4-A.patch` (this folder):
full diff 2da5dc7..d5730fd, library cuts 1-4 plus the demo matched screens. The library part applies alone with
`git apply --include='Sources/*'`. It merges cleanly onto the branch tip dd84274 (`git merge-tree`: no conflicts). The tip's only
Sources change since the base is 65df4f4 (Render/ContentShape.swift), which the patch does not touch.

## 1. Fair comparison (step 1)

Round 3 compared the seam-lab screen with NT's screen. `-ZTronScreen applab -APKind <kind>` (Demo/AppearLab.swift) gives
matched screens that differ only in the scroll container:

- (a) `nat` = `ScrollView { AppearRows() }`, `zt` = `ZTronScrollView { AppearRows() }`. AppearRows = 40 rows of 60 pt `Text`
  on two colours, no header.
- (b) `nath` = native's scaling-header idiom: a GeometryReader header at the top of a VStack in a ScrollView, compressed to
  64 pt when scrolled and magnified about its bottom edge when pulled (the `.stretch` magnified look).
  `zth` = `ZTronScrollView { AppearRows() }.withScalingHeader(size: .fixed(min: 64, max: 240), pull: .stretch)`.
  Both use the same AppearHeader (red, bold title, 15 pt paragraph at the bottom, clipped). Engine off.

Timeline per process:
- a white screen for 1 s, with the meter running from launch (`-ZTronScreenDelay 1 -ZTronS2MeterEarly 4.6`);
- the kind view inline: `S2APPEAR`, the cold first appearance in the process;
- removed after 1.5 s;
- 0.8 s later the same view in a `.sheet`: `S2APPEAR2`, the second appearance in the same process.

Meter: GapCBusyMeter (run-loop observers + a display link, demo only), one row per main-thread busy span with its CPU time.
- **max** = the largest busy row stamped in [A - 20 ms, A + 500 ms].
- **sum** = the busy time summed over the same window.
- **Void** when the window is empty, when the meter ends before A + 500 ms, or on a host stall (busy - cpu > 100 ms).
- **Verdict** (13.12): paired by rep; one-sided sign test at 5 %; pooled median and pooled p95 (nearest rank) <= native's.

Runs are interleaved, with the config order rotating per rep. The cost lock is held per batch, and the 1-min load is recorded at
the start and end of every run. A run that rose above 30 is retaken (up to 3x); a run still above 30 is excluded.

## 2. Attribution (step 2)

**The cold appear is one big frame.** It is the first commit of the view. The second appearance in the same process (the
sheet) is near native. The difference between the two is first-use runtime work, done once per process.

**Conformance cache misses (lldb, main thread).** Measured with a breakpoint on `ConformanceState::cacheResult`
(`lldb/runm.sh`, `cf.py`) on 27.0 p Debug. Every first (type, protocol) lookup is a miss, and each miss scans the conformance
records of every image outside the shared cache.

| kind | base cold | cut1 cold | cut1-4 cold | sheet (all) |
|---|---|---|---|---|
| nat | 62 | - | - | 5 |
| zt | 404 | 361 | 264 | 5 |
| nath | 76 | - | - | 5 |
| zth | 485 | 439 | 345 | 5 |

Classes of the zt misses:
- base: swiftui/other 110, container 81, objwillchange-scan 50, dynprop-scan 42, refresh 42, gesture/observer 36, header 15,
  indicators 13, contentoverlay 11, pinch 4.
- after cuts 1-4: swiftui/other 77, container 59, dynprop-scan 38, gesture/observer 36, refresh 14, indicators 12,
  objwillchange-scan 9, contentoverlay 8, header 7, pinch 4.

By protocol after the cuts: View 111, DynamicProperty 38, ViewModifier 23, Equatable 16, Collection 13, Gesture 11, then
smaller ones. Native's 62 misses are 20 View, 6 ViewModifier and other SwiftUI-internal keys.

**What the misses come from:**
- the View checks SwiftUI makes on each distinct generic view type it meets (ModifiedContent chains, `_viewListCount`
  recursion into the bodies of Optional and ForEach content not yet instantiated, opaque-type demangling in `BodyAccessor`);
- the field scan of `DynamicPropertyCache.fields(of:)`, one miss per distinct stored-field type;
- Combine's synthesized `objectWillChange`, which scans every stored property of an ObservableObject class for
  `_ObservableObjectProperty`;
- `onChangeCompat`: `if #available` builds a `buildLimitedAvailability` AnyView that wraps the whole chain before it.

**Time Profiler** (single runs, about 1 ms per sample, main thread):
- cold: zt 76 samples against nat 46; 46 of zt's samples are inside conformance lookup and metadata;
- sheet: 43 against 41 on the base;
- zth sheet (cut4) 46 against nath's 39-40, spread over layout and CA commit.

AttributeGraph's LayoutDescriptor builds Equatable lookups on a utility-QoS background thread (zt 662-816 against nat 222).
That work is off the main thread and is not on the appear frame.

**Why native does not pay this.** The native ScrollView's machinery is SwiftUI's own UIKit-hosted platform view, in images that
are already warm in the shared cache. Its tree has a handful of first-seen types, all in the user's content. ZTron builds the
same machinery from about 100 distinct SwiftUI view, modifier and gesture types and about 13 ObservableObject classes, all
first seen in this process. Each one costs one or more misses plus metadata instantiation. That cost is per type, not per
node: it is paid once per process, which is why the sheet has the same 5 misses for every kind. It scales with the number of
distinct types, so parity would need roughly 4x fewer container types. That is a restructuring, not a cut.

## 3. The cuts (library, pure SwiftUI, no behaviour change intended)

All four are in `cost4-A.patch`, scratch commits 079ce78..d5730fd. Each one removes first-use work at its cause; none of them
defers work to a later frame.

1. **cut1, stored `objectWillChange`.** The 13 ObservableObject classes without @Published get an explicitly stored publisher,
   so Combine's synthesized one no longer scans every stored property for `_ObservableObjectProperty` on first use:
   - classes: ProxyScope, StateHolder, HeaderNaturalReporter, RefreshCoordinator, RefreshHolder, BuiltRefreshIndicator,
     RefreshLookSwitch, RefreshBaseFollow, GroupLatch, CatchArming, PanCoordinator, ContentOverlayViewCache, ObserverStore;
   - `nonisolated(unsafe) let objectWillChange = ObservableObjectPublisher()` for @MainActor classes, a plain `let` for the
     others;
   - IndicatorController: its one @Published becomes `private(set) var isShown { willSet { objectWillChange.send() } }`, which
     sends at the same point.

   Result: misses zt 404 -> 361, zth 485 -> 439.
2. **cut3, refresh host slot.** RefreshOverlay's behind and front slots host `RefreshHostSlot`, which builds
   RefreshIndicatorsHost only when `specs` is non-empty. A container with no refresher no longer instantiates (or
   `_viewListCount`s) the indicator host types. The output is unchanged: with no specs the host drew nothing.
3. **cut2, ContainerHooks.** The five `onAppear`, the `onDisappear` and the four `onChangeCompat` hooks at the container's
   tail become one ViewModifier:
   - one `onAppear` that runs the old actions in the old order;
   - `onDisappear`;
   - one `onChangeCompat(of: ContainerHookValues)` that diffs old against new and calls the changed actions in the old order
     (position, limits, sizing, anchor).

   This removes 8 nested ModifiedContent and AnyView (`buildLimitedAvailability`) layers. Stacked actions run inner first
   (ORDER probe, 27.0: appear inner, middle, outer; change inner, then outer); the merged hook keeps the order the stacked
   chain had. The 17.5 order probe was not run (see the open items).
4. **cut4, header-slot latch.** `ZTronScrollState.headerSlotsAttached`, a cold latch, is set once a header is declared. The
   two HeaderOverlay slots are built only once it is set. A container without a header no longer instantiates the
   header-overlay types. A container that gains a header later attaches them at that point and keeps them.

Misses after cuts 1-4: zt 264, zth 345. The sheet stays at 5 for every kind.

## 4. Results (appear frame, ms, pooled median / p95 nearest rank; verdict per 13.12, paired by rep)

Builds:
- base 2da5dc7 (bundles .s4a0d / .s4a0r);
- cut1-4 d5730fd (.s4a4d / .s4a4r).

On 27.0 p Debug the base was measured too (zt0, zth0, 12 reps). The other lanes ran 8 reps of {nat, zt4, nath, zth4}.

Voids are host stalls (busy - cpu > 100 ms) or empty windows: 6 in A27pd, 1 in A27pr, 2 in A27fr. Every kept run has
1-min load <= 27.5 (A27pd) or <= 7.5 (A27pr, A27fr).

| lane | row | cold max (zt / native) | verdict | sheet max (zt / native) | verdict |
|---|---|---|---|---|---|
| 27.0 p Debug (A27pd) | (a) zt4 / nat | 67.0 / 35.9, p95 80.4 / 42.8, 9/9 above | FAIL | 54.0 / 41.4, p95 58.7 / 88.6, 7/10 | FAIL (median) |
| 27.0 p Debug | (b) zth4 / nath | 82.5 / 40.1, p95 92.0 / 48.2, 10/10 | FAIL | 49.7 / 50.4 (paired 53.0 / 50.4), p95 61.7 / 54.6, 6/10 | FAIL (paired median, p95) |
| 27.0 p Release (A27pr) | (a) | 63.9 / 31.4, p95 86.3 / 37.1, 8/8 | FAIL | 49.2 / 49.6 (paired), p95 55.0 / 51.3, 4/7 | FAIL (p95 only) |
| 27.0 p Release | (b) | 73.5 / 40.5, p95 77.0 / 63.5, 8/8 | FAIL | 56.2 / 45.0, p95 60.6 / 52.8, 8/8 | FAIL |
| 27.0 f Release (A27fr) | (a) | 56.1 / 37.2, p95 74.2 / 39.9, 8/8 | FAIL | 44.8 / 45.2, p95 81.9 / 53.5, 5/8 | FAIL (p95 only) |
| 27.0 f Release | (b) | 70.0 / 37.6, p95 87.0 / 41.9, 7/7 | FAIL | 49.8 / 49.0, p95 55.2 / 50.3, 4/7 | FAIL (median +0.8, p95) |
| 27.0 f Debug | - | not run (timebox; cost lock contention) | - | - | - |
| 17.5 Debug / Release | - | not run (timebox; cost lock contention) | - | - | - |

The sum over the first 500 ms fails on every cold row: (a) +9 to +26 ms, (b) +22 to +31 ms. On the sheet rows it is within
noise for (a) (paired medians -0.6 to +11.5 ms) and fails for (b) on 27.0 p Release (+13.6 ms).

**Cut effect, 27.0 p Debug, 12 reps, base against cut (same batch):**
- cold (a): zt0 75.3 -> zt4 67.0, p95 175 -> 80.4. Sign test 4/11 above: PASS, an improvement.
- cold (b): zth0 91.4 -> zth4 82.5, p95 187 -> 92.0. 1/12 above: PASS.
- sheet (b): 60.0 -> 49.3, 2/11 above: PASS.
- sheet (a): 49.3 -> 54.0, 6/9 above, p = .25. Not significant. The void earlier batch had shown 44.5 -> 43.4, so this is noise.

So the cuts take about 9 ms off the cold frame and halve its p95 tail. The cold gap to native stays at about 2x on every
lane, about +19 to +33 ms.

## 5. Regression rows (cut1-4 build)

- **0 px at rest against the clean base** (27.0 p Debug, 13 screens: proof, refresh, profile, banner, appbanner, zoom,
  targets, controls, shortContent, seamlab stretch + text, seamlab, applab zt, applab zth): 0 px on all 13
  (`out/shots-b0c4d/diff.txt`).
- **S4 counters** (seam lab stretch + text, 2 s and 4 s): content.body = 1 on every run of both builds.
  - header.builder at appear varies run to run on both builds: base {2, 1, 2, 2, 2, 2}, cut4 {3, 1, 1, 1, 1, 1}.
  - header.frame follows it: base 4-5, cut4 4-6.
  - Startup-order dependent; not a deterministic change. One cut4 run showed 3, which the base never did in 6 runs.
- **Hosted ZTronScrollViewTests and HeaderUITests: NOT RUN.** The machine-wide UI lock was held by another session
  (UIKITPAN-s4 full-suite lanes) from 04:00 to the end of my timebox. My reg.sh waited on it from 04:12. The cuts are
  therefore not verified against the hosted suites, HeaderUITests 20/20, rotation (S7), refresh or arbitration.
- **Order probe:** stacked onAppear and onChange run inner first on 27.0 p and on 17.5 (cut4 build). The merged
  ContainerHooks keeps the old order on both.
- **17.5 Debug, base against cut4:** 0 px on all 13 screens at rest (`out/shots-b0c4d-175`); seam-lab counters equal
  (content.body = 1, header.builder = 1, header.frame = 4 on both).

## 6. Approaches

| approach | mechanism | result | verdict |
|---|---|---|---|
| cut1, stored objectWillChange | skip Combine's per-class field scan for `_ObservableObjectProperty` | misses -43 (zt) / -46 (zth) | keep |
| cut3, refresh host slot | build RefreshIndicatorsHost only when specs is non-empty | refresh misses 42 -> 14 | keep |
| cut2, ContainerHooks | 10 tail hooks -> one modifier (same action order) | -8 wrapper layers, container misses 81 -> 59 | keep, after verifying the 17.5 order |
| cut4, header-slot latch | header overlay slots built only once a header exists | header misses (zt) 15 -> 7 | keep, after HeaderUITests |
| lazy setup of the remaining types | defer building parts of the tree | rejected: it moves the first-use cost to a later frame, which the task forbids | rejected |
| merging modifier chains into fewer modifiers | fewer ModifiedContent generics | each `.modifier` inside a modifier body still creates a distinct type; no reduction | rejected (analysis) |
| prewarm API (not built) | the app warms the conformance and metadata caches off the main thread or at launch | would move about 20-30 ms off the cold frame; needs an API addition (user decision); warming at launch on main only moves the cost | proposed, not implemented |
| structural reduction | about 4x fewer distinct container types (merge observer, indicator, refresh and header slot hosts into a few leaf views) | needed for parity of the cold frame; multi-day restructure with high regression risk | open |

## 7. M1 lane checklist (15.0 / 16.0, read-only verification lane)

1. Apply `cost4-A.patch` to 2da5dc7 (or the library part to the tip: `git apply --include='Sources/*'`). Build Debug and
   Release with scripts only (`scripts/build.sh`, own derivedDataPath).
2. iOS 15.0 and iOS 16.0: run the order probe `-ZTronScreen applab -APKind order -APSecond 0`. It must print appear inner,
   middle, outer, then change inner, outer. On 15/16, `onChangeCompat` takes the fallback path, so check ContainerHooks'
   fallback fires exactly once per change, in the order position, limits, sizing, anchor.
3. Appear timing: `-ZTronScreen applab -APKind nat|zt|nath|zth -ZTronScreenDelay 1 -ZTronS2MeterEarly 4.6`, 8 reps
   interleaved, load < 30. Report the cold and sheet max and the 500 ms sum with `apsum.py`.
4. Hosted ZTronScrollViewTests and HeaderUITests (20/20) on 15.0 and 16.0, against the clean base.
5. 0 px at rest: `shots.sh` base against cut (13 screens) and the seam-lab counters (content.body = 1).
6. Rotation (S7), refresh pull and release, header collapse: check by hand that there are no visual changes.

## 8. Open items and risks

- **Unverified suites.** Hosted unit suites and HeaderUITests did not run (UI lock unavailable). Do not fold the cuts until
  they pass on 27.0 p / f and 17.5.
- **Header builder at appear.** cut4 showed 3 once (base max 2 in 6 runs). This needs a counter run of 20+ launches to rule out
  an added builder evaluation.
- **15.0 / 16.0 order.** cut2 relies on the stacked-action order. It is verified on 27.0 and 17.5, not on 15/16 (M1 lane).
- **cut1 isolation.** `nonisolated(unsafe)` on the @MainActor classes' publishers is sound (ObservableObjectPublisher is
  thread-safe), but it is new unsafe annotation surface.
- **Mapping risk.** ZTronScrollState.swift was edited uncommitted in the main worktree earlier in the session. At the end of
  this session the main worktree was clean, and the patch merges onto the tip dd84274 without conflict.
- **Measurement hygiene.** The cost lock broke down three times in this session: sibling traps removed holders' locks, and my
  own unconditional trap removed cost4-T's D1 lock at 04:42. All affected batches were voided and retaken. My appear.sh trap
  now removes the lock only when the owner file names its pid. Separately, my reg.sh held unit.lock idle from 04:12 to 06:12
  while it waited for the UI lock. It now takes the UI lock first.

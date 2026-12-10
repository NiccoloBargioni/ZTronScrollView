# spike-build (M8b-s9 D76 spike: the crisp magnified header on SwiftUI's asynchronous renderer) · 2026-12-08

Scratch branch `claude/spike-async-engine` on `claude/d76-engine-s9` c842d8b. Never folded, never pushed. Final sha: see the end of this file.
Scripts and logs: `spike-build-logs/` here (bin/ = the scripts, res/ = result blocks, out/ = frame logs, cap/ = captures).

## Answer in one paragraph
SwiftUI's asynchronous renderer does run the header's effect off the main thread once the probes are out of the view tree (27.0 and
17.5: 118 of 118 armed effect evaluations of an animated pull, 58 of 58 of a refresh pull, 87 of 87 of a morph; the sample of a 12 s pull
shows the AsyncRenderer thread and 5.5 % busy main samples against 43 % with E, 3.9 % with the engine off), and writes made from the
effect on that thread land in the same drawn frame: 0 stale frames through whole animated pulls, releases and refreshes, and held frames
at s 1.25 and 1.5 are pixel-identical to E (header region, 0 px). But 18.6 item 2 as written cannot work, for two reasons found by
building it: (1) SwiftUI REBUILDS the header's layers when the probes leave (UIView-backed layers become plain layers: new CGDrawingLayer,
new clip layer, new group class), so the layers "the at-rest walk found" are dead objects by the first magnified frame (AR config: no
write lands, 163 of 177 magnified frames blurred, the same as off); (2) the layers the effect must write exist only after that rebuild,
and the effect cannot find them. With one more delta, "find them again after the probe left, on the main thread, by the header's window
rectangle" (config A), A runs and then costs: one stale frame at the start of the first pull after each flip (s 1.003 to 1.033, q 0.968
to 0.997: 0.3 to 3.2 %; fast and finger-like pulls, 1 to 3 per run), and every layer SwiftUI creates or resets while the header is
magnified (text appearing mid-pull, header text changing mid-hold: 143 to 248 stale frames per run, q down to 0.66), which E handles in the
same commit and A cannot under the delta. A reset observer that writes from the notifying thread (outside the delta) fixes the reset case
(tick: 0 stale) and not the new-layer case (app: 143 stale). Keeping the probes out after the first flip with a synchronous locate at each
pull's rising edge removes the start frame from the second pull on (APK: pn pf pL ref mrp mrs 0 stale; fin 2: one per process
start-up). So A is never as good as E and is worse than E in those cases: feasible = false.
The forced (15-16 emulation) lane never uses the async renderer: 0 armed effect evaluations off main in 14 of 14 runs (the touch
observer's UIKit view keeps the hosting view on the main-thread renderer), so there A only removes the probes' own cost; its stale
frames are the same as on 27.0 preferred.

## Branch and build (from the sha at the end)
- Worktree used: `/private/tmp/claude-501/s/811058051006/scratchpad/s10/spike-build/w` (removed at the end; `git worktree add <dir> claude/spike-async-engine`).
- Library: `scripts/build.sh`. Scope gate: `scripts/check-uikit-scope.sh` (spike variant: 0 violations on 119 files; `--self-test` 25 / 25;
  the variant adds rule 4: the effect-reachable file `ScalingHeader/UIKit/HeaderRasterAsync.swift` imports only QuartzCore and
  Foundation, no `UI*` type, no `MainActor`, no `DispatchQueue.main`, no `assumeIsolated`).
- Demo app (Debug), per config the same binary: `ZS_SCHEME=ZTronScrollViewDemo scripts/build.sh -project Demo/ZTronScrollViewDemo.xcodeproj
  -configuration Debug -derivedDataPath <dd> ARCHS=arm64 ONLY_ACTIVE_ARCH=YES`, then copy the .app, `PlistBuddy Set :CFBundleIdentifier`,
  `codesign --force --deep --sign -` (`bin/buildapp.sh <name> <Debug|Release|...> <bundle id> [extra args]`).
- Release: the same with `-configuration Release` (`bin/buildapp.sh er Release dev.ztron.ZTronScrollViewDemo.sp.er`).
- TSan: add `-enableThreadSanitizer YES` (`bin/buildapp.sh tsan Debug dev.ztron.ZTronScrollViewDemo.sp.tsan -enableThreadSanitizer YES`).
  Launch with `xcrun simctl launch --console-pty`; the Main Thread Checker needs
  `SIMCTL_CHILD_DYLD_INSERT_LIBRARIES=/Applications/Xcode.app/Contents/Developer/usr/lib/libMainThreadChecker.dylib` (`bin/tsan.sh`).
  Self-tests in the demo prove both tools are live: `-ZTronSpikeTsanSelfTest 1` (2 race reports), `-ZTronSpikeMtcSelfTest 1`.
- Hosted: `scripts/test.sh -only-testing:ZTronScrollViewTests/HeaderRasterAsyncTests` (13 tests; plus HeaderRasterEngineTests,
  HeaderRasterCoreTests, AvailabilityTests).

## Launch arguments (demo, `-ZTronScreen seamlab -ZTronHeaderBehavior stretch -ZTronSeamHeaderText 1` + the pull below)
| config | arguments | meaning |
|---|---|---|
| off | `-ZTronForceRasterDensityOff 1` | D69 rendering (off + KF in the old harness) |
| E | (none) | today's main-thread engine |
| A | `-ZTronSpikeAsyncEngine 1` | async path, layers found again after the probe left (the build that works at all) |
| AR | A + `-ZTronSpikeAsyncRecorded 1` | the rule as written: the layers the at-rest walk recorded (dead: 163 of 177 frames blurred, no writes land) |
| AK | A + `-ZTronSpikeAsyncKVO 1` | + a `contentsScale` observer that puts the ledger value back from the notifying thread (outside the delta) |
| AP | A + `-ZTronSpikeAsyncKeep 1` | probes stay out after the first flip; each pull's rising edge finds the layers again synchronously, in the body, before any magnified frame |
| APK | AP + AK | both |
| NT | `-ZTronScreen costnative` (the demo's native screen) | not run by this task |
Diagnostics: `-ZTronSpikeNoProbes 1` (no probe ever), `-ZTronSpikeTree t1,t2` (layer tree with object ids), `-ZTronGapASummary t1,t2`
(prints `ASYNC evalMain= evalOff= armedMain= armedOff= frames= resetsSeen= restores= arms= locate=NxMs ...` per engine),
`-ZTronVerifyFrames start,dur` (frame checker: q = contentsScale / (native * on-screen scale) of every drawn layer, per displayed frame).
Pulls: `-ZTronSpikePull <pt> -ZTronSpikePullDur <s> -ZTronSpikePullHold <s> -ZTronSpikePullDelay <s>` (120 pt = s 1.5, 60 = 1.25);
n = dur 1 delay 1, f = dur 0.3 delay 1, L = dur 1 delay 4, M = dur 0.3 delay 4; `-ZTronP2Steps 8,20,0.0166,3` (state-level scripted
finger-like drag, three cycles), `-ZTronSeamRefresh 2.5` (+ a pull), `-ZTronSpikeTextAppear 0.8` (a new layer mid-hold),
`-ZTronSpikeTextTick 0.4` (header text changing mid-hold), `-ZTronSeamStretchSwitch 3,0.5` (morph to .keepTextSize; with
`-ZTronSeamStretchContent size` the other way).

## Scripts (spike-build-logs/bin)
`lib.sh` (gates, locks, devices), `buildapp.sh`, `run.sh`, `scn.sh` (one pull), `bat.sh <lane> <udid> <bundle> "<cfgs>" "<scenarios>" [forced]`
(scenario battery: frame checker + body counters + ASYNC tallies -> res/<lane>.txt), `asy.sh` (`sample` of a 12 s pull: AsyncRenderer
threads and busy main samples), `cap.sh` (lossless PNG 3.4 s into a hold), `stale.py`, `bodies.py`, `table.py`, `tsan.sh`, `tsanall.sh`,
`uispike.sh` (XCUI finger drags, needs the machine-wide UI lock), `runtest.sh`.
Scenario names in bat.sh: pn pf pL pM p25 (animated pulls), fin (finger-like steps), ref (refresh), app (text appears), tick (text changes),
mrp / mrs (morph to size / back), rest.
STALE = a displayed frame whose q differs from 1 by more than 0.2 % (and, separately, more than 2 %) while the header is magnified.

## Rule text as built (deltasAsBuilt) and what the build does not satisfy
1. Probes (config A and every variant): leave in the update whose body first sees the target stretch share > 0, which is the same
   update that draws the first magnified frame (nothing earlier says a pull is coming), through `.transition(.identity)` (the default
   transition keeps a removed platform view in the tree for the whole animated transaction: the renderer then stays on main until it
   ends); they come back after the restore (a main-thread hop posted by the effect that sees the header back at rest, then the
   probes' gate leaf, which only the probes' slots observe, re-evaluates: header.frame / content / builder counters unchanged).
2. Layers: the at-rest walk records the header's window rectangle, nothing else is used. After the probe left, a main-thread walk from
   the window's layer takes the drawn layers inside that rectangle (5 to 18 ms later; next to the probes' rebuild), records their
   originals and arms the ledger; the effect writes only to those. NOT the layers "the at-rest walk found".
3. Writes: contentsScale, magnificationFilter, minificationFilter, contentsRect (tie bias from an analytic window origin: root origin +
   the effect's own transform applied to the layer's rest origin) and setNeedsDisplay, made by `HeaderRasterAsyncLedger.apply`, which
   the header chrome's `GeometryEffect.effectValue` calls on the thread SwiftUI evaluates it on; the ledger is under an `NSRecursiveLock`
   (recursive only so that the optional reset observer's re-entry is safe; with the observer off an `NSLock` is enough). Originals are
   written back by the effect at the first evaluation at rest and again by the main-thread restore (which also redraws, and clears
   `contents` of the layers the 1:1 test refused).
4. Effect-reachable code: `HeaderRasterAsync.swift` imports QuartzCore and Foundation only, has no UIView, no main-actor state, no
   `DispatchQueue.main` (scope gate rule 4, 0 violations). Not literally satisfied: the effect still calls the engine's main-thread
   `tick` when the ledger is not armed and the thread is main (today's path: probes present at rest, the locate window, a header holding
   a UIKit-backed control, which never arms).
5. Beyond the rule, measured separately: AK (a `contentsScale` observer put on the ledger's layers on the main thread at rest, whose
   handler writes the ledger value back on the thread that was notified, inside the same transaction), AP (probes stay out; the
   rising edge finds the layers again in the body, synchronously, from the window and the rectangle), APK (both).
6. A header that holds a UIKit-backed control: the at-rest walk sees a platform view, the engine does not arm, the probes stay: today's
   main-thread path (hosted test `aHeaderWithAUIKitBackedControlKeepsTodaysMainThreadPath`).
7. Watchdog: when no ledger is armed 0.5 s after the probes were told to leave, the probes come back and E's path resumes.

## Not run (with the reason)
- XCUI finger drag (SpikeAsyncUITests, scripts/uispike.sh): the machine-wide UI lock was held by another session
  (UIKITPAN-s5 integ-27, from 22:08 on) for the whole session; the queued script was killed. A real finger on the header is
  replaced by `-ZTronP2Steps` (state-level, finger-like unanimated steps: 69 of 126 armed evaluations off main on 27.0, 72 of 130 on 17.5).
  The iOS simulator control tool was not usable (the user had not granted access to the private device).
- 17.5 hosted tests and a 17.5 TSan run on the final sha: the 17.5 device was deleted when free disk fell below 8 GB (7.7 to 7.98 GB,
  not ours: our footprint was about 4.5 GB). 17.5 TSan ran 16 of 16 clean on the build before the last three commits
  (ledger return-to-rest report, watchdog, tests; the demo app's engine code is otherwise the same).
- Release lane (compile only is possible; no Release run), the long cost batches, A1-A10, NT config: not part of this task.
- 17.5 on the final sha for the battery (the 17.5 rows are from the build before the watchdog / return-to-rest commits).
- Real iOS 15 / 16: not available on this Mac.

## Evidence by need (details and tables: spike-build-results.md; logs: spike-build-logs/)
- (a) async on: 27.0 p and 17.5, animated pulls n f L, refresh, release, morph: the effect runs off main (118 / 118, 34 / 34, 58 / 58,
  87 / 87 armed evaluations; the first pull in a process has 1 to 6 early evaluations on main before the probes are gone). Finger-like
  steps (`-ZTronP2Steps`): 69 off / 57 on main (27.0 p), 72 / 58 (17.5). A header holding a TimelineView (`app`, `tick`): all on main
  (123 to 131 of 123 to 131), on both OSes (the header holds a TimelineView; the cause was not isolated). 27.0 forced: never off main (14 / 14 runs).
  `sample` of a 12 s pull (27.0 p): off = AsyncRenderer thread, 112 / 2861 busy main samples; E = no AsyncRenderer thread, 984 / 2286;
  A = AsyncRenderer thread, 132 / 2387.
- (b) same frame: see the one-paragraph answer. Captures at s 1.25 / 1.5 (A twice, E twice, off): header region A = E = 0 px at 1.25;
  at 1.5 A = E's second launch = 0 px, E's first launch differs from both by 528 px (max 226: E's own known launch-dependent raster).
- (c) bodies: on 27.0 p the S2COUNT rows (content.body, header.builder, chromeLeaf.body, header.frame, contentOverlay.host.body)
  at t 0.8 / 2.5 / 4.5 / 7 of the 18 A and APK runs of the final sha equal off's: content.body 1, header.builder 1 (2 with the
  morph, as in off), header.frame 6 (4 at rest, 67 for the finger-like steps, as in off). 17.5: equal except one off run with builder 2.
  27.0 forced: content.body and header.builder equal, chromeLeaf.body varies 1 to 3 between runs of off and E too (not attributable).
  An early build published the return to rest through the engine (the header modifier's StateObject): header.frame +1; fixed by the
  probes' own gate model.
- (d) thread safety: Thread Sanitizer, demo, 27.0 p, final sha: 8 scenarios x {A, APK} = 16 / 16 runs, 0 reports, with the Main Thread
  Checker loaded (0 reports; its self-test `-ZTronSpikeMtcSelfTest 1` prints "UI API called on a background thread", the TSan self-test
  2 race reports). 17.5, demo: 16 / 16 clean (before the last 3 commits). Hosted, TSan, 27.0, final sha: 38 tests (HeaderRasterAsyncTests,
  HeaderRasterEngineTests), 0 reports. Hosted without TSan, 27.0 final sha: HeaderRasterAsyncTests 13 / 13; 17.5 earlier commit:
  HeaderRasterEngineTests 25, HeaderRasterCoreTests 5, AvailabilityTests, HeaderFallbackSlotTests all green except the known item 44
  (aRuntimeOverflowChangeFollowsTheSameSequence x4); aFitHeaderPulledMeasuresAtTheSlotWidth green.
- Release (27.0 p, final sha, pn pf, E and A): same as Debug (A 0 and 1 stale frames, 0 / 118 and 0 / 34 armed evaluations main / off).
- A hosted test lesson: a synchronous Swift Testing body on the main queue starves `DispatchQueue.main` hops however long it spins
  the run loop; the pull test is `async`.

## Final sha
claude/spike-async-engine = 426f6a61818ed257a56613da3bbd0e70284b6668 (on claude/d76-engine-s9 c842d8b; patch: spike-build-logs/spike-async-engine.patch). Not pushed, not folded.

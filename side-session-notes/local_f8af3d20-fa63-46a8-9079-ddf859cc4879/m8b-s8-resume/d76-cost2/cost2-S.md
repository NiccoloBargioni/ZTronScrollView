# cost2-S: the D76 pull-start frame (C2 / V1, V2) — 2026-11-08, session d65ceda0, outcome OPEN

Base 72ca7fc + cost-K.patch (K = gap-V ALL flags + -ZTronCostFast 1 -ZTronCostLazyDebug 1 -ZTronCostNoFade 1).
Patches: cost2-S.patch (full vs 72ca7fc), cost2-S-delta.patch (on cost-K.patch: lean chrome + demo diagnostics),
cost2-S-experiments-sources.diff (the refuted library warm-ups, for reproduction only; NOT in the patches).
Lane measured: 27.0 p Debug only (s2s-27, iPhone 18 Pro). Not measured this round: 4 s pull, fast pull, 27.0 f, 17.5,
Release, V2. Reason: the cost lock was held by cost2-F / cost2-P most of the window (waits 02:24-02:44, 03:26-04:04 under
load 340, 04:04-05:07, 05:27-05:35), and the C2 fix candidates all failed or were visible.

## 0. Metric correction (applies to every start-frame number in d76-cost and d76-cost2)
GapCBusyMeter stamps a row with the display link's timestamp (the vsync), but the tick fires late when the main thread is
busy, so the pull's first frame lands in the row stamped up to one frame BEFORE `SPIKE28 pull start`. The round-1
`start` (max of the first 3 rows with t >= pull) missed it: K's real first frame was 6.3-12.7 ms where `start` said 5-7.
verdict.py / st.py now take rows with t >= pull - 0.02 s (LAG env, default 0.02). NT has no such pre-row (2.0-3.7).

## 1. Attribution (27.0 p Debug)
- Time Profiler, pull window [-20, +40] ms, 5 runs, load 9-11: 41 of 88 main-thread samples are the leaf
  `swift_conformsToProtocolMaybeInstantiateSuperclasses` (Swift runtime conformance-cache miss = a scan of every
  conformance record of every loaded image), reached from `AnimatableAttribute.updateValue -> AnimatableAttributeHelper
  .update -> swift_dynamicCast -> tryCastToExtendedExistential -> _checkGenericRequirements -> swift_getTypeByMangledName
  -> createDependentMemberType` (35) and from SwiftUI view-list updates; plus `AlwaysOnBridge.preferencesDidChange ->
  timelineRegistrations.didset -> swift_dynamicCast` and AG `TypeDescriptorCache` layout building (Equatable lookups).
- lldb (breakpoint on swift_conformsToProtocolMaybeInstantiateSuperclasses, logging each new (type, protocol) after
  `ZTronScrollState.scroll(to:)`, lldb/cf.py): 82 first lookups in the first pull, of which ~30 are `SwiftUI.View` /
  `SwiftUI.DynamicView` checks of every branch type of `HeaderFrameModifier.chrome`'s `Group { switch Spike28.variant }`
  (a 6-deep `_ConditionalContent` of ~20 spike variant chains: _DrawingGroupEffect, Spike28DrawnBounds,
  Spike28RasterScale, _CompositingGroupEffect, HeaderRasterTick, ...) — cost-K/d76 spike scaffolding, NOT in 72ca7fc
  and NOT on the branch head; the rest: `AnimationFinishingDefinition` for ContentTransform, HeaderSlotLayout,
  HeaderRasterTick, HeaderStretchEffect, _ClipEffect<HeaderStretchClip>; `DynamicViewList.WrappedList` / `DynamicView` /
  `View` for Optional<HeaderHost> (HeaderOverlay `if let spec`), the 16+/15 `if #available` slot (AnyView), the
  TimelineView content of FrameClockDriver, the tick slot; Equatable for gate / onChange modifier types (AG layouts);
  `AnimationTimelineSchedule`, `_OptionalForKVO<CGFloat>` (the engine's KVO).
- These are first-use lookups of SwiftUI / the Swift runtime, keyed by TYPE, but they are only made when a leaf's layout
  or animated value really changes: a no-change wake does not make them (§2, touch).
- Plain SwiftUI (S2Vec lab, 12 rows, first animation of N new GeometryEffect types at 1 s, 6 reps): cg1 1.5-4.2,
  cg4 3.8-6.2, vec1 (7-scalar custom VectorArithmetic) 0.9-2.4, vec4 4.0-10.0, pair1 1.2-2.8 ms: ~1-2 ms per new
  animatable type on its first animation, in SwiftUI itself.
- First pull adds 1 CALayer (off 56->57, K 62) and makes 3-4 transforms non-identity: no layer-creation cost.

## 2. Approaches (27.0 p Debug, normal pull at 1 s, lag-aware start, NT = costnative both texts)
| tag | mechanism | start ms (range; pooled med / p95 vs NT) | verdict |
|---|---|---|---|
| k1 K | baseline | 5.8-12.7; 6.98 / 12.7 vs 3.25 (4/5 above) | FAIL |
| k1 KC | real FrameClockDriver tick at rest (isClockRunning=true once) | 3.1-8.3; 7.26 vs 3.45 | FAIL (warms only the TimelineView's own list) |
| k1 Kn | REAL animated 0.5 pt pull-direction nudge at 0.3 s | 1.4-6.0; 3.21 vs 3.25 (2/5) | PASS (5 pairs) but visible |
| w2a w | hidden zero-size twin of the chrome types animated once at appear | 6.6-8.4 vs off 4.9-5.5 | FAIL (different generic instantiations) |
| L1 K | lean chrome (one static chain), 8 pairs | 3.7-17.9; 6.69 / 17.9 vs 3.59 / 4.49 (8/8, p=0.004) | FAIL |
| L1 off | lean chrome, engine off, 7 pairs | 5.4-8.8; 6.39 / 8.82 vs 3.66 (7/7) | FAIL |
| T2 KTA | lean + animated no-change wake of the scroll keys (registrar withMutation, no value change) | 6.2-9.6; 7.10 vs 3.68 (6/6) | FAIL |
| T2 Kc | lean + sub-pixel COLLAPSE nudge (-0.1 pt animated at 0.3 s) | 1.2-4.8; 2.69 / 4.77 vs 3.68 / 4.10 | FAIL p95 (6 reps) and VISIBLE |
| T2 offc | same, engine off | 2.0-3.5; 2.93 / 3.53 vs 3.68 / 4.10 | PASS but VISIBLE |
| T3 KW | lean + twin (c,s,k,l) + real clock tick | 1.6-7.8; 6.63 / 7.81 vs 3.59 / 4.40 (5/6) | FAIL |
| T3 offW | same, engine off | 3.0-7.5; 6.75 vs off 10.14 | FAIL (-3.4 ms vs off) |
Unanimated no-change wake (KT) moved nothing either (lldb: 50 of 57 lookups still at the pull).
Visibility of the sub-pixel nudge: simctl screenshots during a 4 s ramp to -0.1 pt vs rest: 8 content rows (the 1-px
row edges) blend (0,255,0) -> (48,216,39), 9648 px differ (control -1.0 pt: 90-130 k px) -> a blurred/stepped frame,
refused by the crispness rule. Any REAL first change is visible by construction; any invisible one is not a change.

## 3. Kept change (cost2-S-delta.patch)
HeaderFrameModifier.chrome = ONE static chain (fade, inner probe slot, tick slot, stretch effect, clip, layer group,
outer probe slot, hit testing, a11y); the spike variant `switch` only under `#if ZTRON_SPIKE_VARIANTS`. Slots draw
nothing without an engine (`HeaderRasterProbeSlot`, `HeaderRasterTickSlot`, `HeaderRasterBoundarySlot`).
Checks: 0 px vs the cost-K build at a 120 pt hold and at rest, K and off (27.0 p); S4: content.body 1, header.builder 1
through pull + release (K, off). NOT re-run: A1 sizes/checker, A3 seams, A4, A6, A7, A8 hops (must run before merge).
It removes ~30 first-use lookups but does not move the start frame measurably by itself (L1).
Demo diagnostics (flags, demo only): -ZTronS2Nudge t,pt,dur; -ZTronS2Layers t,...; -ZTronS2Counters t,...;
-ZTronS2MeterEarly; -ZTronScreen s2vec (S2VecLab.swift); S2APPEAR print.

## 4. What remains and the recipe
- C2 is SwiftUI's and the Swift runtime's own first-use work for the container's leaves, made only by a real layout /
  animated change. ZTron-side levers left: fewer distinct view types consulted on the first change (collapse the 16+/15
  `if #available` slot into one type per process, HeaderOverlay's `if let spec` into a fixed leaf, the TimelineView into a
  leaf whose content type never changes, fewer Animatable chrome types — each new Animatable type costs ~1-2 ms on its
  first animation in plain SwiftUI). Expected gain: a few ms; whether it reaches NT (2-4 ms) is unmeasured.
- In Release the scans are over fewer / smaller images; C2 in Release must be re-measured on the lean chrome.
- If no structural cut reaches NT, the start-frame criterion of 13.12 cannot be met without a visible first change:
  propose to the user either (a) accept the first pull after appear as measured excess (C2 = SwiftUI first-use, NT pays
  its own at its first use elsewhere), or (b) a rule allowing an invisible change — there is none (§2).
- V2 (17.5 first engine raise): not attributed this round. Plan: lldb + profile on 17.5 K vs off at 1 s and 4 s, split
  the first raise (container lookup, contentsScale writes, the class's first KVO observe, the first redraw at density)
  from C2 with the same lldb logger; gcWarm2 already warms KVO on one drawn layer 0.5 s after the probe appears.

## 5. Rule-text deltas
None. The kept change is a pure SwiftUI restructuring inside the library (no UIKit write, no observation, no API).

## 6. Branch mapping (head eda4455, read-only)
`git log 72ca7fc..HEAD -- Sources/` = 21 commits (refresh items 31-39 / D79 / D80, header D78 / D76 .keepTextSize /
D75 fittingContent). Head's chrome is already one chain (no variant switch; it adds `grown:` / `displayScale:` to
HeaderStretchClip), so the lean-chrome part is the head's structure; the D76 engine, when it lands on head, must keep the
probe / tick as slots in that chain (no switch). The remaining C2 sources all exist on head: HeaderOverlay `if let spec`
(HeaderHost.swift:56), the 16+/15 slot `if state.usesLayoutProtocol, #available(iOS 16, *)` (HeaderFrameModifier.swift:26
and :102 — head has TWO such sites now), FrameClockDriver's TimelineView. Head's own first pull is not measured.

## 7. M1 Mac lane (15.0 / 16.0, real runtimes)
- 15.0 and 16.0 use the ChannelStorage + HeaderFallbackFrame path (no HeaderSlotLayout, no Observation): run the start
  frame (lag-aware) K vs NT at 1 s and 4 s, normal and fast, 8 paired reps, load < 30; same for off.
- Run lldb/cf.py on 15.0 (first-pull conformance lookups): the fallback path has its own types (HeaderTranslation,
  HeaderFallbackFrame, ChannelRelay leaves); check the lean chrome removes the View/DynamicView branch checks there too.
- Pixel: lean chrome vs cost-K build at a 120 pt hold and rest, K and off (expect 0 px); S4 counters through a pull.

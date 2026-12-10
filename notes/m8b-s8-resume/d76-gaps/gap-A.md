# gap-A: D76 GAP A, the probes add nothing to the accessibility tree (d76-magnified.md §11.2 C10, §11.5 item 3)

Two sessions: the first run (2026-11-03 23:58 – 11-04 01:24, died on a network drop) and its retry (11-04 07:03 – end),
which reused the first run's worktree, harness and 27.0 data and re-ran everything the drop had broken. Worktree
`scratchpad/s8/d76-gaps/gap-A/wt` at 72ca7fc + `d76-verify-r3.patch` + this gap's scratch flags (`gap-A.patch` beside
this note applies to 72ca7fc and contains r3 + gap-A; `gap-A-delta.patch` = gap-A on top of r3). Own simulators only:
gA-27 (iPhone 18 Pro, 27.0), gA-175 (iPhone 15 Pro, 17.5), gA-186 (iPhone 16 Pro, 18.6), gA-265 (iPhone 17 Pro, 26.5);
one booted at a time; all deleted at the end. XCUI runs held the machine-wide UI lock (`ztron-ui-lane.lock`); walks,
frame runs, counters and PNGs were lock-free on the own simulator (a device mutex per simulator). PNGs: lossless
`simctl io`, 1-min load below 175 (re-taken above it; none needed in the retry). Text tables in `gap-A-tables/`.

Configs (all with the seam lab's text header + extras `toggle,button,field`, `pull: .stretch`):
- **off** = engine absent (D69 rendering, the "engine-off build");
- **des** = verify r3's repaired design `fix2` (`-ZTronSpikeRaster exact -ZTronSpikeRasterBound outer
  -ZTronSpikeRasterForeign allviewsf -ZTronVerifyDesignRules 1 -ZTronVerifyDesignGravity 0 -ZTronVerifyPlatWatch 2
  -ZTronVerifyPlatNeedsDisplay 1 -ZTronVerifyPlatSkipImageCSF 1`): both probes with the design's UIKit flags
  (`isUserInteractionEnabled = false`, `isAccessibilityElement = false`, `accessibilityElementsHidden = true`);
- **repE** = des + `-ZTronGapA repE`: each probe representable gets `.accessibilityRepresentation { EmptyView() }`;
- **obs / obsrepE** = the shipped D31 anchor forced on (`-ZTronForceUIKitObserver`) without / with the same modifier on
  the anchor representable (`-ZTronGapAAnchorRecipe repE`);
- **grp / grprepE** = D77′'s neutral group probe (minimal equivalent, §4) without / with the modifier;
- **bgE** = the shipped header background's accessibility idiom replaced by `.accessibilityRepresentation { EmptyView() }`
  (`-ZTronGapABgRep empty`, §5); **allE** = repE + bgE.
Scenes: **rest**; **h60 / h120** = refresh holds of 60 / 120 pt (`s` 1.25 / 1.5); **bcoll** = the app banner
(`.aspectRatio(16/9, min: 0)`) launched with `-ZTronSeamStart collapsed`: the header is hidden only on 18.6 (walk: its
elements gone); on 17.5, 26.5 and 27.0 the snap does not take and bcoll is a visible banner at rest (its controls listed
and acting); **hid** = the banner scrolled 600 pt (`-ZTronSeamStartY 600`), a truly hidden header (visible height 0, so
the chrome's `.allowsHitTesting(false).accessibilityHidden(true)` is in effect; walk: the header's elements gone);
**bh60** = the banner held at 60 pt; **fast / norm** = 120 pt animated pulls (0.3 s / 1 s) held 1 s.

## 1. Answer

**Outcome: fixed.** `.accessibilityRepresentation { EmptyView() }` on each probe representable (SwiftUI, iOS 15.0 API;
nothing else, and no `.accessibilityHidden` on or around the probe) makes the XCUI tree and the app-side UIKit
accessibility walk identical to the engine-off build, at rest and at holds, on 27.0 preferred, 27.0 forced and 17.5,
and in the 18.6 / 26.5 smoke runs, while the probes keep working: 0 frames off 1:1 at holds and pulls, hops 2 /
0 misses / 0 boundary refusals, counters 1 / 1 / 1, hit testing unchanged, rest and end-of-hold PNGs 0 px vs off
(holds 0 px vs the design without the modifier). The same modifier removes the D31 anchor's extra element
(pre-existing) and the D77′ probe's two. Three more pre-existing findings (engine absent, §5): the shipped header
background's idiom leaves one stray unlabelled element per header (zero-size, or the ambient copy's whole frame; an
`EmptyView` representation removes it and keeps the ambient copy hidden); the header container's resting frame spans
the viewport; a hidden header's controls stay in the XCUI tree (hittable, inert) while the app-side walk drops them.

Why the design's flags fail (measured, 27.0 p walk logs): SwiftUI lists the platform view ITSELF (`HeaderRasterProbeView`,
`HeaderRasterBoundaryView`) in the header node's `accessibilityElements`, and when it does so it writes
`accessibilityElementsHidden = false` on it (1 at `didMoveToSuperview`, 0 at 4.5 s in vc / one / noflags / hosthid / uihid;
it stays 1 with repE). `.accessibilityRepresentation { EmptyView() }` replaces the representable's accessibility with
nothing, so SwiftUI never lists the platform view. Adding `.accessibilityHidden(true)` after it (or around it) makes
SwiftUI build a node again and the containers come back (repEH, wrapRepEH: +2), so the recipe forbids it.

## 2. The recipe (exact)

At the two attachment points of §4.2 (`HeaderRasterAttachment.swift`, SwiftUI-typed):

```swift
.background(alignment: .topLeading) {
    HeaderRasterProbe(engine: engine)                       // inner; HeaderRasterBoundaryProbe for the outer one
        .frame(width: 0, height: 0)
        .accessibilityRepresentation { EmptyView() }        // gap-A: no node, no platform-view child (iOS 15.0 API)
}
```

Rules: the modifier sits directly on the zero-size representable (or on a wrapper that contains only it: wrapRepE is
identical too); never followed by `.accessibilityHidden(_:)` on the probe or a wrapper of it (the chrome's own
`.accessibilityHidden(!visible)` on the whole header is fine: with the header truly hidden, 27.0 p / f hid and 18.6
bcoll, repE is identical in XCUI and in the walk; that hidden hides des's probes from the walk but not from XCUI); the UIKit flags
`isAccessibilityElement = false` / `accessibilityElementsHidden = true` are inert (repE without them is identical) and may
be dropped; `isUserInteractionEnabled = false` stays. Both probes stay (one probe alone is also identical with the
modifier, so the F1 boundary guard costs nothing in accessibility).

## 3. Measurements

### 3.1 XCUI tree (elements, types, identifiers, labels, frames, order; `app.debugDescription` diff, addresses masked)

| Lane | Load | des vs off | repE vs off | Hit testing |
|---|---|---|---|---|
| 27.0 p (UI lock 00:57–01:00, 13 configs) | 11 → 5 | +2 zero-size Other per header: rest {0,62}×2; h60 {−50.2,62}, {0,62}; h120 {−100.5,62}, {0,62} | IDENTICAL at rest / h60 / h120 (20 / 22 / 22 lines) | switch, button, field: same values, frames, hittable in every config |
| 27.0 f (00:41–00:45, 17 configs) | 148 → 16 | same as p | IDENTICAL at rest / h60 / h120 | same |
| 17.5 p + f (07:29–07:35, 37 configs) | 7.8 → 6.3 | +2: rest {0,59}×2; h60 {0,59}, {−49.1,59}; h120 {0,59}, {−98.2,59} (p and f) | IDENTICAL at rest / h60 / h120, p and f | same |
| 27.0 p / f, banner (hidden header, banner hold) | see §3.5 | | | |
| 18.6, 26.5 smoke | see §3.5 | | | |

### 3.2 App-side walk (key window → `accessibilityElements` / `accessibilityElementCount` + `accessibilityElement(at:)` /
subviews; class, frame, element / container, hidden flags, container type, traits, identifier, label, value, child
source and count, order)

| Lane | Load | off | des | repE |
|---|---|---|---|---|
| 27.0 p (ax27c, 2 dumps each) | 186–407 | rest 8 el / 13 nodes; h60, h120 10 / 15 | +2 nodes (the two probe views, containers in the header node) | IDENTICAL (every line, both dumps) |
| 27.0 f (ax27f) | 52–184 | same | +2 | IDENTICAL |
| 27.0 p / f under XCUI (inproc) | 5–16 | same | +2 | IDENTICAL |
| 17.5 p / f (ax175b, retry) | 7–12 | rest 8 / 13; h60, h120 10 / 15 | +2 | IDENTICAL, hops {2:120–133}, 0 misses, 0 refusals |
| 17.5 p / f under XCUI | 6–8 | same | +2 | IDENTICAL |
| 17.5 banner (axhid175) | 12–425 | bcoll 9 / 21 (a visible banner at rest: the collapsed start did not take); bh60 11 / 23 | +2 in both | IDENTICAL; bh60 hops {2:117}, 0 misses |

### 3.3 The probes keep working (repE vs des = fix2, interleaved off / fix2 / repE)

| Check | 27.0 p | 27.0 f | 17.5 |
|---|---|---|---|
| Per-frame checker (`-ZTronVerifyFrames`, r3 with UIKit layers), frames off 1:1 / magnified frames, 2 runs each | fix2 0 and repE 0 at h60 (154–156 / 140–152), h120 (103–136 / 155–156), fast (95–99), normal (177–183); off: every magnified frame off (q 0.8 / 0.667) | fix2 0, repE 0 (h60 241 / 243, h120 240 / 242, fast 97 / 85, normal 182 / 177) | fix2 0, repE 0 (h60 223–251, h120 248–250, fast 100, normal 185); off every frame |
| Loads of those runs | 14–124 | 4–110 | 13–240 |
| Container lookups | hops {2:125–361}, 0 misses, 0 refusals | hops 2, 0 / 0 | hops {2:127–361}, 0 / 0 |
| Counters content.body / header.builder / header.content | 1 / 1 / 1 in 27 of 27 launches (rest, h120, after release × 3 configs × 3) | 1 / 1 / 1 (3 runs each) | content.body 1, header.content 1 in all; header.builder 2 in off 2/9, fix2 4/9, repE 1/9 at load 12–126 (r3 C7's launch-timing effect, off too); low-load rest launches: §3.4 |
| Hit testing in the header (XCUI: switch toggles, button counts, field hittable; frames) | identical per scene in all configs | identical | identical (37 configs) |
| Rest / end-of-hold PNG vs off | 0 px / 0 px (one end-of-hold pair differs only in the home-indicator rows 861–866 pt, off vs off too) | 0 px / 0 px (same home rows note) | 0 px / 0 px (load 4–12) |
| Hold PNG repE vs des | 0 px at h60 and h120, 2 reps (vs off: the crisp header text, 13250 / 19532 px, identical in des and repE) | 0 px | 0 px (vs off 12422 / 17625 px) |

### 3.4 17.5 low-load rest launches (counters)

8 launches each of off / fix2 / repE, interleaved, at rest, 1-min load 4.1–5.4: `content.body` / `header.builder` /
`header.content` = 1 / 1 / 1 in 24 of 24. The `header.builder` 2s of §3.3 (load 12–126, off too) were launch timing
(r3 C7), not the probes.

### 3.5 Banner (hidden header) on 27.0, and the 18.6 / 26.5 smoke runs

| Lane | Load | off | des | repE | obs / obsrepE |
|---|---|---|---|---|---|
| 27.0 p walks, bcoll / bh60 (axhid27p) | 102–210 | bcoll 10 el / 33 nodes (a visible banner at rest here); bh60 12 / 35 | +2 nodes in both | IDENTICAL; bh60 hops {2:112–115}, 0 misses | +1 / IDENTICAL |
| 27.0 f walks (axhid27f) | 174–562 | same | +2 | IDENTICAL; bh60 hops {2:115}, 0 misses | +1 / IDENTICAL |
| 27.0 p / f XCUI, bcoll / bh60 (x-27x, UI lock 07:52–08:02, 44 configs; try 1 at load 165–193 died before its first launch on the harness error kAXError −25218, re-run alone) | 25 → 7 | bcoll 38 lines, bh60 40 | +2 zero-size Other: {0,116}×2; bh60 {−53.4,116}, {0,116} | IDENTICAL (p and f) | +1 {0,116} / IDENTICAL |
| same run, background idiom (bgE / allE vs off) | 25 → 7 | | | | bgE removes the stray Other: rest / h60 {0,0,0,0}, ambient {0,−11,402,313}, banner {6,−360.3,390,1170}, banner without background {0,0,0,0}; identifiers unchanged (`any` 17→16, 19→18, 70→69); allE = bgE; walk elements 8→7 (rest), 10→9 (h60); HIT identical per scene in all 44 |
| 27.0 p / f XCUI, truly hidden header hid (x-27h, UI lock 08:43–08:46, 14 configs, gA-27 re-booted) | 28 → 12 | XCUI 41 lines; walk 4 el / 27 nodes (the header's elements gone) | XCUI +2 zero-size Other {0,116}×2; walk IDENTICAL (the chrome's hidden hides them from the walk, not from XCUI) | IDENTICAL, XCUI and walk, p and f | XCUI +1 {0,116}, walk +1 node / IDENTICAL; bgE removes the stray Other {0,0,0,0} (XCUI; the walk already hides it) |
| 18.6 smoke (iPhone 16 Pro; walks, then XCUI under the UI lock 08:07–08:12, 30 configs; try 1 died before its first launch on kAXError −25218 at load 12, so that harness error follows the walks' AX pref, not load) | walks 12–123, XCUI 12 → 7 | XCUI rest 20 lines, h60 22, bcoll 33, bh60 32; walk rest 8 el / 13 nodes, h60 10 / 15 | XCUI +2 zero-size Other: {0,62}×2; h60 {0,62}, {−50.2,62}; bcoll {0,100.3}×2; bh60 {0,100.3}, {−53.4,100.3}; walk +2 nodes (bcoll, a truly hidden header on 18.6: the walk drops the header's elements and des's probes with them, 4 el / 17 nodes; XCUI still lists both, §5 item 4) | IDENTICAL, XCUI and walk, every scene; h60 hops {2:119}, bh60 {2:118}, 0 misses, 0 refusals | XCUI +1 {0,62} / {0,100.3}; obsrepE IDENTICAL; bgE removes the stray Other (rest {0,0,0,0}, ambient {0,−11,402,313}, banner {6,−360.3,390,1170}), identifiers unchanged; HIT identical per scene (30 configs) |
| 26.5 smoke (iPhone 17 Pro; walks, then XCUI under the UI lock 08:27–08:33, 30 configs; try 1 again died before its first launch on kAXError −25218) | walks 91–514 (the rest-off walk right after boot got no dump; the XCUI run's in-process walk covers rest), XCUI 16 → 6 | XCUI rest 20 lines, h60 22, bcoll 35, bh60 37; walk rest 8 / 13, h60 10 / 15, bcoll 10 / 28, bh60 12 / 30 | XCUI +2 zero-size Other: {0,62}×2; h60 {0,62}, {−50.2,62}; bcoll {0,116}×2; bh60 {0,116}, {−53.4,116}; walk +2 nodes | IDENTICAL, XCUI and walk (standalone and under XCUI), every scene; h60 hops {2:115}, bh60 {2:115}, 0 misses, 0 refusals | XCUI +1 / IDENTICAL; bgE as on 18.6; HIT identical per scene except one switch tap that did not toggle in h60-bgE (a config without the engine: harness flake, §3.7) |

### 3.6 Recipes that fail (27.0 p walks unless stated; nodes at h60, off = 15 nodes / 10 elements)

First run, structure only: ax27a (00:08–00:10, load 49–524: off, des, ah, repE, repEH, repC, igh, swhid, op0, uihid,
hosthid, elems) and ax27d (00:28–00:31, load 80–198: vc, one, ign, wrapIgh, wrapRepE, wrapRepEH, noflags, hosthid,
uihid + hosthid, repE + noflags, vc + repE, one + repE, bgEmpty, bgEmpty + repE); 2 dumps each (4.5 s, 6.5 s).

| Recipe | Result |
|---|---|
| design flags only (des): `isAccessibilityElement = false`, `accessibilityElementsHidden = true` on the probe view | +2 containers; SwiftUI resets `accessibilityElementsHidden` to 0 once it lists the view |
| noflags (no UIKit flags) | +2 containers |
| `.accessibilityHidden(true)` (ah; r3 value 1) | +2 containers |
| r3 value 2 = the library's idiom `.accessibilityRepresentation { Color.clear.accessibilityHidden(true) }.accessibilityHidden(true)` (repC) | +2 nodes that are now ELEMENTS (12 elements) |
| repE + `.accessibilityHidden(true)` (repEH), wrapper + repE + hidden (wrapRepEH) | +2 elements (12) |
| `.accessibilityElement(children: .ignore)` (ign), + hidden (igh), wrapper + ignore + hidden (wrapIgh) | +2 elements (12) |
| `.opacity(0)` (op0) | +2 containers |
| `.hidden()` (swhid) | tree identical, but the probes never reach a window (win 0, 0 layouts, 0 lookups): the engine is dead |
| `isHidden = true` on the probe view (uihid), on its host (hosthid), both | +2 containers; SwiftUI does not reset `isHidden` (hid 1 / hostHid 1 at 4.5 s), layoutSubviews still runs (32–36 layouts), the superlayer walk still works (hops 2, 0 misses); and `isHidden` is not an allowed write (§5.2 / §5.3) |
| `accessibilityElements = []` on the probe view (elems) | +2 containers (now listed with 0 children) |
| r3 value 3 = flags on the hosting superview | +2 (r3, 17.5) |
| a `UIViewControllerRepresentable` (vc) | +2 containers; vc + repE IDENTICAL |
| one probe (no boundary probe) | +1 container; one + repE IDENTICAL |
| wrapper `ZStack` + repE (wrapRepE) | IDENTICAL (equivalent to repE) |

Not tried, moot: `accessibilityContainerType` on the host or the view (the walk lists the platform view itself, and
every UIKit-side property tried leaves it listed); a probe that exists only while magnified (repE is identical while
pulled too).

### 3.7 Hit-test outliers, classified

Switch taps across every XCUI run (p27b, f27, p175b, 27x, 186, 265, 27r, 27h): 84 at holds, 2 not toggled; 90 at rest,
19 not toggled, all in hidden headers where hit testing is off by design (18.6 bcoll × 5, 27.0 hid × 14, off included). The 2 at holds are single samples in different configs: f27x-bh60-des (engine without the recipe) and
p265-h60-bgE (no engine at all). Re-run alone on 27.0 forced, banner hold (x-27r, load 72–115, off / des / repE × 3
interleaved): 9 of 9 toggled, trees des +2 and repE IDENTICAL × 3. Harness flakes, not the probes. The 19 at rest are
the hidden headers (§5 item 4). The kAXError −25218 failures (27.0 x-27x, 18.6, 26.5
try 1, at loads 12–193) all hit an XCUI run started right after the in-process walks, before its first launch; each
re-run passed: a harness interaction with the walks' `ApplicationAccessibilityEnabled` write, not load.

## 4. The other two probes

### 4.1 D77′'s neutral group probe (minimal equivalent)

`spike.diff` (base 09226f4) and `spike-routeP.diff` do not apply beside r3 (conflicts in `SeamLabScreen.swift`,
`ContentTransform.swift`, `HeaderFrameModifier.swift`), so a minimal equivalent was built (`GapAProbe.swift`):
`GapAGroupProbe`, a zero-size `UIViewRepresentable` (`isUserInteractionEnabled = false`) whose view clears
`allowsGroupOpacity` on the first group layer above its host (public property, no class test), installed as
`.background(probe).compositingGroup()` on the 15–16 content group (`ContentTransform.swift:268`) and on the header
group (`HeaderLayerGroup`'s 15–16 branch); forced lane only (`-ZTronForceAllFallbacks`), the shape route P had.
G's `ViewportLayerGroup` placement was not built (residual for M8b-s9's real `Render/NeutralGroupProbe.swift`).

| Check | 27.0 f | 17.5 f |
|---|---|---|
| XCUI grp vs off | +2 zero-size Other: {201,182} (header) and {201,739} rest / {201,799} h60 (content); at rest the header container's frame changes {0,62,402,778} → {0,62,402,240} | +2: {196.7,179} and {196.7,725} / {196.7,785}; container {0,59,393,759} → 240 |
| XCUI grprepE vs off | IDENTICAL (rest, h60) | IDENTICAL (rest, h60) |
| Walk | grp +2 nodes; grprepE IDENTICAL | same |
| The probe still acts with the recipe | `cleared d2` content and header | `cleared d2` content and header (`axh=1` kept) |
| PNG grp / grprepE vs off | 0 px rest and h60 | 0 px |

### 4.2 The shipped D31 anchor (`UIKitTouchObserverAnchor`), observer forced on vs off

| Check | 27.0 p | 27.0 f | 17.5 p / f |
|---|---|---|---|
| XCUI obs vs off | +1 zero-size Other {0,62,0,0} at rest and h60 | same | +1 {0,59,0,0} |
| XCUI obsrepE vs off | IDENTICAL | IDENTICAL | IDENTICAL |
| Walk | +1 node (`UIKitTouchAnchorView`, a container in the hosting view's list), also bcoll / bh60; obsrepE IDENTICAL | same | same |
| Observer still works with the recipe | `UIKitObserverUITests` (shipped suite, UI lock, load 29–123): shipped anchor 8 tests 0 failures (cancel probe skipped, R6); anchor + recipe 8 / 0 (cancel probe passed); + `-ZTronForceAllFallbacks` 8 / 0 (skipped, R6) | (the forced run) | anchor log: `didMoveToWindow win=1 … recognizerOnWindow=1` with the recipe |
| PNG obs / obsrepE vs off | 0 px | 0 px | 0 px |

On iOS 15–16 the observer is the default path, so today every `ZTronScrollView` there carries this extra element:
pre-existing (§5 item 1), fixed by the same modifier on the anchor at `PanGestureAdapter.swift` (`UIKitObserverAttach`,
SwiftUI code outside `Gesture/UIKit/`).

## 5. Pre-existing (present with the engine absent)

1. **D31 anchor: +1 element** on every lane where the observer runs (17.5 / 27.0 forced on; the default on 15–16),
   numbers in §4.2. Fix: `.accessibilityRepresentation { EmptyView() }` on `UIKitTouchObserverAnchor(…)` (before the
   `.frame(width: 0, height: 0)` or after it; nothing hidden after it). Measured identical; suite green.
2. **The header background's accessibility idiom leaves one unlabelled ELEMENT per header.** `HeaderBackgroundView`
   ends with `.accessibilityRepresentation { Color.clear.accessibilityHidden(true) }.accessibilityHidden(true)`
   (`HeaderFrameModifier.swift:557-562`, installed by `HeaderHost.swift:37`). Walk: `el=1`, no label, frame
   {inf,inf,0,0} with no background (XCUI Other {0,0,0,0}, first child of the header container), {0,−9.3,393,308.3} with
   the seam lab's ambient background, {6,−349.7,381,1143} on the banner screen (17.5 XCUI p175-amb / ban / bann; on
   27.0 p / f, 18.6 and 26.5 {0,−11,402,313} and {6,−360.3,390,1170}; walk elements 8 → 7 at rest, 10 → 9 at h60
   with the fix). `-ZTronGapABgRep empty` (`.accessibilityRepresentation { EmptyView() }`
   instead) removes it at rest and at h60 and keeps the ambient copy hidden (`header.button` 1, `header.box` 1,
   `spike.button` 1 in the XCUI identifier counts; `any` 70 → 69 and 17 → 16). allE (probes + background) = bgE.
   VoiceOver would stop on an unlabelled 393 × 308 / 381 × 1143 element under an ambient header: queue as a fix.
3. **The header container's frame at rest spans the viewport** (HeaderHost's `.accessibilityElement(children:
   .contain)`): {0,62,402,778} on 27.0, 18.6 and 26.5, {0,59,393,759} on 17.5, while the header is 240 pt; at holds it is the drawn
   header ({−49.1,59,491.2,300} at h60 on 17.5). Same with the engine absent and with every recipe (repE / bgE / allE
   identical); D77′'s unmodified probe made it 240 (a platform child). VoiceOver impact (touch exploration below the
   header) not measured: queue a triage.
4. **A hidden header's controls stay in the XCUI tree.** With the header hidden (visible height 0: the chrome's
   `.allowsHitTesting(false).accessibilityHidden(true)`), the app-side walk drops its elements (27.0 hid: 4 elements /
   27 nodes; 18.6 bcoll: 4 / 17), but XCUI still lists them with `isHittable` true at their unclipped frames (27.0 hid:
   text {110.5,101.7} under the bar, switch {113.3,124,61,28}, button, field; 18.6 bcoll: switch {119.3,108.3,49,31})
   and taps on them do nothing (switch 1→1, button `Tap 0`→`Tap 0`) — in all configs, off included, p and f. VoiceOver
   reads the app-side tree, so it is probably unaffected, but UI tests see hittable controls that do not act. Triage:
   which path XCUI's snapshot takes through SwiftUI's hidden subtree, and check VoiceOver on a device (§7 item 3).

## 6. What the design must change (for the final verify agent; d76-magnified.md is not edited here)

- **§4.1** `HeaderRasterAttachment.swift` row: the two probe attachments also apply `.accessibilityRepresentation {
  EmptyView() }` to the probe (still SwiftUI-typed; no UIKit type outside the directory).
- **§4.2** In the diagram, inside `.headerRasterContent(engine)` and `.headerRasterBoundary(engine)`: the zero-size
  probe gets `.accessibilityRepresentation { EmptyView() }` and nothing else accessibility-related. Replace "Both probes
  are `UIViewRepresentable`s of zero size, `isUserInteractionEnabled = false`, accessibility-hidden" with: "Both probes
  are zero-size `UIViewRepresentable`s with `isUserInteractionEnabled = false`; each attachment gives the representable
  `.accessibilityRepresentation { EmptyView() }` (iOS 15.0) so SwiftUI lists no node and no platform view for it; never
  `.accessibilityHidden(_:)` on the probe or on a wrapper of it, `.accessibilityElement(children: .ignore)` or `.hidden()`
  (gap-A §3.6: the first two bring the nodes back as elements or containers, `.hidden()` keeps the probe out of the
  window). The UIKit flags `isAccessibilityElement = false` / `accessibilityElementsHidden = true` are inert (SwiftUI
  rewrites the second) and are dropped." The chrome's `.accessibilityHidden(!visible)` stays (truly hidden header: repE
  identical, 27.0 p / f and 18.6).
- **§4.8 / §5.3 allow-lists** need no change (allowing two flags the code no longer writes is harmless); tightening
  them is optional and would be a text change.
- **§5** No rule text change: the recipe is a SwiftUI modifier, writes no UIKit property, and makes §5.2's existing
  words "add nothing to the accessibility tree" true. Update the orchestrator note's third bullet ("Untried leads:
  `isHidden` on the probe's host view, and SwiftUI's `.hidden()`") to: resolved by gap-A (`.accessibilityRepresentation
  { EmptyView() }`); `isHidden` leaves both nodes (and is not an allowed write), `.hidden()` kills the engine. The D77′
  amendment written by M8b-s9 carries the same modifier and the same requirement.
- **§7 A6** "accessibility tree identical" becomes: XCUI `debugDescription` (addresses masked) engine on vs
  `-ZTronForceRasterDensityOff 1` identical, 0 lines, at rest, at holds 60 / 120, with the header truly hidden
  (a banner scrolled past its height) and at a banner hold, on every acceptance lane; the DEBUG in-process walk identical; with the D31 observer
  forced on and on the forced lane (D77′) too. Pass also needs the probes alive: hops 2, 0 misses / refusals and 0
  frames off in the same runs.
- **§8** UI: a `testProbesAddNoAccessibility` (engine on / off × rest, h60, h120, banner hidden / held; diff of the
  masked trees, element identifier counts, hit tests), run preferred, `-ZTronForceAllFallbacks` and
  `-ZTronForceUIKitObserver`. The in-process walk needs `ApplicationAccessibilityEnabled` (an XCUI run turns it on and
  resets it), so it stays a DEBUG tool, not a hosted unit test.
- **§9** add R10 (§8 of this note, first risk).
- **§10** add the items of §7 of this note.
- **Follow-ups outside D76** (pre-existing, §5): the D31 anchor's element (same modifier), the background idiom's
  element (`EmptyView` representation), the header container's resting frame (triage), a hidden header's controls
  left in the XCUI tree (triage).

## 7. What the real iOS 15.0 / 16.0 lane and a VoiceOver device check must confirm

1. 15.0 and 16.x simulators (M1 lane): XCUI masked-tree diff engine on vs `-ZTronForceRasterDensityOff 1` with the
   recipe, at rest / h60 / h120 / hidden banner (scrolled past its height) / banner hold: identical. The D31 observer is the default there (no
   observer-off build), so the pass for the anchor is absolute: no zero-size Other in the XCUI tree and no
   `UIKitTouchAnchorView`, `HeaderRaster*View` or group-probe view in the in-process walk, preferred and forced.
2. The probes stay alive with `.accessibilityRepresentation` on 15.0, the API's first release: `win=1`, layouts > 0,
   hops 2, 0 misses / refusals, 0 frames off at holds and pulls; the D31 recognizer installs (`recognizerOnWindow=1`)
   and `UIKitObserverUITests` passes; D77′'s probe still clears its group (`cleared`).
3. VoiceOver on a device (15.x and 16.x if available, plus one 17+): swipe order through the header and the content
   identical engine on vs off (same items, same labels, no silent stops, no "empty" items); touch exploration on the
   header's controls and on the content below the header while resting, pulled and held by a refresh; the probes and
   the anchor are never focused; focus does not jump when the engine raises / restores; rotor (Headings, Form
   Controls) unchanged. Note there the pre-existing items 2 (ambient header: a silent 393 × 308 element), 3 (does
   touch exploration below the resting header land in the header container?) and 4 (with the header hidden,
   VoiceOver must not reach its controls).
4. VoiceOver running while pulled: the engine still raises (VoiceOver builds the tree eagerly; measure hops, misses,
   frames off) and PNGs at rest stay 0 px vs off.

## 8. Risks

- **R10 SwiftUI's handling of `.accessibilityRepresentation` on a representable is behaviour, not contract.** A future
  OS could list the platform view again or stop creating it. Mitigation: A6's XCUI diff on every lane and new OS; a
  dead probe shows as 0 layouts / lookups and fails A1 / A8.
- iOS 15.0 / 16.x not measured here (no runtime on macOS 27); 15.0 is the API's first release.
- No VoiceOver run: the XCUI tree and the UIKit walk are proxies (simulators don't run VoiceOver).
- Structure sensitivity: hidden on the probe or on a probe-only wrapper brings nodes back (repEH, wrapRepEH), while the
  chrome's hidden on the whole header does not (hid on 27.0 p / f, bcoll on 18.6). App-applied accessibility modifiers around a whole
  `ZTronScrollView` (`.accessibilityElement(children: .combine / .ignore)`) were not measured.
- The D77′ result is from a minimal equivalent, not the spike's or M8b-s9's file, and without G's viewport placement.

## 9. Files (beside this note)

- `gap-A.patch` (applies to 72ca7fc: r3 + gap-A), `gap-A-delta.patch` (gap-A on top of r3).
- `gap-A-tools.tgz`: lane scripts, config lists, report tools.
- `gap-A-tables/`: XCUI diff reports, walk reports, frame / counter reports, PNG reports per lane, loads.

# Item 137 · UIKit's chrome does not follow a `ZTronScrollView`: large-title collapse and re-expansion, the status-bar tap to top (design, ITEM134-s0, 2026-12-21)

Status: design, not built; nothing was run for it. The gaps were measured by M8-s7 (Opus 5.5, 2026-11-09, `claude/m8-2-7-chrome-763730`,
`docs/progress/M8-s7.md` Decisions 2–4) and left to the user as Open 1: "(a) Widen D98's scope: the mirror follows the top overscroll,
mirrors our tracking, and forwards `scrollsToTop` through a delegate. 26+ only, still no UIKit below 26. (b) A scoped UIKit bridge below
26 too. (c) Leave them as matrix gaps. Not started." Nothing has moved since (`docs/progress/MACHINE-MOVE-2026-12-07.md` §3.3: "Open,
waiting for the user"). This design turns the options into one proposal, D126, with the rows that decide it. Oracle: SwiftUI's
`ScrollView` in the same `NavigationStack` / `TabView`. Next free decision number at the time of writing: D126 (D122–D125 proposed).

## 1. The gap (M8-s7's numbers, `ChromeUITests.probe`: the navigation bar's height)

| Row | Native | Ours (with D98's mirror on 26+) |
|---|---|---|
| 27.0, a 60 pt drag + release | the bar collapses 168 → 116 pt (snaps) | stays at 168 |
| 27.0, 360 pt | 116 | collapses once our offset passes ~52 pt |
| 27.0, back to the top | the title re-expands | never: the mirror never goes past the top and has no tracking state for the snap |
| 17.5, 360 pt | 149 → 97 | nothing collapses: no `UIScrollView` below 26 |
| status-bar tap, 27.0 and 17.5 | returns to the top and re-expands the title | does not move: the mirror has `scrollsToTop = false`, nothing below 26 |
| `tabBarMinimizeBehavior(.onScrollDown)`, 27.0 | nothing minimized in the demo's `TabView` | equal; re-measured in §3 M5 |

An unmeasured sibling with the same cause: the bar's scroll-edge appearance below 26 (the background that appears once content scrolls
under the bar; UIKit switches `scrollEdgeAppearance` → `standardAppearance` from the content scroll view's offset). With no scroll view
ours should keep the edge look at every offset; §3 M6 measures it.

Why hard: UIKit's navigation controller, the 26 tab-bar and toolbar minimization and the status-bar tap all observe a `UIScrollView`, the
view controller's content scroll view, found by UIKit in the view hierarchy or named with `UIViewController.setContentScrollView(_:for:)`
(iOS 15). They read its `contentOffset`, insets and tracking state. Pure SwiftUI has no handle on any of it: no API collapses a large
title, switches a bar's appearance or receives the status-bar tap. M8-chrome §7 recorded them as gaps ("cannot be driven from pure
SwiftUI"); `Chrome/SystemHooks.swift` gives apps `onZTronScrollChromeChange` to drive their own chrome instead. Parity needs a
`UIScrollView` that UIKit observes, kept at our geometry: option (b). D97's note already points there: "Side effect: UIKit bars see a
scroll view under them (nav-bar pocket measured equal; large-title / tab-bar minimization: M8-7 measures)".

## 2. What exists

- **D98's pocket mirror (26+, the chrome branch)**: `Chrome/UIKit/EdgePocketMirror.swift` (153 lines). `EdgePocketScrollView: UIScrollView`
  (l.15, no behaviour); `EdgePocketMirrorView` (l.20) writes our insets as its `contentInset` (l.49–56: its own UIKit safe area is 0 in the
  overlay, so its adjusted inset equals a native `ScrollView`'s), `contentSize` and `contentOffset` (l.84–85) from `EdgeDistances`, each
  distance clamped to `[0, reach]` with reach = inset + 40 pt (`EdgeEffects.swift:151-165`) and capped at (inset − window safe area) + 2,
  so it writes only near an edge (4 % of steps, +3.5–5 µs per step on 26.5, D97); `makeScrollView` (l.88–99): `isScrollEnabled = false`,
  `isUserInteractionEnabled = false`, no indicators, `scrollsToTop = false`, hidden from accessibility; hosted by `EdgePocketMirror:
  UIViewRepresentable` (l.136) in the viewport overlay (`EdgeEffects.swift:232-256`, `NativeEdgePocketMirror`), fed by an `ObserverHub` box
  with no SwiftUI update; size-only re-layout, `safeAreaInsetsDidChange` re-applies. SPEC S2 exception D98 (user "Approva (c) UIKit",
  2026-11-09): UIKit only on 26+, only that file, public properties only, no walks / reflection / private API, 100 % line coverage and
  the scope gate `check-uikit-scope.sh`; the SPEC S2 text is a draft in the side-session notes, applied after the user approves. On 27.0
  UIKit's bar already follows it (M8-s7 Decision 2): the proof that a disabled scroll view inside SwiftUI's hierarchy drives the large
  title without `setContentScrollView`.
- **`Chrome/SystemHooks.swift` (the branch)**: `ZTronScrollChromeHooks` (`isAtTop` with 1 pt hysteresis, direction on flips, `topOvershoot`),
  `ChromeHookTracker` (pure), `onZTronScrollChromeChange` (twin of `onZTronScrollGeometryChange`, reads native on 18+).
- **`main`**: `ZTronScrollState.scrollToTop(animated:)` (`State/ZTronScrollState.swift:1157`): asks `notifyShouldScrollToTop` (the delegate
  and every `onZTronScrollShouldScrollToTop` predicate), moves to `-adjustedContentInset.top`, reports `notifyDidScrollToTop` after the
  end-of-motion callbacks (parity rows 58 / 59). `ZTronScrollState.scrollsToTop`: planned by M8-chrome §7 as "accepted (no effect)", built
  nowhere (grep on `main` and the branch). Release targets: `ReleasePipeline.endDrag` (l.80), `targetBehavior ?? pagingKnob` (l.151),
  `ZTronScrollTargetBehavior` properties and context (l.164–207). The header's snap: `ZTronHeaderSnapTarget`
  (`ScalingHeader/HeaderTypes.swift:114`), `fittingScroll: .collapse(rest:)`, and D113 on `claude/d100-cost107-kit` (`.expanded` implies
  the two-end snap over long content; item 94 compared it with UIKit's large title). Our offset convention is UIKit's: rest at the top is
  `-adjustedContentInset.top`, so an inset change alone moves the rest, not the content.
- **D87's proxy** (`claude/clever-gates-ecddbc`, 18+ with the mark, sheets): a second `UIScrollView` per view, in UIKit's hit chain. §4.5.
- **Demo (the branch)**: `ChromeScreen` (`-ZTronChromeMode native|ours`: a `TabView` with `tabBarMinimizeBehavior(.onScrollDown)` on 26+,
  a `NavigationStack` with a large title over 40 rows, `chrome.info` = `atTop` / `dir` / `over`, the `chrome.top` button calls
  `scrollToTop`); `ChromeUITests.probe` (`bars()` = the navigation bar's height and the tab bar's frame; rows rest / scrolled60 /
  scrolled360 / back80 / statusTap (a tap at normalized y 0.01) / top; drags from the screen's middle because our rows' accessibility
  frames do not follow the render-time offset, M8-s7 Open 2).
- **Item 94 / D113** is the library's own large-title-like header (the scaling header), not the navigation bar. This item is the bar.

## 3. Measure first (S1): native's mechanics, then what a stand-in needs

Native `ScrollView` twin in `ChromeScreen`, 18.2 and 26.4.1 (17.5 when a lane exists), 3 repeats, `bars()` plus a demo-only UIKit sampler
that logs the hosting view's top safe-area inset and our drawn offset once per display frame (`state.probe`).

- **M1 native's mechanics (the oracle).** The band (expanded − collapsed bar height: 52 pt on both measured OSes; is it a constant);
  the snap at release (drags of 10 / 20 / 26 / 30 / 40 / 60 pt then a lift: which end, is the threshold half the band, does the lift's
  velocity matter, and what the content does: UIKit animates the scroll view's offset to the band's end); re-expansion from collapsed (at
  which offset the title grows back, and whether it tracks the finger through the band); the inset handoff (the hosting view's top safe
  area 168 → 116 as the bar collapses: the content stays put on screen, inset and offset moving together); the status-bar tap (animated
  to the top, `scrollViewShouldScrollToTop` consulted, the title re-expands; with the keyboard up; with two scroll views on screen, where
  UIKit's rule is to do nothing); a flick from inside the band (native decays past it, no snap).
- **M2 what UIKit needs from a stand-in.** (i) D98's mirror as is (26+: follows once past ~52, no re-expansion: the clamp). (ii) The
  mirror following our full top distance including the overscroll (negative offsets): collapse at native's distances, re-expansion.
  (iii) Below 26: the same disabled scroll view in the overlay, without the edge effects: does UIKit's bar observe it on 18.2 (M8-s7
  proved 27.0; 17.5 had no object to test)? (iv) If (iii) is not observed, or UIKit picks a nested native `ScrollView` / `List` inside our
  content first: `setContentScrollView(_:for: .top)` on the nearest controller, reached from the stand-in's `didMoveToWindow` by the
  `UIResponder.next` chain (public; works in app extensions). (v) The status-bar tap: with `scrollsToTop = true`, does UIKit deliver it
  to a scroll view with `isUserInteractionEnabled = false`, or with `isScrollEnabled = false` (fallback: enabled, with `point(inside:)`
  false so it never takes a touch); does a hidden sibling tab's stand-in count as a second candidate (off-window views should not)?
  (vi) UIKit's own snap fires only when its tracking ends; a stand-in is never tracked, so the snap is ours (M3).
- **M3 the snap, ours.** At a release inside the band the release targets the nearer end by M1's rule, through a release target (pure):
  landing offsets and settle time against native (item 93's class: 0.08–0.35 s); the flick row decays past the band as native.
- **M4 the inset handoff on our side.** When UIKit collapses the bar from the stand-in, SwiftUI shrinks our top safe area by the band
  during the drag, so `metrics.adjustedContentInset.top` changes mid-gesture. Rows: a slow drag through the band with the per-frame log
  (the drawn offset must not jump: memory, an inset-only change under `withAnimation` jumps the presentation), a release inside the band,
  the reverse (re-expansion grows the inset), rotation at collapsed (S7). Native keeps the content still on screen; in our convention that
  is "the offset stays, the rest moves", so the row tells whether anything of ours (S7's centre rule, a clamp to the new rest, the header
  host's `containerHeight`) reacts to the inset change.
- **M5 26 tab-bar / toolbar minimization.** Re-measure natively on 26.4.1 (M8-s7 saw none even natively on 27.0: the modifier needs a
  scroll view in the selected tab's controller; check the demo's shape), then with the stand-in, and with `setContentScrollView(_:for:
  .bottom)` for the toolbar.
- **M6 the scroll-edge appearance below 26.** The demo gives the bar distinct `scrollEdgeAppearance` and `standardAppearance` colours;
  a pixel sample of the bar region (demo sampler, not XCUI) at 0 / 10 / 60 pt, native against ours with the stand-in.
- **M7 cost.** The stand-in's writes stay within the pocket's clamp (reach = inset + 40 pt), which already covers the band and the
  overscroll; the status-bar tap costs nothing per frame; only M5 would need direction anywhere (26 only). `scripts/cost` rows on
  18.2 / 26.4.1: per-step cost with and without the stand-in, against native (the total per-frame cost must be ≤ native).

## 4. The rule (proposed D126)

### 4.1 One system scroll view per view, every OS
`EdgePocketScrollView` generalized to iOS 15+: the same disabled, clear, indicator-less, accessibility-hidden `UIScrollView` in the
viewport overlay, `contentInset` = our adjusted inset (as the mirror writes it), `contentSize` = our scroll extent, `contentOffset` = our
offset while the content is within reach of an edge (the existing clamp, which covers the large-title band and the top overscroll; below
the top edge's reach the top distance is held at reach, as today). One object draws the 26 pocket, drives the bar and receives the tap.
`scrollsToTop` = a new `ZTronScrollState.scrollsToTop` member (default true, as `UIScrollView` and SwiftUI's `ScrollView`; the sheet proxy
keeps false). Hosting stays the mirror's (`NativeEdgePocketMirror` in the overlay, created on every OS); if M2 (iii) shows UIKit does not
observe it below 26, (iv) registers it from `didMoveToWindow`.

### 4.2 The status-bar tap
`scrollViewShouldScrollToTop` on the stand-in's delegate → `state.scrollToTop(animated: true)` (which asks `notifyShouldScrollToTop`,
moves with our animation, the refresher's and header's rules included, and reports `notifyDidScrollToTop`), and returns false, so UIKit
never moves the stand-in. The same object in sheets and below 26.

### 4.3 The large title
UIKit collapses and re-expands the bar from the stand-in's offset, with no code of ours. The snap at release is ours: a built-in release
target for the chrome band `[0, band]` by M1's rule, resolved in `ReleasePipeline.endDrag` beside the paging knob (l.151), pure. The band is
read from the hosting view's safe-area delta the first time the bar collapses, and before that from M1's constant (an open row if the
OSes differ). With `fittingScroll: .collapse(rest:)` (a scaling header under a large title) the header's snap wins: one snap per view.

### 4.4 The inset handoff
An inset change the bar causes keeps the content's screen position: in our convention the offset stays and the rest moves, so the rule is
that nothing of ours re-anchors on it (no S7 re-centre, no clamp to the new rest, no animation), as M4 verifies; a flag beside D115's
`sheetKeepsOffset` where something does. Item 136's keyboard-caused resize is the sibling.

### 4.5 With D87's proxy
In a sheet with the proxy live two `UIScrollView`s sit in one view: the sheet tracks the proxy (UIKit's hit chain), the bar may observe
either. M2 gets a sheet row with a large title. The long-term shape, an open row for D87's S3: the proxy adopts the stand-in's role when it
exists, one UIKit scroll view per view.

### 4.6 SPEC and docs
S2: D98's exception extends from "26+" to every OS with the same rules (one file in `Chrome/UIKit/`, public API only, 100 % coverage,
the scope gate; plus `UIResponder.next` and `setContentScrollView(_:for:)` when M2 (iv) is needed, named in the exception). S8 l.479–481
"System integrations": the stand-in replaces "document the rest, and expose hooks" (the hooks stay). S11: `scrollsToTop`. Parity rows 87–89
(the branch) → equal, with M6's row added. M8-s7 Open 1: closed by D126. Orchestration item 137, D126.

## 5. Tests (build)

- Unit: `ChromeBandTests` over `OSPath.allCases` (the snap rule, the band from a safe-area delta, the inset handoff's arithmetic),
  `SystemChromeSyncTests` (the write policy: within reach only, the size-only re-layout), the `shouldScrollToTop` routing (pure decision),
  `EdgeEffectTests` unchanged (the mirror is the stand-in), the UIKit file at 100 % in `coverage-uikit.sh`, the scope gate.
- UI (`ChromeUITests.probe`, native twin, 18.2 / 26.4.1): rest / scrolled60 (collapsed, native's heights) / scrolled360 / back80 / statusTap
  (the bar back to its rest height, `atTop=true`) / top equal native; new rows: re-expansion from collapsed, releases at 20 pt and 40 pt
  (the snap's two ends by M1), a flick through the band, M6's appearance row, a keyboard-up row, a sheet row (§4.5), `content.body = 0` in
  every row; the whole demo UI suite on both OSes.

## 6. Cost, risk, scope

- Cost: one UIKit offset write per frame within reach of the top (the mirror's budget on 26+ today, new on 15–25; a native scroll view
  does at least this), nothing elsewhere; M7 holds it to ≤ native.
- Risk: UIKit may not observe a disabled scroll view below 26 (→ `setContentScrollView`), or observe a nested native scroll view first
  (→ the explicit registration); the status-bar tap may skip disabled scroll views (→ enabled with `point(inside:)` false); the band may
  differ per OS or device class (→ the safe-area delta); the inset handoff must never jump (M4's per-frame log); the chrome branch is
  unmerged and six weeks behind `main` (step 0 is its own fix round); the SPEC S2 text for D98 is still a draft.
- Scope: 15–16 unverified (M1 lane); app extensions have no status bar (the bar still works); `toolbarMinimizationBehavior` and the tab
  bar follow M5's native result.

## 7. Decisions for the user

1. D126 = M8-s7's option (b), generalized: one UIKit scroll view per view on every OS, D98's mirror absorbed; against (a) 26+ only and
   (c) gaps.
2. `scrollsToTop` default true (UIKit's and SwiftUI's default), with the member to turn it off.
3. The snap follows native's measured rule, no option; an option only if M1 finds OS differences (contested behaviour → API option).
4. The stand-in exists for every view (the tap works anywhere; zero cost while idle), not only under a bar.

## 8. Order

0. `claude/m8-2-7-chrome-763730` reaches `main` (M8-s2…s7, waiting for the user since 2026-11-09; shared with item 136).
1. §3 M1, M2, M4, M6 (one UI lane, 18.2 / 26.4.1; native rows first). 2. The user's answers (§7). 3. §4.1 + §4.2 (the stand-in on every
OS, the tap): statusTap = native. 4. §4.3 + §4.4 (the snap, the inset handoff): the large-title rows = native. 5. M5 and the sheet row.
6. Docs (SPEC S2 / S8 / S11, the rows, D126). Independent of items 11 and 135; step 0 shared with item 136.

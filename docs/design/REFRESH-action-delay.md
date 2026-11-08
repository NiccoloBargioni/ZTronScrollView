# Refresh action delay, refresher feedback hooks (D92, D93 proposed)

Status: **design, waiting for the user's acceptance** (SPEC S9 amendment + one S2 rule exception). Nothing is built yet.
Session: REFDELAY-s1, branch `claude/distracted-hofstadter-30bf67`.

**Base.** This branch starts at `claude/cool-stonebraker-0015c9` @ ce73fa1 (M8b-s8 s9). That branch holds the refresher
with items 31–39, D79 and D80. Its `RefreshIndicators.swift` is about 1000 lines ahead of main. `RefreshTypes`, `RefreshAPI`,
`RefreshResolver`, `RefreshAccessibility` and `RefreshTwins` are the same on both; `RefreshEngine` (+33) and
`RefreshCoordinator` (+9) differ a little. Main is not merged in and the cool-stonebraker worktree is never edited. When
M8b-s8 commits more, this branch merges `claude/cool-stonebraker-0015c9`, never main.

**Numbers.** D88–D91 are taken (main + `git log --all`, 2026-11-08). This design proposes **D92** (the API, S9) and **D93**
(the 15–16 feedback exception, S2). Re-check both numbers before committing the acceptance.

## 1. What the user asked for

- `refreshActionDelay:` on the refresher API. The default `.immediate` keeps today's behaviour: the action runs as the pull
  crosses the trigger.
- `.delayed(.milliseconds(…) | .seconds(…), onRefreshCancelled:)`. Crossing the trigger starts a timer:
  - the pull drops back below the trigger before the timer ends → the refresh is cancelled;
  - the timer ends after the finger has lifted → the action runs then;
  - the timer ends while the finger is still down → the action runs at the lift, unless the pull first drops back below
    the trigger, which cancels it.
- Haptic and accessibility hooks.
- The indicator responds to pull progress, timer progress and the moment the action triggers, without needless re-renders.

## 2. API (SPEC S9 amendment, D92)

### 2.1 The delay

```swift
/// When the action of a pull runs (SPEC S9, D92).
public struct ZTronRefreshActionDelay {
    /// The action runs as the pull crosses the trigger (or at the lift, with `triggerMode: .onRelease`). Today's behaviour.
    public static var immediate: ZTronRefreshActionDelay { get }
    /// Crossing the trigger starts a timer of `duration`; see S9 "Delayed action". `onRefreshCancelled` runs on the main
    /// actor each time a started timer is dropped without its action.
    public static func delayed(_ duration: Duration,
                               onRefreshCancelled: @escaping @MainActor () -> Void = {}) -> ZTronRefreshActionDelay
    /// `nil` = `.immediate`.
    public var duration: Duration? { get }

    /// A delay length. Swift's `Duration` needs iOS 16, so the library has its own (same spellings, iOS 15).
    public struct Duration: Hashable, Comparable, Sendable {
        public static func seconds(_ s: Double) -> Duration
        public static func milliseconds(_ ms: Double) -> Duration
        public static var zero: Duration { get }
        public var timeInterval: TimeInterval { get }     // clamped ≥ 0
        @available(iOS 16, *) public init(_ duration: Swift.Duration)
    }
}
```

It is a struct with static members, not an enum, for two reasons. It stays `Equatable`: `==` compares the durations only,
and the closure is read at fire time, the way actions are (`RefreshHolder.latest`). And it can grow later. `.immediate` and
`.delayed(.milliseconds(800))` read exactly as asked. Integer literals type-check as `Double` (`.seconds(2)`).

`.delayed(.milliseconds(800))` and `.seconds(2)` resolve to the nested `Duration`. They never resolve to `Swift.Duration`,
so no ambiguity appears on 16+.

### 2.2 Where it goes

There is one new defaulted parameter, `refreshActionDelay: ZTronRefreshActionDelay = .immediate`. It goes after
`configuration:` (and after `edges:`) on all five `refresher` members and all five `ztronRefresher` twins. Every existing
call compiles unchanged, and the overloads still resolve by closure arity.

```swift
ZTronScrollView { rows }
    .refresher(refreshActionDelay: .delayed(.milliseconds(800), onRefreshCancelled: { cancels += 1 })) {
        await model.reload()
    }
```

It is a parameter rather than a `ZTronRefreshConfiguration` field because the user named it a parameter, and because it
carries a closure: the configuration must stay `Equatable` (the engine rebuild signature). `RefresherSpec` gains
`delay: ZTronRefreshActionDelay`. `RefreshResolver.Signature` gains `delay: Duration?`, so a changed length rebuilds an
idle engine the way a changed configuration does today. SwiftUI's `.refreshable` maps to `.immediate`.

With `.delayed`, the delay rules (§3) decide when the action runs, and `configuration.triggerMode` has no effect
(documented). `.delayed(.zero)` behaves like `.onRelease`: the timer has always run out by the time the finger lifts.

### 2.3 What the indicator is told: `ZTronRefreshState`

```swift
public enum Mode { case notRefreshing, pulling, waiting, ready, refreshing }   // + waiting, ready
public var delayProgress: CGFloat        // NEW: target value, 0 or 1 (§4.2)
public var delayAnimation: Animation?    // NEW: the curve that reaches it (§4.2)
public var actionCount: Int              // NEW: +1 each time this edge's action starts (§4.3)
```

- `.waiting`: the pull crossed the trigger and the timer runs. This holds both under the finger and after a lift that
  committed the refresh.
- `.ready`: the timer ran out under the finger. Lifting now runs the action.
- With `.immediate` neither mode ever appears. Runtime behaviour is unchanged for existing indicators. An exhaustive
  `switch` over `Mode` in app code needs the two new cases (source break, pre-1.0, documented).
- `init` gains defaulted parameters: source compatible.

### 2.4 Feedback hooks (new modifiers, member + twin, S8 strategy 2b)

```swift
/// What happened to one edge's refresh. Every delay mode reports these; `.delayElapsed` and `.cancelled` only occur with `.delayed`.
public enum ZTronRefreshEvent: Equatable, Sendable {
    case thresholdCrossed   // the pull reached the trigger (with .delayed: the timer starts)
    case delayElapsed       // the timer ran out under the finger: lifting runs the action
    case actionTriggered    // the action starts (pull, delay expiry, accessibility action)
    case cancelled          // a started timer was dropped (same moments as onRefreshCancelled)
    case completed          // the refresh ended
}

extension ZTronScrollView {
    /// Haptics and VoiceOver text of this view's refreshers.
    public func refresherFeedback(haptics: ZTronRefreshHaptics = .automatic,
                                  accessibility: ZTronRefreshAccessibility = .automatic) -> Self
    /// Every refresh event, on the main actor, after the library's own feedback (analytics, sounds, the app's own haptics).
    public func onRefresherEvent(perform: @escaping @MainActor (ZTronRefreshEvent, Edge) -> Void) -> Self
}
// twins: View.ztronRefresherFeedback(haptics:accessibility:), View.onZTronRefresherEvent(perform:)

public struct ZTronRefreshHaptics {
    public static var automatic: Self       // the table in §5.1
    public static var disabled: Self
    public static func custom(_ haptic: @escaping (ZTronRefreshEvent, Edge) -> ZTronRefreshHaptic?) -> Self
}
/// Mirror of the `SensoryFeedback` cases a refresh needs (iOS 15 API; played by `.sensoryFeedback` on 17+, §5.1 below 17).
public enum ZTronRefreshHaptic: Equatable, Sendable {
    public enum Weight: Sendable { case light, medium, heavy }
    case impact(weight: Weight = .light, intensity: Double = 1)
    case selection, success, warning, error
}

public struct ZTronRefreshAccessibility {
    public static var automatic: Self       // today's English strings + the two new ones (§5.2)
    public var actionName: (Edge) -> String               // "Refresh" / "Load more"
    public var value: (ZTronRefreshState.Mode) -> String  // "Idle", "Pulling", "Waiting", "Release to refresh", "Refreshing"
    public var announcement: (ZTronRefreshEvent, Edge) -> String?   // nil = no announcement
    public init(actionName:value:announcement:)
}
```

These are modifiers rather than refresher parameters, so the ten overloads do not grow three more parameters each. They are
per scroll view, and the event carries the edge. They also give localisation a hook: today's strings are hard-coded English.

## 3. State machine (`RefreshEngine`, pure; `.delayed` only)

The engine gains `delay: TimeInterval?` (nil = `.immediate`, every existing path byte-identical) and three phases:

- `.waiting(until: T, held: true)`: the finger that crossed the trigger is down.
- `.waiting(until: T, held: false)`: committed. The finger lifted at or past the trigger, and the hold is open.
- `.ready`: the timer ran out under the finger.

"Below the trigger" means `progress(pull) < 1`, the value `dragPosition` shows, with no hysteresis. The ring and the
logic agree. The timer is a one-shot `schedule` wake at `until`, the same mechanism as `.finishing`: the frame clock is idle
while a finger holds still.

| From | Event / condition | To | Effects |
|---|---|---|---|
| idle / pulling / retracting | sample, tracking, p ≥ 1, not fired this pull | waiting(t+d, held) | mode .waiting · delayProgress 0→1 linear d · event thresholdCrossed |
| waiting(held) | sample, p < 1 (finger still down) | pulling | **cancel**: delayProgress →0 (easeOut 0.2) · mode .pulling · onRefreshCancelled · event cancelled |
| waiting(held) | sample, t ≥ until (timer wake), p ≥ 1 | ready | mode .ready · event delayElapsed |
| waiting(held) | lift, not cancelled, p ≥ 1 (the lift is a position too) | waiting(until, committed) | hold opens (release springs to it) · mode stays .waiting |
| waiting(held) / ready | lift with p < 1, or a cancelled lift, or sequenceEnd | retracting(.pull) / idle | **cancel** (as above) |
| waiting(held) / ready | sample, disabled (zoomed, scroll disabled) | idle / pulling | **cancel** |
| ready | sample, p < 1 | pulling | **cancel** |
| ready | lift, not cancelled, p ≥ 1 | refreshing | fire (action, actionCount+1, event actionTriggered) + hold, as `.onRelease` today |
| waiting(committed) | sample, t ≥ until | refreshing(since: t) | fire (hold already open; minimumVisibleTime counts from here) |
| waiting(committed) | `endRefreshing()` (done) | idle / retracting(.spinner) | **cancel** + hold clears (reset animation) |
| waiting(committed) | a new touch | unchanged | a committed refresh is not cancelled by a later pull |
| waiting / ready | `beginRefreshing()` / accessibility action | unchanged | no-op (deferred until the lift while tracking, as today) |
| any | `.cancel` (disappear, refresher removed) | idle | as today; **no** onRefreshCancelled (the view is going away, like Task cancellation) |

Rules worth stating in S9:

- A cancel does not count as the pull's one action. Crossing again in the same touch starts a fresh timer, and each cancel
  calls `onRefreshCancelled`. Still at most one action per pull.
- The accessibility action runs the action at once with no delay. The delay filters accidental pulls; a VoiceOver
  activation is deliberate.
- Placement. A held wait or `.ready` keeps the pull look and place. A committed wait takes the refreshing place (the hold),
  as `.refreshing` does: `holdsPlacement` becomes `.refreshing || (.waiting && holdApplied)`. The leaf learns
  `holdApplied` as a cold input from the host, and it changes once.

## 4. How the indicator reads the three values without re-running bodies

### 4.1 Pull progress: `dragPosition` (unchanged)

The existing per-frame leaf (`RefreshEdgeIndicator` on `ChromeLeaf` [.offset, .metrics]) is the only thing that runs per
frame, as S4 allows during a pull. One change: `BuiltRefreshIndicator` hands SwiftUI the same `AnyView` whenever the
`ZTronRefreshState` it was built with is unchanged. Today it only does so while the view is invisible. A retraction still
rebuilds every frame, as now. Past the trigger `dragPosition` is clamped at 1, so the custom view's body runs **0 times per
frame** during the whole timer, however the finger moves. Today it runs on every leaf frame.

### 4.2 Timer progress: `delayProgress` + `delayAnimation` (render-time interpolation)

The engine writes the target, not a per-frame fraction: 1 from the crossing until the refresh ends, 0 at a cancel or at
rest. Next to it goes the curve that reaches the target: `.linear(duration: d)` at the start, `.easeOut(duration: 0.2)` at
a cancel, and `nil` at the end of a refresh. A view draws it with SwiftUI's own interpolation, scoped to that one value:

```swift
Circle().trim(from: 0, to: state.delayProgress)
    .animation(state.delayAnimation, value: state.delayProgress)
```

The body runs at most three times per timer (start, cancel or end, plus the mode changes). Each frame only the shape's
`path(in:)` runs. This is transaction-free on purpose. A `withAnimation` around an `ObservableObject` write does not reach
the leaf reliably, because the coordinator's `objectWillChange` fires outside it and several writes merge in one update.
An enclosing `.animation(_:value: mode)` would override the curve, which is why the built-in glyph's 0.15 s cross-fade
gets scoped (§4.4). The leaves of both D80 slots live from the pull's start to the refresh's end, so the view keeps its
identity and an in-flight interpolation is never restarted. A UI test checks it: the demo's timer subview keeps a
`@State` serial from the crossing to the trigger.

### 4.3 The trigger moment: `actionCount`

`actionCount` goes up by 1 in the same update that sets `mode = .refreshing` for an action. It does not change on
`beginRefreshing()`, which runs no action. A view uses `.onChange(of: state.actionCount)` (iOS 14+) or
`.sensoryFeedback(…, trigger: state.actionCount)` (17+). One body run per trigger.

### 4.4 Split views stay quiet

SwiftUI skips a child whose stored inputs are unchanged. A custom indicator built from three children (pull part ←
`dragPosition`, timer part ← `delayProgress` + `delayAnimation`, trigger part ← `actionCount`) re-runs only the part whose
input changed. The demo (§6) shows exactly this, with a render counter per part. Expected counts, held pull past the
trigger, then a lift after the timer:

- pull part: one run per frame until the trigger, 0 after;
- timer part: ≤ 3;
- trigger part: 1;
- content: 0.

The built-in indicator does the same. Its pull glyph, a new timer arc (2 pt `accentColor` ring outside the glyph, both
styles) and the spinner are separate children. The `.animation(.easeOut(0.15), value: modeAnimated)` moves onto the glyph
cross-fade only, so it can no longer override the arc's linear curve. `.ready` shows the full arc. At the trigger the
existing cross-fade to the spinner runs. At a cancel the arc eases back in 0.2 s, never in one frame (the
no-animation-skips rule). With `.immediate` no arc is ever drawn, and the built-in look stays bit-identical (existing
`RefreshIndicator*Tests` re-run).

## 5. Haptics and accessibility per OS

### 5.1 Haptics

`.automatic` is the table below. With `.immediate`, the only haptic is today's.

| Event | `.immediate` | `.delayed` |
|---|---|---|
| thresholdCrossed | none (it coincides with actionTriggered) | `.selection` (the timer started) |
| delayElapsed | — | `.impact(weight: .medium)` (release now) |
| actionTriggered | `.impact(weight: .light)` (today) | `.impact(weight: .light)` |
| cancelled, completed | none | none |

How each OS plays it:

- **17+:** one `sensoryFeedback(trigger: hapticSerial) { _, _ in pending.sensory }` on the cold indicator host. This
  replaces today's `refreshHaptic(trigger:)`. `ZTronRefreshHaptic` maps 1:1 onto `SensoryFeedback`.
- **15–16 today:** no haptic. S9 documents it as a gap, because no pure-SwiftUI haptic exists below 17. The user counts a
  15–16 difference as a defect, so D93 below proposes the fix. **Without D93,** 15–16 keeps the gap, and apps get only
  `onRefresherEvent` to play their own `UIFeedbackGenerator`.

### 5.2 Accessibility

- **Actions (15+, unchanged):** the named "Refresh" / "Load more" element per edge. Its text now comes from
  `accessibility.actionName`. The action runs at once with no delay (§3).
- **Value (15+):** `accessibility.value(mode)`. New defaults: "Waiting" and "Release to refresh".
- **Announcements:**
  - today: "Refreshing" at `actionTriggered`, "Refresh complete" at `completed`;
  - new with `.delayed`: "Release to refresh" at `delayElapsed`, "Refresh cancelled" at `cancelled`;
  - `thresholdCrossed`: no announcement by default.
  - On **17+** they are posted with `AccessibilityNotification.Announcement`. On **15–16 today** nothing is announced: the
    element's value carries the state and is read on focus only (the documented S9 gap). **D93** closes it.
- `onRefresherEvent` fires on every OS, after the library's own feedback.

### 5.3 D93: the proposed rule exception (exact SPEC text, S2, after the D88 amendment)

> - **Amendment 2026-11-xx (user, D93) — refresh feedback on iOS 15–16.** One more UIKit use, **only on iOS 15.0–16.x**, and
>   only to give the refresher the feedback that iOS 17+ gives in SwiftUI (S9 "Haptics" and "Accessibility"). Rules:
>   - The code lives **only** in `Sources/ZTronScrollView/Refresh/UIKit/`, wrapped in `#if canImport(UIKit) && os(iOS)`. It runs only
>     under `if #unavailable(iOS 17)`, or under the DEBUG launch argument `-ZTronForceUIKitFeedback`, so the 17.5 / 27.0 simulators
>     can run it.
>   - Allowed there: `UIImpactFeedbackGenerator`, `UISelectionFeedbackGenerator` and `UINotificationFeedbackGenerator`
>     (`prepare()` at the crossing, one play per refresh event the haptics table names), and
>     `UIAccessibility.post(notification: .announcement, argument:)` for the refresh announcements. Nothing else: no view, no
>     representable, no window or responder access.
>   - That directory gets the same **100 % line-coverage gate** and **scope gate** as `Gesture/UIKit/` (S14 §5). On 17+ the
>     library installs and calls no UIKit object for the refresher.

Trade-offs:

- **For:**
  - It closes both 15–16 gaps, including the existing trigger-haptic and announcement gaps from M8b-2, not just the new
    events.
  - It is ~40 lines of fire-and-forget calls, with no touch, layout or rendering role, so it cannot affect scrolling or
    S4.
  - It follows the D33 / D88 precedent: scoped directory, `#if`, coverage and scope gates.
  - The generators are public API, available since iOS 10.
- **Against:**
  - It is a second UIKit directory in the library.
  - 15–16 gains haptics and announcements where today it has none. That changes established 15–16 behaviour, but toward
    17+ parity, which the no-15–16-gaps rule asks for.
  - Haptic feel cannot be verified on the simulator. A test can only check that the call happens (coverage, plus a
    DEBUG counter). Feel needs the user's device run on 15/16 (the M1 lane, item 5).
- **Alternative without UIKit:** keep the gaps documented. `onRefresherEvent` lets each app play its own haptic or post its
  own announcement. That still ships a 15–16 difference by default, so it is not recommended.

`scripts/check-uikit-scope.sh` and `scripts/coverage-uikit.sh` gain the second directory. Each file's guard line stays the
same.

### 5.4 SPEC S9 amendment text (D92)

To be inserted under S9 "API", plus the Mode line, the two "Behavior" bullets for haptics and accessibility, and
S11 / the parity matrix:

> **Amendment 2026-11-xx (user, D92) — refresh action delay and feedback hooks.** Every `refresher` member and `ztronRefresher` twin
> takes `refreshActionDelay: ZTronRefreshActionDelay = .immediate`. `.immediate` is the behaviour above. `.delayed(_:onRefreshCancelled:)`
> (`ZTronRefreshActionDelay.Duration`: `.milliseconds`, `.seconds`, iOS 15) starts a timer when the pull crosses the trigger. A pull that
> drops below the trigger (`dragPosition < 1`) before the lift cancels it. A lift at or past the trigger commits it: the hold opens and
> the action runs when the timer ends. A timer that ends under the finger waits for the lift, and the action runs at the lift unless
> the pull dropped below the trigger first. Each cancel calls `onRefreshCancelled`; a disappearance does not. A cancel is not the pull's
> one action, so crossing again restarts the timer. `triggerMode` has no effect with `.delayed`. The accessibility action runs the action
> at once. `ZTronRefreshState` gains `mode` `.waiting` / `.ready`, `delayProgress` + `delayAnimation` (a target and its curve, so a view
> interpolates the timer at render time) and `actionCount`. New modifiers: `refresherFeedback(haptics:accessibility:)` and
> `onRefresherEvent(perform:)`, with twins (`ZTronRefreshEvent`, `ZTronRefreshHaptics`, `ZTronRefreshHaptic`, `ZTronRefreshAccessibility`).
> The S4 rule for indicators holds: per frame only during a pull, and a custom view's body runs only when its state changes.

## 6. Tests and demo

- **Unit tests, engine:** `RefreshDelayEngineTests`, pure and clock by hand. Every row of §3, plus:
  - `.immediate` produces the same effect lists as today, checked against the existing `RefreshEngineTests` fixtures;
  - re-crossing restarts the timer;
  - a cancel after a committed `endRefreshing`;
  - `.delayed(.zero)` ≡ `.onRelease`;
  - a disabled edge mid-wait;
  - no callback on `.cancel`.
- **Unit tests, coordinator:** `RefreshDelayCoordinatorTests`, with a hand-driven `schedule`:
  - the wake at `until` with no frames;
  - `onRefreshCancelled` and `onRefresherEvent` order and counts;
  - `actionCount`;
  - haptic serial and payload per the table;
  - the hold opening at a committed lift (an over-pull springs to `−(aci.top + H)`);
  - the action's `Task` starting only at expiry.
- **Hosted indicator tests:** the custom-view body count with `ZTronRenderCounters`: 0 per frame past the trigger, timer
  part ≤ 3, content 0. `.immediate` built-in look unchanged.
- **UIKit feedback (if D93):** `RefreshFeedbackUIKitTests`, forced path, for the calls and the gate. Coverage 100 % via
  `scripts/coverage-uikit.sh`.
- **Demo:** `-ZTronScreen refresh -ZTronRefreshSection delayed`, with `-ZTronRefreshDelay <ms>` (default 800). It shows:
  - the three-part custom indicator with its counters;
  - an event log (`onRefresherEvent`);
  - action, cancel and `actionCount` readouts;
  - a delay picker (immediate / 300 ms / 800 ms / 2 s).
- **UI tests:** `RefreshDelayUITests`, one lane under the `ztron-ui-lane.lock`, private clones. XCUI drags are single
  segment with a final hold, so pull-backs are unit-tested, not UI-tested. The UI cases:
  - (a) a drag past the trigger released at once: no action until the delay, then one action;
  - (b) a drag past the trigger held longer than the delay: no action until the lift, one at the lift;
  - (c) `.immediate`: one action at the crossing, today's test;
  - (d) the counters of §4.4;
  - (e) the custom view's identity survives (the `@State` serial).
- **OS matrix:** 27.0 and 17.5, preferred and forced, then 18.x and 26.x for (a) and (b). 15/16: unit plus coverage here;
  the device run is the user's (item 5).

## 7. Build order (one session, commit at each green step)

1. Types + API parameter + resolver signature. Engine phases + `RefreshDelayEngineTests`.
2. Coordinator: timer wake, cancel callback, events, `actionCount`, haptic serial. `RefreshDelayCoordinatorTests`.
3. Feedback modifiers + twins. The accessibility struct replaces the hard-coded strings, with the same defaults.
4. Indicator: the reuse rule, `holdsPlacement`, built-in timer arc, the scoped glyph animation. Hosted counter tests.
   Existing `RefreshIndicator*Tests` re-run.
5. D93 directory + gates, if accepted.
6. Demo section + `RefreshDelayUITests`. Full `RefreshUITests` re-run on 27.0 + 17.5.
7. SPEC S9 / S2 text, parity row, handoff `docs/progress/REFDELAY-s1.md`, Orchestration line.

## 8. Decisions for the user

1. **D92 API as above.** The defaults to confirm:
   - a parameter on the refresher calls, not a configuration field;
   - two new `Mode` cases;
   - `onRefreshCancelled` not called on disappearance;
   - the accessibility action skips the delay;
   - no hysteresis at the trigger;
   - the haptic table in §5.1.
2. **D93 (scoped UIKit feedback on 15–16): accept or refuse.** If refused, the 15–16 haptic and announcement gaps stay
   documented, and the hook is the app's way out.

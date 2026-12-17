import Foundation
import SwiftUI
import Testing
import ScrollArbitration
import ZTronScrollPhysics
@testable import ZTronScrollView
#if canImport(UIKit) && os(iOS)
import UIKit
#endif

/// Spike PICKER-s1 (open items 37-39, D84): a sequence whose first finger lands on a wheel / date picker is the picker's
/// along its axis. The window probe reports it (`touchSequenceBegan(onPicker:)`); the coordinator drops that sequence's
/// drag samples when the first one is within 45° of vertical, settles a caught motion and tells a nested container
/// (`participantDeclined`). Real coordinators, real nested arbiter; the UIKit side is `UIKitObserverShellTests`'.
@MainActor
@Suite(.serialized)
struct PickerDeclineTests {
    final class Clock { var t: TimeInterval = 100 }

    @MainActor struct Side {
        let state: ZTronScrollState
        let coord: PanCoordinator
        let delegate: ReleaseDelegate
        var offset: CGPoint { state.peek.presentationOffset }
        var dragCallbacks: [String] {
            delegate.log.filter { $0 == "willBeginDragging" || $0 == "willEndDragging" || $0.hasPrefix("didEndDragging") }
        }
    }

    func makeSide(_ path: OSPath, axes: Axis.Set, content: CGSize, offset: CGPoint = .zero, paging: Bool = false,
                  viewport: CGSize = CGSize(width: 100, height: 200), absorbs: Bool = true, clock: Clock) -> Side {
        let s = makeState(path)
        let d = ReleaseDelegate()
        s.delegate = d
        s.now = { clock.t }
        s.isPagingEnabled = paging
        s.setMetrics(ScrollMetrics(viewportSize: viewport, contentSize: content, displayScale: 2))
        s.track(offset: offset, zoom: 1)
        d.log.removeAll()
        let c = withOSPath(path) { PanCoordinator(state: s, axes: axes) }
        c.pickersAbsorbDrags = absorbs
        return Side(state: s, coord: c, delegate: d)
    }

    func tick(_ clock: Clock, _ sides: Side..., frames: Int = 1) {
        for _ in 0..<frames {
            clock.t += 1.0 / 60
            for s in sides { s.state.step(to: Date(timeIntervalSinceReferenceDate: clock.t)) }
        }
    }

    let start = CGPoint(x: 50, y: 150)

    /// The SwiftUI pan of one sequence: three samples along `step`, its end, the last finger up (the observer's).
    func drag(_ sides: [Side], _ clock: Clock, step: CGSize) {
        for k in 1...3 {
            clock.t += 0.016
            let t = CGSize(width: step.width * CGFloat(k), height: step.height * CGFloat(k))
            for s in sides { s.coord.handle(.dragChanged(translation: t, startLocation: start, time: clock.t)) }
        }
        clock.t += 0.016
        let end = CGSize(width: step.width * 3, height: step.height * 3)
        for s in sides { s.coord.handle(.dragEnded(translation: end, time: clock.t, fallbackVelocity: nil)) }
        for s in sides { s.coord.handle(.touchesEnded(time: clock.t)) }
    }

    func vertical(_ path: OSPath, _ clock: Clock) -> Side {
        makeSide(path, axes: .vertical, content: CGSize(width: 100, height: 1000), offset: CGPoint(x: 0, y: 300), clock: clock)
    }

    // MARK: One view

    /// Baseline: the same drag without the probe's report scrolls.
    @Test(arguments: OSPath.allCases) func withoutAPickerTheDragScrolls(path: OSPath) {
        let clock = Clock()
        let v = vertical(path, clock)
        v.coord.touchSequenceBegan(onPicker: false)
        drag([v], clock, step: CGSize(width: 0, height: -20))
        #expect(v.offset.y > 300 && v.dragCallbacks.first == "willBeginDragging")
    }

    /// The wheel's drag: nothing moves, no drag callback, the sequence closes, nothing is left latched.
    @Test(arguments: OSPath.allCases) func aVerticalDragThatBeganOnAPickerNeverScrolls(path: OSPath) {
        let clock = Clock()
        let v = vertical(path, clock)
        v.coord.touchSequenceBegan(onPicker: true)
        drag([v], clock, step: CGSize(width: 4, height: -20))
        tick(clock, v, frames: 30)
        #expect(v.offset == CGPoint(x: 0, y: 300))
        #expect(v.dragCallbacks.isEmpty, "\(v.delegate.log)")
        #expect(!v.coord.isSequenceActive && !v.coord.declinedForPicker && v.state.phase == .idle)
    }

    /// `ztronScrollPickersAbsorbDrags(false)`, the default: a report (left from before it turned false) never declines.
    @Test(arguments: OSPath.allCases) func whileTheModifierIsOffAPickerReportChangesNothing(path: OSPath) {
        let clock = Clock()
        let v = makeSide(path, axes: .vertical, content: CGSize(width: 100, height: 1000), offset: CGPoint(x: 0, y: 300),
                         absorbs: false, clock: clock)
        v.coord.touchSequenceBegan(onPicker: true)
        drag([v], clock, step: CGSize(width: 0, height: -20))
        #expect(v.offset.y > 300 && v.dragCallbacks.first == "willBeginDragging")
        #expect(!v.coord.declinedForPicker)
    }

    /// The decline is the sequence's: the next one, from anywhere else, scrolls again.
    @Test(arguments: OSPath.allCases) func theNextSequenceScrollsAgain(path: OSPath) {
        let clock = Clock()
        let v = vertical(path, clock)
        v.coord.touchSequenceBegan(onPicker: true)
        drag([v], clock, step: CGSize(width: 0, height: -20))
        #expect(v.offset.y == 300)
        v.coord.touchSequenceBegan(onPicker: false)
        drag([v], clock, step: CGSize(width: 0, height: -20))
        #expect(v.offset.y > 300)
    }

    /// A drag cancelled by SwiftUI (no `.dragEnded`) leaves the latch on; the next sequence's report clears it.
    @Test func aNewReportClearsALeftoverLatch() {
        let clock = Clock()
        let v = vertical(.preferred, clock)
        v.coord.touchSequenceBegan(onPicker: true)
        v.coord.handle(.dragChanged(translation: CGSize(width: 0, height: -20), startLocation: start, time: clock.t))
        #expect(v.coord.declinedForPicker)
        v.coord.touchSequenceBegan(onPicker: false)
        #expect(!v.coord.declinedForPicker)
        drag([v], clock, step: CGSize(width: 0, height: -20))
        #expect(v.offset.y > 300)
    }

    /// Flatter than 45°: the wheel's pan fails across its axis (UIKit), so the drag stays this two-axis view's.
    @Test(arguments: OSPath.allCases) func aFlatDragOnAPickerStaysTheViews(path: OSPath) {
        let clock = Clock()
        let v = makeSide(path, axes: [.horizontal, .vertical], content: CGSize(width: 1000, height: 1000),
                         offset: CGPoint(x: 300, y: 300), clock: clock)
        v.coord.touchSequenceBegan(onPicker: true)
        drag([v], clock, step: CGSize(width: -20, height: -8))
        #expect(v.offset.x > 300 && v.dragCallbacks.first == "willBeginDragging")
        #expect(!v.coord.declinedForPicker)
    }

    /// Exactly 45° is the picker's (ties go to the wheel, as in `abs(dy) >= abs(dx)`).
    @Test func fortyFiveDegreesIsThePickers() {
        let clock = Clock()
        let v = makeSide(.preferred, axes: [.horizontal, .vertical], content: CGSize(width: 1000, height: 1000),
                         offset: CGPoint(x: 300, y: 300), clock: clock)
        v.coord.touchSequenceBegan(onPicker: true)
        drag([v], clock, step: CGSize(width: -15, height: -15))
        #expect(v.offset == CGPoint(x: 300, y: 300) && v.dragCallbacks.isEmpty)
    }

    /// A touch on the wheel catches a deceleration (the observer's touch-down), then the wheel takes the drag: the catch
    /// settles where it stopped the content (D60's `.settle`), no drag callback fires.
    @Test(arguments: OSPath.allCases) func aCaughtMotionSettlesWithoutDragCallbacks(path: OSPath) {
        let clock = Clock()
        let v = vertical(path, clock)
        v.state.beginDeceleration(x: .rest(position: 0), y: .spring(CriticalSpring(origin: 300, target: 500), start: clock.t),
                                  at: clock.t)
        v.delegate.log.removeAll()
        v.coord.touchSequenceBegan(onPicker: true)
        v.coord.handle(.touchDown(location: start, time: clock.t, touchCount: 1))
        #expect(v.coord.caughtUndecided && v.offset.y == 300)
        drag([v], clock, step: CGSize(width: 0, height: -20))
        tick(clock, v, frames: 60)
        #expect(abs(v.offset.y - 300) < 0.5, "rests at \(v.offset.y)")
        #expect(v.dragCallbacks.isEmpty, "\(v.delegate.log)")
        #expect(!v.coord.isSequenceActive && v.state.phase == .idle)
    }

    // MARK: One recognizer per window (PICKER-s4 S1b; the outermost view's hub of PICKER-s2 before)
    // Synchronous bodies: no other suite's main-actor job (a `.claimHooks` restore resets the registry) runs in between.

    #if canImport(UIKit) && os(iOS)
    /// One report on a window reaches every view of it that joined, and joining twice is joining once. Was the hub's test
    /// (`aHubReportReachesItsOwnerAndEveryMember`): the window's recognizer replaced the outermost view's hub.
    @Test func aWindowReportReachesEveryMember() {
        let clock = Clock()
        let outer = vertical(.preferred, clock), inner = vertical(.preferred, clock)
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 200, height: 200))
        PickerProbeRegistry.join(outer.coord, window)
        PickerProbeRegistry.join(inner.coord, window)
        PickerProbeRegistry.join(inner.coord, window)
        #expect(PickerProbeRegistry.members(on: window).count == 2)
        let probe = (window.gestureRecognizers ?? []).compactMap { $0 as? UIKitTouchObserverRecognizer }
        #expect(probe.count == 1 && probe.first?.feedsCore == false && probe.first?.reportsPickers == true)
        Self.report(window, onPicker: true)
        drag([outer, inner], clock, step: CGSize(width: 0, height: -20))
        #expect(outer.offset.y == 300 && inner.offset.y == 300, "both heard the picker")
        Self.report(window, onPicker: false)
        drag([outer, inner], clock, step: CGSize(width: 0, height: -20))
        #expect(outer.offset.y > 300 && inner.offset.y > 300)
        PickerProbeRegistry.leave(outer.coord)
        PickerProbeRegistry.leave(inner.coord)
        #expect(!(window.gestureRecognizers ?? []).contains { $0 is UIKitTouchObserverRecognizer })
    }

    /// A member that went away hears nothing and is dropped; the window keeps its recognizer for the live ones. Was the
    /// hub's `aMemberThatWentAwayIsDropped`.
    @Test func aMemberThatWentAwayIsDropped() {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 200, height: 200))
        let kept = PanCoordinator(state: ZTronScrollState(), axes: .vertical)
        do {
            let gone = PanCoordinator(state: ZTronScrollState(), axes: .vertical)
            PickerProbeRegistry.join(gone, window)
            #expect(PickerProbeRegistry.members(on: window).count == 1)
        }
        PickerProbeRegistry.join(kept, window)
        #expect(PickerProbeRegistry.members(on: window).count == 1)
        Self.report(window, onPicker: true)
        #expect(kept.sequenceBeganOnPicker)
        PickerProbeRegistry.leave(kept)
        #expect(PickerProbeRegistry.members(on: window).isEmpty
                && !(window.gestureRecognizers ?? []).contains { $0 is UIKitTouchObserverRecognizer })
    }

    /// What the window's recognizer tells at a sequence's first touch-down (no `UITouch` can be made here; the hit-view rule
    /// is `PickerProbeRuleTests`'): `onPicker` to its sink, the window's members.
    static func report(_ window: UIWindow, onPicker: Bool) {
        for r in (window.gestureRecognizers ?? []).compactMap({ $0 as? UIKitTouchObserverRecognizer }) {
            r.sink?.touchSequenceBegan(onPicker: onPicker)
        }
    }
    #endif

    // MARK: Nested (open item 38)

    @MainActor struct Rig {
        let outer: Side
        let inner: Side
        let clock: Clock
        var arbiter: NestedScrollArbiter { outer.coord.nestedArbiter }
    }

    /// Outer vertical list holding a vertical inner list (the picker is in the inner), or a horizontal pager whose page 0
    /// is that inner list.
    func make(_ path: OSPath, pager: Bool) -> Rig {
        let clock = Clock()
        let outer = pager
            ? makeSide(path, axes: .horizontal, content: CGSize(width: 300, height: 200), paging: true, clock: clock)
            : makeSide(path, axes: .vertical, content: CGSize(width: 100, height: 1000), offset: CGPoint(x: 0, y: 300), clock: clock)
        let inner = makeSide(path, axes: .vertical, content: CGSize(width: 100, height: 1000), offset: CGPoint(x: 0, y: 300),
                             clock: clock)
        inner.coord.setArbiter(outer.coord.nestedArbiter)
        inner.coord.participant?.register(frame: CGRect(x: 0, y: pager ? 0 : 300, width: 100, height: 200))
        outer.delegate.log.removeAll(); inner.delegate.log.removeAll()
        return Rig(outer: outer, inner: inner, clock: clock)
    }

    /// Both probes saw the picker (one window, one hit view): whichever SwiftUI pan reports first, nothing moves, and the
    /// arbiter's sequence ends with the touch.
    @Test(arguments: OSPath.allCases, [true, false]) func aWheelDragInANestedInnerMovesNeitherView(path: OSPath, innerFirst: Bool) {
        let r = make(path, pager: false)
        for s in [r.inner, r.outer] { s.coord.touchSequenceBegan(onPicker: true) }
        r.outer.coord.handle(.touchDown(location: start, time: r.clock.t, touchCount: 1))
        r.inner.coord.handle(.touchDown(location: start, time: r.clock.t, touchCount: 1))
        drag(innerFirst ? [r.inner, r.outer] : [r.outer, r.inner], r.clock, step: CGSize(width: 0, height: -20))
        tick(r.clock, r.outer, r.inner, frames: 30)
        #expect(r.outer.offset.y == 300 && r.inner.offset.y == 300)
        #expect(r.outer.dragCallbacks.isEmpty && r.inner.dragCallbacks.isEmpty)
        #expect(!r.arbiter.isSequenceActive && !r.outer.coord.isSequenceActive && !r.inner.coord.isSequenceActive)
    }

    /// Baseline of the same rig without the report: the shared vertical drag is the inner's (the arbiter's rule).
    @Test(arguments: OSPath.allCases) func baselineTheNestedDragIsTheInnersWithoutAPicker(path: OSPath) {
        let r = make(path, pager: false)
        for s in [r.inner, r.outer] { s.coord.touchSequenceBegan(onPicker: false) }
        r.outer.coord.handle(.touchDown(location: start, time: r.clock.t, touchCount: 1))
        r.inner.coord.handle(.touchDown(location: start, time: r.clock.t, touchCount: 1))
        drag([r.outer, r.inner], r.clock, step: CGSize(width: 0, height: -20))
        #expect(r.inner.offset.y > 300 && r.outer.offset.y == 300)
    }

    /// Pager: a vertical wheel drag on page 0 moves nothing; a horizontal swipe from the wheel still pages.
    @Test(arguments: OSPath.allCases) func aPagerPageKeepsPagingFromTheWheel(path: OSPath) {
        let r = make(path, pager: true)
        for s in [r.inner, r.outer] { s.coord.touchSequenceBegan(onPicker: true) }
        r.outer.coord.handle(.touchDown(location: start, time: r.clock.t, touchCount: 1))
        r.inner.coord.handle(.touchDown(location: start, time: r.clock.t, touchCount: 1))
        drag([r.outer, r.inner], r.clock, step: CGSize(width: 0, height: -20))
        tick(r.clock, r.outer, r.inner, frames: 30)
        #expect(r.outer.offset.x == 0 && r.inner.offset.y == 300)
        #expect(r.outer.dragCallbacks.isEmpty && r.inner.dragCallbacks.isEmpty)

        for s in [r.inner, r.outer] { s.coord.touchSequenceBegan(onPicker: true) }
        r.outer.coord.handle(.touchDown(location: start, time: r.clock.t, touchCount: 1))
        r.inner.coord.handle(.touchDown(location: start, time: r.clock.t, touchCount: 1))
        drag([r.outer, r.inner], r.clock, step: CGSize(width: -20, height: 0))
        tick(r.clock, r.outer, r.inner, frames: 120)
        #expect(r.outer.offset.x == 100, "paged to \(r.outer.offset.x)")
        #expect(r.inner.offset.y == 300 && r.inner.dragCallbacks.isEmpty)
    }
}

/// PICKER-s4 S1 (design docs/design/PICKER-default-on.md §4): the modifier's three states and what each makes a view do.
@Suite struct PickerProbeModeTests {
    @Test func theResolutionTable() {
        #expect(PickerProbeMode.resolve(.on, unsetMeansOn: false) == .on)
        #expect(PickerProbeMode.resolve(.on, unsetMeansOn: true) == .on)
        #expect(PickerProbeMode.resolve(.off, unsetMeansOn: false) == .off)
        #expect(PickerProbeMode.resolve(.off, unsetMeansOn: true) == .off, "an explicit false wins over the default")
        #expect(PickerProbeMode.resolve(.unset, unsetMeansOn: false) == .off, "D88 today: unset is off")
        #expect(PickerProbeMode.resolve(.unset, unsetMeansOn: true) == .onNoAnchor)
    }

    @Test func everyModeButOffAbsorbs() {
        #expect(!PickerProbeMode.off.absorbs)
        #expect(PickerProbeMode.onNoAnchor.absorbs && PickerProbeMode.on.absorbs)
    }

    /// S1b: where the window cannot be told without a UIKit view, only an explicit `true` falls back: to an anchor at the top
    /// of a tree, never inside another ZTron view (PICKER-decline §5.1), where it takes the tree's window instead.
    @Test func onlyAnExplicitOnFallsBackAndNeverToANestedAnchor() {
        #expect(PickerProbeMode.on.fallback(enclosed: false) == .anchor)
        #expect(PickerProbeMode.on.fallback(enclosed: true) == .enclosingWindow)
        #expect(PickerProbeMode.onNoAnchor.fallback(enclosed: false) == PickerProbeFallback.none)
        #expect(PickerProbeMode.onNoAnchor.fallback(enclosed: true) == PickerProbeFallback.none)
        #expect(PickerProbeMode.off.fallback(enclosed: false) == PickerProbeFallback.none)
    }

    /// DEBUG `-ZTronPickerProbeDefault on` turns the unset state on (S2's lanes); nothing else does, and this process has no
    /// such argument, so unset is off here.
    @Test func theDefaultIsOffUnlessTheLaunchArgumentSaysOn() {
        #expect(PickerProbeDefault.isOn(arguments: ["-ZTronPickerProbeDefault", "on"]))
        #expect(PickerProbeDefault.isOn(arguments: ["x", "-ZTronPickerProbeDefault", "on", "y"]))
        #expect(!PickerProbeDefault.isOn(arguments: []))
        #expect(!PickerProbeDefault.isOn(arguments: ["-ZTronPickerProbeDefault", "off"]))
        #expect(!PickerProbeDefault.isOn(arguments: ["-ZTronPickerProbeDefault"]), "no value")
        #expect(!PickerProbeDefault.isOn(arguments: ["-ZTronPickerProbeDefault", "ON"]))
        #expect(!PickerProbeDefault.unsetMeansOn)
    }
}

#if canImport(UIKit) && os(iOS)
/// The probe's two pure answers on real UIKit views (the touch overrides are the demo UI tests').
@MainActor
@Suite struct PickerProbeRuleTests {
    @Test func aViewInsideAPickerViewIsInAPicker() {
        let picker = UIPickerView(), cell = UIView(), leaf = UIView()
        picker.addSubview(cell); cell.addSubview(leaf)
        #expect(UIKitTouchObserverRecognizer.isInPicker(leaf))
        #expect(UIKitTouchObserverRecognizer.isInPicker(picker))
    }

    @Test func aViewInsideAWheelsDatePickerIsInAPicker() {
        let picker = UIDatePicker(), leaf = UIView()
        picker.preferredDatePickerStyle = .wheels
        picker.addSubview(leaf)
        #expect(picker.datePickerStyle == .wheels)
        #expect(UIKitTouchObserverRecognizer.isInPicker(leaf))
    }

    /// Compact and graphical date pickers do not turn under a vertical drag: it scrolls, as in a native `ScrollView`.
    @Test(arguments: [UIDatePickerStyle.compact, .inline]) func aCompactOrGraphicalDatePickerIsNot(style: UIDatePickerStyle) {
        let picker = UIDatePicker(), leaf = UIView()
        picker.preferredDatePickerStyle = style
        picker.addSubview(leaf)
        #expect(picker.datePickerStyle == style)
        #expect(!UIKitTouchObserverRecognizer.isInPicker(leaf))
    }

    @Test func anyOtherViewIsNot() {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 800)), host = UIView(), leaf = UIView()
        window.addSubview(host); host.addSubview(leaf)
        #expect(!UIKitTouchObserverRecognizer.isInPicker(leaf))
        #expect(!UIKitTouchObserverRecognizer.isInPicker(UISlider()))
        #expect(!UIKitTouchObserverRecognizer.isInPicker(nil))
    }

    @Test func anEventWithNoOtherTouchBeginsASequence() {
        #expect(UIKitTouchObserverRecognizer.beginsSequence([], UIEvent()))
    }

    @MainActor final class Heard: PickerProbeSink {
        var reports: [Bool] = []
        func touchSequenceBegan(onPicker: Bool) { reports.append(onPicker) }
    }

    /// Probe-only (17+, one per window since PICKER-s4 S1b): the recognizer reports a sequence's first touch-down to its sink
    /// and feeds nothing (no anchor, no coordinator, no catch state); `install` neither. D31's observer keeps its coordinator
    /// as its sink.
    @Test func theProbeOnlyRecognizerFeedsNothing() {
        let heard = Heard()
        let r = UIKitTouchObserverRecognizer(probeFor: heard)
        #expect(r.feedsCore == false && r.reportsPickers && r.sink === heard)
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 800))
        r.install(on: window)
        r.touchesBegan([], with: UIEvent())
        r.touchesMoved([], with: UIEvent())
        r.touchesEnded([], with: UIEvent())
        #expect(heard.reports == [false], "one report, at the touch-down")
        #expect(r.state == .possible && r.view === window)
        r.install(on: nil)
        #expect(r.view == nil)
        let coordinator = PanCoordinator(state: ZTronScrollState(), axes: .vertical)
        let d31 = UIKitTouchObserverRecognizer(anchor: UIKitTouchAnchorView(), coordinator: coordinator,
                                               catchState: CatchObserverState())
        #expect(d31.feedsCore && !d31.reportsPickers && d31.sink === coordinator)
    }
}

/// `ztronScrollPickersAbsorbDrags(_:)`: an environment value the pan adapter mirrors into the coordinator and into the
/// window recognizer (hosted, real window). Three states since PICKER-s4 S1: unset (the default) and an explicit `false` install
/// nothing on 17+ while `PickerProbeDefault.unsetMeansOn` is false (every build without DEBUG `-ZTronPickerProbeDefault on`).
@MainActor
@Suite(.serialized, .claimHooks) struct PickerAbsorbModifierTests {
    /// The probe's launch route (the leaf on every 17+ OS since PICKER-s4 S1b; D103 on 17.x before), with the hosted window as
    /// the only candidate (the unit tests' process is not an app: the library's own source answers nil there).
    init() {
        ControlClaimRoutePolicy.override = nil
        ViewWindowFinder.sceneSource = { [] }
    }

    private func hosted<V: View>(_ view: V) -> UIWindow {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 200, height: 200))
        ViewWindowFinder.sceneSource = { [ControlClaimCore.SceneWindows(windows: [window])] }
        return host(view, in: window)
    }

    @MainActor final class Seen { var values: [String: PickerAbsorbSetting] = [:] }
    struct EnvProbe: View {
        let seen: Seen
        let tag: String
        @Environment(\.ztronPickersAbsorbDrags) private var setting
        var body: some View {
            seen.values[tag] = setting
            return Color.clear.frame(width: 1, height: 1)
        }
    }

    @Test func theEnvironmentValueDefaultsToUnsetPropagatesAndTheNearestWins() {
        let seen = Seen()
        let w = host(VStack {
            EnvProbe(seen: seen, tag: "none")
            VStack { VStack { EnvProbe(seen: seen, tag: "grandchild") } }.ztronScrollPickersAbsorbDrags()
            VStack { EnvProbe(seen: seen, tag: "explicitTrue") }.ztronScrollPickersAbsorbDrags(true)
            VStack { EnvProbe(seen: seen, tag: "explicitFalse") }.ztronScrollPickersAbsorbDrags(false)
            VStack { EnvProbe(seen: seen, tag: "nearestFalse") }
                .ztronScrollPickersAbsorbDrags(false).ztronScrollPickersAbsorbDrags()
            VStack { EnvProbe(seen: seen, tag: "nearestTrue") }
                .ztronScrollPickersAbsorbDrags().ztronScrollPickersAbsorbDrags(false)
        })
        #expect(seen.values["none"] == .unset && seen.values["grandchild"] == .on && seen.values["explicitTrue"] == .on)
        #expect(seen.values["explicitFalse"] == .off && seen.values["nearestFalse"] == .off && seen.values["nearestTrue"] == .on)
        _ = w
    }

    @MainActor final class Model: ObservableObject { @Published var setting = PickerAbsorbSetting.unset }

    /// The adapter alone; `setting` is written as the environment value, so `.unset` is the default's own state.
    private struct AdapterHost: View {
        @ObservedObject var model: Model
        let coordinator: PanCoordinator
        var body: some View {
            Color.clear.frame(width: 200, height: 200)
                .modifier(PanGestureAdapter(coordinator: coordinator, axes: .vertical))
                .environment(\.ztronPickersAbsorbDrags, model.setting)
        }
    }

    func recognizers(_ w: UIWindow) -> [UIKitTouchObserverRecognizer] {
        (w.gestureRecognizers ?? []).compactMap { $0 as? UIKitTouchObserverRecognizer }
    }

    /// 17+: unset (the default) installs nothing while `unsetMeansOn` is false; on installs one probe-only recognizer that
    /// reports; an explicit off removes it, and unset again keeps it away.
    @Test func onTheSwiftUIObserverPathTheModifierAddsAndRemovesAProbeOnlyRecognizer() {
        let s = makeState(.preferred)
        guard !s.usesUIKitTouchObserver else { return }   // a real 15-16 runtime: the next test's shape
        #expect(!PickerProbeDefault.unsetMeansOn)
        let c = PanCoordinator(state: s, axes: .vertical)
        let model = Model()
        let w = hosted(AdapterHost(model: model, coordinator: c))
        #expect(recognizers(w).isEmpty && !c.pickersAbsorbDrags, "unset")
        model.setting = .on
        pump(0.15)
        let r = recognizers(w)
        #expect(r.count == 1 && r.first?.feedsCore == false && r.first?.reportsPickers == true && c.pickersAbsorbDrags)
        model.setting = .off
        pump(0.15)
        #expect(recognizers(w).isEmpty && !c.pickersAbsorbDrags, "explicit off")
        model.setting = .unset
        pump(0.15)
        #expect(recognizers(w).isEmpty && !c.pickersAbsorbDrags, "unset again")
        _ = w
    }

    /// 17+: an explicit off from the first body installs nothing, as unset does.
    @Test func anExplicitOffFromTheStartInstallsNothing() {
        let s = makeState(.preferred)
        guard !s.usesUIKitTouchObserver else { return }
        let c = PanCoordinator(state: s, axes: .vertical)
        let model = Model()
        model.setting = .off
        let w = hosted(AdapterHost(model: model, coordinator: c))
        pump(0.15)
        #expect(recognizers(w).isEmpty && !c.pickersAbsorbDrags)
        _ = w
    }

    /// 17+: in a nested pair under the modifier each view finds the window with its own leaf and joins the window's one
    /// recognizer (PICKER-s4 S1b; before, only the outer view installed it and the inner joined the outer's hub).
    @Test func aNestedAdapterJoinsTheSameWindowsRecognizer() {
        let s = makeState(.preferred)
        guard !s.usesUIKitTouchObserver else { return }   // a real 15-16 runtime: every view has its own D31 recognizer
        let outer = PanCoordinator(state: s, axes: .vertical)
        let inner = PanCoordinator(state: makeState(.preferred), axes: .horizontal)
        let w = hosted(Color.clear.frame(width: 200, height: 200)
            .overlay(Color.clear.frame(width: 100, height: 100)
                .modifier(PanGestureAdapter(coordinator: inner, axes: .horizontal))
                .environment(\.ztronPickerProbeHub, outer.pickerProbe)
                .environment(\.ztronPickerProbeScope, outer.pickerProbeScope))
            .modifier(PanGestureAdapter(coordinator: outer, axes: .vertical))
            .ztronScrollPickersAbsorbDrags())
        pump(0.1)
        let members = PickerProbeRouteTests.coordinators(on: w)
        #expect(recognizers(w).count == 1 && members.count == 2)
        #expect(members.contains { $0 === outer } && members.contains { $0 === inner })
        #expect(outer.pickersAbsorbDrags && inner.pickersAbsorbDrags)
        _ = w
    }

    /// The real plumbing: one recognizer on 17+ that both views joined, and one D31 recognizer per view in the 15-16 shape
    /// (which joins nothing).
    @Test(arguments: [false, true]) func nestedScrollViewsInstallOneProbeOn17AndLater(uikitShape: Bool) {
        withOSPath(uikitShape ? .forcedFallback : .preferred) {
            if uikitShape { ZTronAvailability.forceUIKitTouchObserver(true) }
            defer { ZTronAvailability.forceUIKitTouchObserver(false) }
            let outer = ZTronScrollState(), inner = ZTronScrollState()
            let uikit = outer.usesUIKitTouchObserver
            guard uikit == uikitShape else { return }   // release builds cannot force; a real 15-16 runtime is always D31
            let w = hosted(ZTronScrollView(.vertical, state: outer) {
                VStack(spacing: 0) {
                    ZTronScrollView(.horizontal, state: inner) { Color.red.frame(width: 600, height: 50) }.frame(height: 50)
                    Color.blue.frame(height: 1000)
                }
            }.ztronScrollPickersAbsorbDrags())
            #expect(recognizers(w).count == (uikit ? 2 : 1))
            #expect(recognizers(w).allSatisfy { $0.reportsPickers && $0.feedsCore == uikit })
            #expect(PickerProbeRegistry.members(on: w).count == (uikit ? 0 : 2))
            _ = w
        }
    }

    /// 15-16 shape (D31, forced on a 17+ simulator): the recognizer is there in every state, feeds the core, mirrors the
    /// setting (unset and off report nothing).
    @Test func onTheUIKitObserverPathTheRecognizerStaysAndMirrorsTheFlag() {
        withOSPath(.forcedFallback) {
            ZTronAvailability.forceUIKitTouchObserver(true)
            defer { ZTronAvailability.forceUIKitTouchObserver(false) }
            let s = ZTronScrollState()
            guard s.usesUIKitTouchObserver else { return }   // release builds cannot force
            let c = PanCoordinator(state: s, axes: .vertical)
            let model = Model()
            let w = host(AdapterHost(model: model, coordinator: c))
            #expect(recognizers(w).map(\.feedsCore) == [true] && recognizers(w).first?.reportsPickers == false)
            model.setting = .on
            pump(0.15)
            #expect(recognizers(w).map(\.reportsPickers) == [true] && recognizers(w).first?.feedsCore == true)
            #expect(c.pickersAbsorbDrags)
            model.setting = .off
            pump(0.15)
            #expect(recognizers(w).map(\.reportsPickers) == [false] && !c.pickersAbsorbDrags)
            model.setting = .unset
            pump(0.15)
            #expect(recognizers(w).map(\.reportsPickers) == [false] && !c.pickersAbsorbDrags)
            _ = w
        }
    }

    // MARK: Switching at run time (PICKER-s4 S1, gap 6 of PICKER-default-on.md §3; SPEC S12: the switch changes nothing else)

    @MainActor final class FlipCount { static var bodies = 0; static var appears = 0; static var marks = Set<Int>() }
    /// Input-free and stateful, with a constant initial value: every rebuild of the parent makes a byte-identical value (SwiftUI
    /// compares a newly met view type's bytes, so a fresh `UUID()` per init would re-run the body at any update of the parent).
    /// The first appearance writes a mark into the `@State`: a new identity shows as a second appearance and a new mark.
    struct FlipContent: View {
        @State private var mark = 0
        var body: some View {
            FlipCount.bodies += 1
            FlipCount.marks.insert(mark)
            return Color.red.frame(height: 1000).onAppear {
                FlipCount.appears += 1
                if mark == 0 { mark = FlipCount.appears }
            }
        }
    }

    /// A parent whose body re-runs with the setting and rebuilds the scroll view around the content. `explicit`: through
    /// the public modifier (`true` / `false`); else the environment value itself, so `.unset` is reachable.
    private struct Flipping: View {
        @ObservedObject var model: Model
        let state: ZTronScrollState
        let explicit: Bool
        var body: some View {
            if explicit {
                ZTronScrollView(.vertical, state: state) { FlipContent() }.ztronScrollPickersAbsorbDrags(model.setting == .on)
            } else {
                ZTronScrollView(.vertical, state: state) { FlipContent() }.environment(\.ztronPickersAbsorbDrags, model.setting)
            }
        }
    }

    /// Before S1 the 17+ content moved between `content` and `content.background { probe }` when the modifier flipped: a new
    /// identity, its `@State` lost, its body and `onAppear` run again. Now only the background's contents change. The
    /// recognizer count shows each switch took effect (17+: one probe while on; a real 15-16 runtime: the D31 recognizer
    /// throughout). The preferred path only, outside any `withOSPath` scope: a run-loop pump inside a forced scope races the
    /// async `AvailabilityTests` (ITEM99-s1 K4), and the switch's structure is the same on both paths.
    @Test(arguments: [true, false]) func switchingAtRunTimeKeepsTheContentsStateAndRunsNoContentBody(explicit: Bool) {
        let s = makeState(.preferred)
        let model = Model()
        model.setting = explicit ? .on : .unset
        FlipCount.bodies = 0; FlipCount.appears = 0; FlipCount.marks = []
        let w = hosted(Flipping(model: model, state: s, explicit: explicit))
        pump(0.15)
        let uikit = s.usesUIKitTouchObserver
        func expectProbe(_ on: Bool, _ step: String) {
            let r = recognizers(w)
            #expect(r.count == (uikit || on ? 1 : 0) && r.allSatisfy { $0.reportsPickers == on && $0.feedsCore == uikit },
                    "explicit=\(explicit) \(step): \(r.count) recognizers")
        }
        expectProbe(explicit, "first")
        let bodies = FlipCount.bodies, marks = FlipCount.marks
        #expect(FlipCount.appears == 1 && marks == [0, 1], "appears \(FlipCount.appears), marks \(marks)")
        let steps: [PickerAbsorbSetting] = explicit ? [.off, .on, .off, .on] : [.on, .unset, .on, .unset]
        for setting in steps {
            model.setting = setting
            pump(0.15)
            expectProbe(setting == .on, "\(setting)")
        }
        #expect(FlipCount.bodies == bodies, "explicit=\(explicit): content bodies \(bodies) -> \(FlipCount.bodies)")
        #expect(FlipCount.appears == 1 && FlipCount.marks == marks,
                "explicit=\(explicit): the content keeps its state (appears \(FlipCount.appears), marks \(FlipCount.marks))")
        _ = w
    }
}
#endif

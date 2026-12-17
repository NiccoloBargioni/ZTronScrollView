#if canImport(UIKit) && os(iOS)
import SwiftUI
import Testing
import UIKit
@testable import ZTronScrollView

// PICKER-s4 S1b (design docs/design/PICKER-default-on.md §4, gaps 1-5 of §3): D88's probe is one passive recognizer per window
// (`PickerProbeRegistry`), which every ZTron view of the window on the SwiftUI path joins once its own leaf finds the window;
// a view inside another ZTron view (its content, scaling header or refresh overlay) never builds an anchor and waits for its
// tree's window instead (`PickerProbeScope`); `.onNoAnchor` builds nothing UIKit. Windows are injected through
// `ViewWindowFinder.sceneSource`, as in `PickerProbeRouteTests`.

@MainActor final class HeardReports: PickerProbeSink {
    var reports: [Bool] = []
    func touchSequenceBegan(onPicker: Bool) { reports.append(onPicker) }
}

@MainActor func probeRecognizers(_ window: UIWindow) -> [UIKitTouchObserverRecognizer] {
    (window.gestureRecognizers ?? []).compactMap { $0 as? UIKitTouchObserverRecognizer }
}

/// The registry alone: real windows, fake members.
@MainActor
@Suite(.serialized, .claimHooks)
struct PickerProbeRegistryTests {
    private func window() -> UIWindow { UIWindow(frame: CGRect(x: 0, y: 0, width: 200, height: 200)) }

    @Test func oneRecognizerForEveryMemberOfAWindowRemovedWithTheLast() {
        let w = window()
        let members = (0..<3).map { _ in HeardReports() }
        for m in members { PickerProbeRegistry.join(m, w) }
        PickerProbeRegistry.join(members[0], w)                              // joining twice is joining once
        let r = probeRecognizers(w)
        #expect(r.count == 1 && PickerProbeRegistry.members(on: w).count == 3)
        #expect(r.first?.feedsCore == false && r.first?.reportsPickers == true && r.first?.view === w)
        PickerProbeRegistry.leave(members[0])
        PickerProbeRegistry.leave(members[1])
        #expect(probeRecognizers(w).count == 1 && probeRecognizers(w).first === r.first, "the same recognizer stays")
        PickerProbeRegistry.leave(members[2])
        #expect(probeRecognizers(w).isEmpty && PickerProbeRegistry.members(on: w).isEmpty && r.first?.view == nil)
        PickerProbeRegistry.leave(members[2])                                // leaving twice is harmless
    }

    /// A member of one window that joins another moves: the old window keeps its recognizer for its other members, and
    /// loses it with its last.
    @Test func aMemberThatChangesWindowMoves() {
        let a = window(), b = window()
        let moving = HeardReports(), staying = HeardReports()
        PickerProbeRegistry.join(moving, a)
        PickerProbeRegistry.join(staying, a)
        PickerProbeRegistry.join(moving, b)
        #expect(PickerProbeRegistry.members(on: a).map { $0 === staying } == [true])
        #expect(PickerProbeRegistry.members(on: b).map { $0 === moving } == [true])
        #expect(probeRecognizers(a).count == 1 && probeRecognizers(b).count == 1)
        PickerProbeRegistry.join(staying, b)
        #expect(probeRecognizers(a).isEmpty && PickerProbeRegistry.members(on: b).count == 2 && probeRecognizers(b).count == 1)
    }

    /// Two windows, two recognizers: a touch-down in one is told to that window's members only (the real path, an empty
    /// touch set: not on a picker).
    @Test func twoWindowsHearOnlyTheirOwnTouches() {
        let a = window(), b = window()
        let inA = HeardReports(), inB = HeardReports()
        PickerProbeRegistry.join(inA, a)
        PickerProbeRegistry.join(inB, b)
        #expect(probeRecognizers(a).count == 1 && probeRecognizers(b).count == 1 && probeRecognizers(a).first !== probeRecognizers(b).first)
        probeRecognizers(a).first?.touchesBegan([], with: UIEvent())
        #expect(inA.reports == [false] && inB.reports.isEmpty)
        probeRecognizers(b).first?.sink?.touchSequenceBegan(onPicker: true)
        #expect(inA.reports == [false] && inB.reports == [true])
    }

    /// A report reaches the live members only; a member that went away is dropped then, and the others keep the recognizer.
    @Test func reportsReachOnlyLiveMembers() {
        let w = window()
        let live = HeardReports()
        PickerProbeRegistry.join(live, w)
        do {
            let gone = HeardReports()
            PickerProbeRegistry.join(gone, w)
            #expect(PickerProbeRegistry.members(on: w).count == 2)
        }
        #expect(PickerProbeRegistry.members(on: w).count == 1, "a dead member is not listed")
        probeRecognizers(w).first?.sink?.touchSequenceBegan(onPicker: true)
        #expect(live.reports == [true] && probeRecognizers(w).count == 1)
    }

    @Test func resetUninstallsEveryRecognizer() {
        let a = window(), b = window()
        let m = HeardReports(), n = HeardReports()
        PickerProbeRegistry.join(m, a)
        PickerProbeRegistry.join(n, b)
        PickerProbeRegistry.reset()
        #expect(probeRecognizers(a).isEmpty && probeRecognizers(b).isEmpty && PickerProbeRegistry.members(on: a).isEmpty)
    }
}

/// The tree's scope alone (pure: any object stands for a window).
@MainActor
@Suite struct PickerProbeScopeTests {
    final class Place {}
    final class Waiter {}

    @MainActor final class Log { var heard: [ObjectIdentifier] = [] }

    @Test func aWaiterHearsEachNewWindowOnceUntilItStops() {
        let scope = PickerProbeScope(), waiter = Waiter(), log = Log()
        scope.wait(waiter) { (p: Place) in log.heard.append(ObjectIdentifier(p)) }
        #expect(log.heard.isEmpty && scope.waiterCount == 1)
        let a = Place(), b = Place()
        scope.publish(a)
        scope.publish(a)
        #expect(log.heard == [ObjectIdentifier(a)])
        scope.wait(waiter) { (p: Place) in log.heard.append(ObjectIdentifier(p)) }   // again: one entry, told the known window now
        #expect(log.heard == [ObjectIdentifier(a), ObjectIdentifier(a)] && scope.waiterCount == 1)
        scope.publish(b)
        #expect(log.heard.last == ObjectIdentifier(b) && log.heard.count == 3)
        scope.stopWaiting(waiter)
        scope.publish(a)
        #expect(log.heard.count == 3 && scope.waiterCount == 0)
    }

    /// The window is held weakly, and a waiter of another type hears nothing.
    @Test func theWindowIsWeakAndTyped() {
        let scope = PickerProbeScope(), log = Log()
        do { scope.publish(Place()) }
        let forPlaces = Waiter(), forWaiters = Waiter()
        scope.wait(forPlaces) { (p: Place) in log.heard.append(ObjectIdentifier(p)) }
        #expect(log.heard.isEmpty, "the published window went away")
        scope.wait(forWaiters) { (w: Waiter) in log.heard.append(ObjectIdentifier(w)) }
        let kept = Place()
        scope.publish(kept)
        #expect(log.heard == [ObjectIdentifier(kept)], "only the waiter for this type heard it")
        let same = scope
        #expect(scope == same && scope != PickerProbeScope())
    }
}

/// Real `ZTronScrollView` trees (hosted): who joins, who anchors, who waits.
@MainActor
@Suite(.serialized, .claimHooks)
struct PickerProbeTreeTests {
    init() {
        ControlClaimRoutePolicy.override = nil
        ViewWindowFinder.sceneSource = { [] }
    }

    /// `canTell`: the hosted window is the only candidate (the leaf finds it); else no candidate at all (`nil`: no app, or an
    /// extension that knows no window), so the window cannot be told without a UIKit view.
    private func hosted<V: View>(_ view: V, canTell: Bool) -> UIWindow {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 200, height: 400))
        if canTell {
            ViewWindowFinder.sceneSource = { [ControlClaimCore.SceneWindows(windows: [window])] }
        } else {
            ViewWindowFinder.sceneSource = { nil }
        }
        let w = host(view, in: window)
        pump(0.15)
        return w
    }

    private func coordinators(_ w: UIWindow) -> [PanCoordinator] { PickerProbeRouteTests.coordinators(on: w) }

    private func probeAnchors(_ w: UIWindow) -> Int { PickerProbeRouteTests.anchors(in: w).count }

    /// An outer vertical view whose content holds a horizontal view.
    private func nested(_ outer: ZTronScrollState, _ inner: ZTronScrollState) -> some View {
        ZTronScrollView(.vertical, state: outer) {
            VStack(spacing: 0) {
                ZTronScrollView(.horizontal, state: inner) { Color.red.frame(width: 600, height: 50) }.frame(height: 50)
                Color.blue.frame(height: 1000)
            }
        }
    }

    /// Both views find the window with their own leaves and join its one recognizer: a report reaches both (the outermost
    /// view installed and the nested one joined its hub before S1b).
    @Test func nestedViewsJoinOneRecognizerAndBothHearAReport() {
        let outer = makeState(.preferred), inner = makeState(.preferred)
        guard !outer.usesUIKitTouchObserver else { return }   // a real 15-16 runtime: every view has its own D31 recognizer
        let w = hosted(nested(outer, inner).ztronScrollPickersAbsorbDrags(), canTell: true)
        let joined = coordinators(w)
        #expect(probeRecognizers(w).count == 1 && joined.count == 2 && probeAnchors(w) == 0)
        #expect(Set(joined.map { ObjectIdentifier($0.state) }) == [ObjectIdentifier(outer), ObjectIdentifier(inner)])
        PickerDeclineTests.report(w, onPicker: true)
        #expect(joined.allSatisfy { $0.sequenceBeganOnPicker && $0.pickersAbsorbDrags })
        _ = w
    }

    /// The window cannot be told: the outermost view (`.on`) takes the anchor, the nested one never does and joins the window
    /// the anchor found (PICKER-decline §5.1).
    @Test func theNestedAnchorCaseWaitsForTheEnclosingViewsWindow() {
        let outer = makeState(.preferred), inner = makeState(.preferred)
        guard !outer.usesUIKitTouchObserver else { return }
        let w = hosted(nested(outer, inner).ztronScrollPickersAbsorbDrags(), canTell: false)
        #expect(probeAnchors(w) == 1 && probeRecognizers(w).count == 1 && coordinators(w).count == 2)
        #expect(Set(coordinators(w).map { ObjectIdentifier($0.state) }) == [ObjectIdentifier(outer), ObjectIdentifier(inner)])
        _ = w
    }

    /// Two windows that answer one identity (one undo manager): the leaf cannot tell them apart.
    final class SharedIdentityWindow: UIWindow {
        static let manager = UndoManager()
        override var undoManager: UndoManager? { Self.manager }
    }

    /// A view with an observer of its own (here the forced 15-16 shape, D31; D60's UIKit pan uses the same anchor) reports
    /// through it and joins no window, but its anchor tells the tree its window (PICKER-s4 fix round). A SwiftUI-path view
    /// nested in it whose window cannot be told (two windows that answer one identity, or no candidate at all) never anchors:
    /// it joins that window and hears a report. Before the fix round it waited for ever; before S1b it heard the outer view's
    /// reports through the hub.
    @Test(arguments: [true, false]) func aNestedViewJoinsTheWindowOfAnOuterViewWithItsOwnObserver(twoWindows: Bool) {
        let outer: ZTronScrollState? = withOSPath(.forcedFallback) {
            ZTronAvailability.forceUIKitTouchObserver(true)
            defer { ZTronAvailability.forceUIKitTouchObserver(false) }
            let s = ZTronScrollState()
            return s.usesUIKitTouchObserver ? s : nil
        }
        let inner = makeState(.preferred)
        // Release builds cannot force the outer's shape; a real 15-16 runtime gives every view its own D31 observer.
        guard let outer, !inner.usesUIKitTouchObserver else { return }
        let window = SharedIdentityWindow(frame: CGRect(x: 0, y: 0, width: 200, height: 400))
        let other = SharedIdentityWindow(frame: CGRect(x: 0, y: 0, width: 200, height: 400))
        if twoWindows {
            ViewWindowFinder.sceneSource = { [ControlClaimCore.SceneWindows(windows: [window, other])] }
        } else {
            ViewWindowFinder.sceneSource = { nil }
        }
        ZTronRenderCounters.reset()
        let w = host(nested(outer, inner).ztronScrollPickersAbsorbDrags(), in: window)
        pump(0.15)
        #expect(ZTronRenderCounters.value("probe.route.scope") == 1, "twoWindows=\(twoWindows): the nested view waited")
        #expect(ZTronRenderCounters.value("probe.route.anchor") == 0 && ZTronRenderCounters.value("probe.route.none") == 0)
        let own = probeRecognizers(w).filter(\.feedsCore), shared = probeRecognizers(w).filter { !$0.feedsCore }
        #expect(own.count == 1 && own.first?.reportsPickers == true, "the outer view's own observer reports")
        #expect(PickerProbeRouteTests.anchors(in: w).map { $0 is UIKitTouchAnchorView } == [true], "no probe anchor")
        #expect(coordinators(w).map { $0.state === inner } == [true] && shared.count == 1, "\(coordinators(w).count) joined")
        #expect(probeRecognizers(other).isEmpty)
        PickerDeclineTests.report(w, onPicker: true)
        #expect(coordinators(w).first?.sequenceBeganOnPicker == true && coordinators(w).first?.pickersAbsorbDrags == true)
        _ = w
    }

    /// Gap 2: a `ZTronScrollView` in another one's scaling header is enclosed too (before S1b it counted as outermost and, where
    /// the window could not be told, built an anchor of its own inside the outer view). It joins with its leaf, or waits.
    @Test(arguments: [true, false]) func aViewInAScalingHeaderJoinsAndNeverAnchors(canTell: Bool) {
        let outer = makeState(.preferred), inHeader = makeState(.preferred)
        guard !outer.usesUIKitTouchObserver else { return }
        let w = hosted(ZTronScrollView(.vertical, state: outer) { Color.blue.frame(height: 1000) }
            .withScalingHeader(size: .fixed(min: 50, max: 100)) { _ in
                ZTronScrollView(.horizontal, state: inHeader) { Color.red.frame(width: 600, height: 50) }
            }
            .ztronScrollPickersAbsorbDrags(), canTell: canTell)
        let joined = coordinators(w)
        #expect(probeRecognizers(w).count == 1 && joined.count == 2, "canTell=\(canTell): \(joined.count) members")
        #expect(joined.contains { $0.state === inHeader })
        #expect(probeAnchors(w) == (canTell ? 0 : 1), "canTell=\(canTell): only the outer view may anchor")
        _ = w
    }

    @MainActor final class Seen { var scopes: [String: PickerProbeScope?] = [:] }
    struct ScopeReader: View {
        let seen: Seen
        let tag: String
        @Environment(\.ztronPickerProbeScope) private var scope
        var body: some View {
            seen.scopes[tag] = .some(scope)
            return Color.clear.frame(width: 1, height: 1)
        }
    }

    /// The tree's scope reaches the content, the scaling header and a custom refresh view (built while refreshing), the same
    /// object at every depth; nothing outside the tree sees one.
    @Test func theTreesScopeReachesContentHeaderAndRefreshViews() {
        let seen = Seen(), state = ZTronScrollState()
        let w = hosted(VStack(spacing: 0) {
            ScopeReader(seen: seen, tag: "outside")
            ZTronScrollView(.vertical, state: state) {
                VStack(spacing: 0) {
                    ScopeReader(seen: seen, tag: "content")
                    ZTronScrollView(.horizontal, state: ZTronScrollState()) { ScopeReader(seen: seen, tag: "nested") }
                        .frame(height: 20)
                    Color.blue.frame(height: 1000)
                }
            }
            .withScalingHeader(size: .fixed(min: 20, max: 40)) { _ in ScopeReader(seen: seen, tag: "header") }
            .refresher(refreshView: { _ in ScopeReader(seen: seen, tag: "refresh") }) {}
        }, canTell: true)
        state.beginRefreshing()
        pump(0.15)
        let content = seen.scopes["content"] ?? nil
        #expect(seen.scopes["outside"] == .some(nil) && content != nil)
        #expect(seen.scopes["header"] == .some(content) && seen.scopes["nested"] == .some(content))
        #expect(seen.scopes["refresh"] == .some(content), "refresh: \(String(describing: seen.scopes["refresh"]))")
        _ = w
    }

    /// Gap 3: in a process without an app the library's own scene source answers nil, with no `UIApplication` read (it used to
    /// trap there). `.on` takes the anchor at the top of the tree; the unset state once on (`.onNoAnchor`) builds nothing.
    @Test(arguments: [false, true]) func aProcessWithoutAnAppReadsNoApplication(unsetOn: Bool) {
        let outer = makeState(.preferred), inner = makeState(.preferred)
        guard !outer.usesUIKitTouchObserver else { return }
        #expect(!SheetSceneWalk.isApp && !SheetSceneWalk.isAppExtension)
        PickerProbeDefault.override = unsetOn
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 200, height: 400))
        ViewWindowFinder.sceneSource = { SheetSceneWalk.candidateScenes() }   // the library's own source
        let tree = nested(outer, inner)
        let w = unsetOn ? host(tree, in: window) : host(tree.ztronScrollPickersAbsorbDrags(), in: window)
        pump(0.15)
        #expect(probeAnchors(w) == (unsetOn ? 0 : 1) && probeRecognizers(w).count == (unsetOn ? 0 : 1))
        #expect(coordinators(w).count == (unsetOn ? 0 : 2))
        _ = w
    }

    /// Gap 4, an app extension: its windows come from the library's registry. None known: `.on` anchors (and notes the
    /// window), `.onNoAnchor` builds nothing. A known window (`ztronScrollWindowRoot()`, another library anchor): both join
    /// with their leaves, no anchor.
    @Test(arguments: [false, true]) func anAppExtensionFindsItsWindowInTheRegistry(known: Bool) {
        let s = makeState(.preferred)
        guard !s.usesUIKitTouchObserver else { return }
        ViewWindowFinder.sceneSource = { SheetSceneWalk.candidateScenes(inExtension: true, inApp: false) }
        PickerProbeDefault.override = true
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 200, height: 400))
        if known { ZTronWindowRegistry.note(window) }
        let w = host(VStack(spacing: 0) {
            ZTronScrollView(.vertical, state: s) { Color.blue.frame(height: 1000) }.frame(height: 200)
                .ztronScrollPickersAbsorbDrags()
            ZTronScrollView(.vertical, state: ZTronScrollState()) { Color.red.frame(height: 1000) }.frame(height: 200)   // unset
        }, in: window)
        pump(0.15)
        #expect(probeAnchors(w) == (known ? 0 : 1), "known=\(known)")
        #expect(coordinators(w).count == (known ? 2 : 1), "known=\(known): the unset view joins only a known window")
        #expect(ZTronWindowRegistry.windows.contains { $0 === w }, "the anchor noted the window, or it was known")
        _ = w
    }

    /// Gaps 1, 3, 4: the unset state once on never builds a UIKit view, nested or not; where the window is found it joins as
    /// `.on` does.
    @Test(arguments: [false, true]) func onNoAnchorNeverBuildsAUIKitView(canTell: Bool) {
        let outer = makeState(.preferred), inner = makeState(.preferred)
        guard !outer.usesUIKitTouchObserver else { return }
        PickerProbeDefault.override = true
        #expect(PickerProbeDefault.current)
        let w = hosted(nested(outer, inner), canTell: canTell)
        #expect(probeAnchors(w) == 0, "canTell=\(canTell)")
        #expect(probeRecognizers(w).count == (canTell ? 1 : 0) && coordinators(w).count == (canTell ? 2 : 0))
        PickerProbeDefault.override = nil
        #expect(PickerProbeDefault.current == PickerProbeDefault.unsetMeansOn)
        _ = w
    }
}
#endif

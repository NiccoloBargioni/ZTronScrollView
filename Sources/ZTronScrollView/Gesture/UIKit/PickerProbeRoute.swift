#if canImport(UIKit) && os(iOS)
import SwiftUI
import UIKit

// D88's picker probe without a UIKit view in SwiftUI's content (D103 on 17.x, design docs/design/UIKIT-control-claim.md §10.4;
// every 17+ OS since PICKER-s4 S1b, whose E1 read the same wheels, dates and offsets with it as with the anchor on 18.5, 26.5
// and 27.0). The probe needs its window only: it reports every sequence's first touch-down in the window and reads no
// viewport. So a pure SwiftUI leaf finds the window by SwiftUI's `undoManager` (W1, §10.2) and the view joins that window's
// one recognizer (`PickerProbeRegistry`): no frame and nothing per frame. When the window cannot be told without a UIKit view,
// `PickerProbeMode.fallback(enclosed:)` decides (design docs/design/PICKER-default-on.md §4): the anchor once at the top of a
// tree under an explicit `true`, the window the tree found inside another ZTron view (`PickerProbeScope`), else no probe.

/// The probe's route: the leaf's identity, the window placement, the view's membership of its window's recognizer. The route is
/// the member and passes each report on to its view (PICKER-s4 fix round): two routes of one view live at once while the host's
/// `.id(probe)` switches, and the stale one's leave must take its own membership only.
@MainActor final class PickerProbeRoute: ObservableObject, PickerProbeSink {
    /// Set once, when the window cannot be told and the fallback is the anchor: the host then shows it.
    @Published private(set) var usesAnchor = false
    let finder = ViewWindowFinder()
    /// The view's coordinator: it hears every report the route hears.
    let member: PanCoordinator
    let mode: PickerProbeMode
    /// The tree's scope when another ZTron view encloses this one, else nil.
    let enclosing: PickerProbeScope?
    /// Where this view tells its tree the window it joined: the enclosing scope, or its own at the top of the tree.
    let scope: PickerProbeScope
    /// The window whose recognizer this view hears.
    private(set) weak var window: UIWindow?
    private var appeared = false
    private var checkPending = false

    init(member: PanCoordinator, mode: PickerProbeMode, enclosing: PickerProbeScope?) {
        self.member = member
        self.mode = mode
        self.enclosing = enclosing
        scope = enclosing ?? member.pickerProbeScope
        finder.onRecheck = { [weak self] in self?.scheduleCheck() }
    }

    func appear(identity: UndoManager?) {
        finder.identity = identity
        appeared = true
        scheduleCheck()
    }

    /// The leaf went away. Once the host shows the anchor, the anchor's window decides the membership.
    func disappear() {
        appeared = false
        enclosing?.stopWaiting(self)
        if !usesAnchor { leave() }
    }

    /// The leaf's `undoManager` changed: a sheet's root content gets it one update late, and a view moved to another window
    /// reads that window's. Placed or not, the view checks again: a new window moves its membership.
    func noteIdentity(_ identity: UndoManager?) {
        finder.identity = identity
        if appeared { scheduleCheck() }
    }

    /// Out of SwiftUI's update, as the claim's route.
    private func scheduleCheck() {
        guard !checkPending else { return }
        checkPending = true
        RunLoop.main.perform(inModes: [.common]) { [weak self] in MainActor.assumeIsolated { self?.check() } }
    }

    /// One window: the view joins it. The window cannot be told: the fallback. No candidate yet, or an identity still
    /// pending: wait for the next appearance or identity report, or for the finder's recheck (a scene's activation, the end
    /// of the identity wait). DEBUG `-ZTronClaimRoute anchor` skips the search (the A/B rows' anchor).
    func check() {
        checkPending = false
        guard appeared, !usesAnchor else { return }
        let placement: ControlClaimCore.Placement<UIWindow> = PickerProbeRoutePolicy.forcesAnchor
            ? .anchor : ControlClaimCore.probePlacement(finder.placement())
        switch placement {
        case .wait: count("probe.route.wait")
        case .anchor: fallBack()
        case let .windows(windows): place(windows[0])
        }
    }

    /// The anchor's window (`didMoveToWindow`): the view joins it, or leaves when the anchor left its window.
    func anchorMoved(to window: UIWindow?) {
        guard let window else { return leave() }
        place(window)
    }

    private func fallBack() {
        switch mode.fallback(enclosed: enclosing != nil) {
        case .enclosingWindow:
            enclosing?.wait(self) { [weak self] (window: UIWindow) in self?.place(window) }
            count("probe.route.scope")
        case .anchor:
            leave()
            usesAnchor = true
            count("probe.route.anchor")
        case .none:
            leave()
            count("probe.route.none")
        }
    }

    /// The window's recognizer: a sequence began. A view whose two routes are both members hears it twice, harmless at a
    /// touch-down (`touchSequenceBegan` sets the sequence's flags).
    func touchSequenceBegan(onPicker: Bool) { member.touchSequenceBegan(onPicker: onPicker) }

    private func place(_ window: UIWindow) {
        guard window !== self.window else { return }
        self.window = window
        PickerProbeRegistry.join(self, window)
        scope.publish(window)
        count("probe.route.window")
    }

    private func leave() {
        window = nil
        PickerProbeRegistry.leave(self)
    }

    private func count(_ key: String) {
        #if DEBUG
        ZTronRenderCounters.increment(key)
        #endif
    }
}

/// The probe route's leaf: pure SwiftUI, it reads SwiftUI's `undoManager` only.
struct PickerProbeLeaf: View {
    /// Owned by `PickerProbeHost`; the leaf never observes it.
    let route: PickerProbeRoute
    @Environment(\.undoManager) private var undoManager

    var body: some View {
        Color.clear
            .onAppear { route.appear(identity: undoManager) }
            .onDisappear { route.disappear() }
            .onChangeCompat(of: ViewWindowIdentity(undoManager)) { route.noteIdentity($0.manager) }
    }
}

/// The probe's anchor: zero-size and non-interactive, it learns its window and owns no recognizer (the view joins its
/// window's, `PickerProbeRegistry`). Library anchors note their window for app extensions (`ZTronWindowRegistry`). It holds its
/// route (the window's member): leaving the window tells the route even when the host's storage went first.
final class PickerProbeAnchorView: UIView {
    var route: PickerProbeRoute?

    override func didMoveToWindow() {
        super.didMoveToWindow()
        route?.anchorMoved(to: window)
        ZTronWindowRegistry.note(window)
    }
}

struct PickerProbeAnchor: UIViewRepresentable {
    /// A class reference: stable across body evaluations.
    let route: PickerProbeRoute

    func makeUIView(context: Context) -> PickerProbeAnchorView {
        let view = PickerProbeAnchorView()
        view.isUserInteractionEnabled = false
        view.route = route
        return view
    }

    func updateUIView(_ view: PickerProbeAnchorView, context: Context) {}
}

/// 17+: the probe's leaf until the window is placed, or the anchor once when the fallback is the anchor. The switch runs this
/// host's body, never the content's.
struct PickerProbeHost: View {
    @StateObject private var route: PickerProbeRoute

    init(coordinator: PanCoordinator, mode: PickerProbeMode, enclosing: PickerProbeScope?) {
        _route = StateObject(wrappedValue: PickerProbeRoute(member: coordinator, mode: mode, enclosing: enclosing))
    }

    var body: some View {
        if route.usesAnchor {
            PickerProbeAnchor(route: route).frame(width: 0, height: 0)
        } else {
            PickerProbeLeaf(route: route)
        }
    }
}

/// The probe's route per process: the leaf on every 17+ OS (PICKER-s4 S1b). DEBUG `-ZTronClaimRoute anchor`, and the unit
/// tests' `ControlClaimRoutePolicy.override = .anchor`, skip the window search and take the fallback (the A/B rows' anchor).
enum PickerProbeRoutePolicy {
    @MainActor static var forcesAnchor: Bool { (ControlClaimRoutePolicy.override ?? forced) == .anchor }
    static let forced: ControlClaimCore.Route? = {
        #if DEBUG
        return ControlClaimRoutePolicy.forcedRoute(arguments: ProcessInfo.processInfo.arguments)
        #else
        return nil
        #endif
    }()
}
#endif

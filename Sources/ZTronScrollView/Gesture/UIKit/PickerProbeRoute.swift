#if canImport(UIKit) && os(iOS)
import SwiftUI
import UIKit

// D88's picker probe without a UIKit view in SwiftUI's content on iOS 17.x (D103; design docs/design/UIKIT-control-claim.md
// §10.4). The probe's anchor is a platform view in the outermost view's background, so in a `TabView(.page)` page in a sheet
// it makes the 17.x sheet large-only, as the claim's anchor did (§9). The probe needs its window only: it reports every
// sequence's first touch-down in the window and reads no viewport. So a pure SwiftUI leaf finds the window by SwiftUI's
// `undoManager` (W1, §10.2) and the probe recognizer goes there: no frame and nothing per frame. When the window cannot be
// told, the host switches to the anchor once.

/// The probe's route: the leaf's identity, the window placement, the recognizer.
@MainActor final class PickerProbeRoute: ObservableObject {
    /// Set once, when the window cannot be told: the host then shows the anchor.
    @Published private(set) var usesAnchor = false
    let recognizer: UIKitTouchObserverRecognizer
    let finder = ViewWindowFinder()
    private var appeared = false
    private var checkPending = false

    init(coordinator: PanCoordinator, catchState: CatchObserverState) {
        recognizer = UIKitTouchObserverRecognizer(anchor: nil, coordinator: coordinator, catchState: catchState,
                                                  feedsCore: false, reportsPickers: true)
        finder.onRecheck = { [weak self] in self?.scheduleCheck() }
    }

    func appear(identity: UndoManager?) {
        finder.identity = identity
        appeared = true
        scheduleCheck()
    }

    func disappear() {
        appeared = false
        recognizer.install(on: nil)
    }

    /// The leaf's `undoManager` changed (a sheet's root content gets it one update late).
    func noteIdentity(_ identity: UndoManager?) {
        finder.identity = identity
        if appeared, recognizer.view == nil { scheduleCheck() }
    }

    /// Out of SwiftUI's update, as the claim's route.
    private func scheduleCheck() {
        guard !checkPending else { return }
        checkPending = true
        RunLoop.main.perform(inModes: [.common]) { [weak self] in MainActor.assumeIsolated { self?.check() } }
    }

    /// One window: the recognizer goes there. The window cannot be told: the anchor. No candidate yet, or an identity still
    /// pending: wait for the next appearance or identity report, or for the finder's recheck (a scene's activation, the end
    /// of the identity wait).
    func check() {
        checkPending = false
        guard appeared, !usesAnchor, recognizer.view == nil else { return }
        switch ControlClaimCore.probePlacement(finder.placement()) {
        case .wait:
            #if DEBUG
            ZTronRenderCounters.increment("probe.route.wait")
            #endif
        case .anchor:
            usesAnchor = true
            #if DEBUG
            ZTronRenderCounters.increment("probe.route.anchor")
            #endif
        case let .windows(windows):
            recognizer.install(on: windows[0])
            #if DEBUG
            ZTronRenderCounters.increment("probe.route.window")
            #endif
        }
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

/// 17.x: the probe's leaf until the window is placed, or the anchor once when it cannot be. The switch runs this host's body,
/// never the content's.
struct PickerProbeHost: View {
    let coordinator: PanCoordinator
    let catchState: CatchObserverState
    @StateObject private var route: PickerProbeRoute

    init(coordinator: PanCoordinator, catchState: CatchObserverState) {
        self.coordinator = coordinator
        self.catchState = catchState
        _route = StateObject(wrappedValue: PickerProbeRoute(coordinator: coordinator, catchState: catchState))
    }

    var body: some View {
        if route.usesAnchor {
            UIKitTouchObserverAnchor(coordinator: coordinator, catchState: catchState, feedsCore: false, reportsPickers: true)
                .frame(width: 0, height: 0)
        } else {
            PickerProbeLeaf(route: route)
        }
    }
}
#endif

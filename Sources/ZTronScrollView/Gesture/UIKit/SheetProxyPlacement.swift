#if canImport(UIKit) && os(iOS)
import UIKit

// D87's proxy placement (design docs/design/SHEET-parity.md §5 item 3, build plan §14.2 step 5). It extends route A's leaf and
// check (`ControlClaimRoute`, D102 / D103): the one scene walk of each hop serves the control claim and the proxy, and the
// leaf's stored frame is the viewport. After the walk attributes the view to a sheet, the placement hit-tests the sheet's root
// view at the viewport's centre, walks up to the deepest view that holds the viewport (`ControlClaimRoute.tip`), inserts the
// proxy there at index 0 with interaction off, and moves the proxy's pan to the sheet's root view, where its viewport filter
// (`SheetTouchGate`) keeps it to touches that start in the proxy. Every UIKit action runs one main-queue hop out of SwiftUI's
// update (the route's hop); nothing here is called from a body. Public UIKit only. The route builds a placement only while
// `SheetProxyGate.isLive`, so with the gate off nothing is created and nothing changes.

@MainActor
final class SheetProxyPlacement {
    /// The proxy's shell while the view is attributed to a sheet; nil otherwise.
    private(set) var shell: SheetProxyShell?
    /// The attribution the proxy was placed under (`.sheet`); `.unresolved` while none is placed.
    private(set) var attribution = SheetAttribution.unresolved
    /// The view the proxy sits in (the deepest view that held the viewport at the last placement).
    private(set) weak var host: UIView?

    /// The viewport's frame in window space: the leaf's last report.
    var viewport: () -> CGRect = { .zero }
    /// A fresh attribution (a scene walk now), read at a touch-down; nil when none resolves.
    var resolve: () -> SheetAttribution? = { nil }
    /// A touch-down found the placement stale: a hop checks again.
    var onStale: () -> Void = {}
    /// The mark source the proxy's pan asks for: the owner's (`SheetProxyBinding.markSource`), latched once per view.
    var markSource = SheetMarkSource.current
    /// Called with the shell when one is built and with nil when it is dropped (the owner wires its entries to the shell, step 6).
    var onChange: ((SheetProxyShell?) -> Void)?
    /// What the path selector may read after each hop (S3 step 6, `ZTronDragPathState.setSheetAttribution`): `.sheet` only while the
    /// proxy is placed, so a view never turns SwiftUI's pan off without a proxy to take the drag; a sheet whose proxy could not be
    /// placed reads `.unresolved`, any other outcome as the walk found it.
    var onOutcome: ((SheetAttribution.Outcome) -> Void)?

    var isPlaced: Bool { shell != nil }

    /// The hop's result. A sheet that is not being dismissed, whose root view holds the viewport: place the proxy (build it, or
    /// move it to the new host); anything else (`.dismissing`, `.outside`, `.unresolved`, nothing resolved, or no host found)
    /// drops it. Idempotent: the same sheet and host change nothing.
    func update(_ new: SheetAttribution?) {
        let frame = viewport()
        guard let new, new.outcome == .sheet, let node = new.node,
              let sheetView = (node as? UIViewController)?.viewIfLoaded,
              let hit = SheetSceneWalk.hitView(of: node, at: CGPoint(x: frame.midX, y: frame.midY)),
              let tip = ControlClaimRoute.tip(above: hit, frame: frame) else {
            drop()
            onOutcome?(Self.publishedOutcome(of: new, placed: false))
            return
        }
        let host = Self.insertionView(for: tip, sheetView: sheetView)
        let shell = self.shell ?? build()
        let proxy = shell.view
        shell.sheetNode = node
        if proxy.superview !== host {
            host.insertSubview(proxy, at: 0)
            #if DEBUG
            ZTronRenderCounters.increment("uikit.sheet.place.moved")
            #endif
        }
        if proxy.panGestureRecognizer.view !== sheetView { proxy.movePan(to: sheetView) }
        self.host = host
        attribution = new
        refreshFrame()
        onOutcome?(Self.publishedOutcome(of: new, placed: true))
    }

    /// The view the proxy is inserted into. A hosting view is not ours to add subviews to: UIKit logs "Adding ... as a subview of
    /// UIHostingController.view is not supported and may result in a broken view hierarchy" (27.0 gate on, 112 times in the step 6
    /// run), and the hosting view manages its own subviews. That is the sheet's root view, the root view of a nested hosting controller
    /// (a pushed screen) and the hosting view of a pager page (`TabView(.page)` hosts its pages without a controller). Public UIKit
    /// cannot name the class, but all of them share one fact: the view's responder parent (`next`) is not a view. An ordinary view's
    /// is its superview; a controller's root view has the controller; SwiftUI's hosting view has a key-press responder (27.0: between
    /// the view and its controller). The proxy is clear and never hit-tested, so it goes one level up, in that view's superview (the
    /// sheet container's, above the hosting view in a common superview, as the warning itself advises), which holds the viewport
    /// too; its frame is read in that view's coordinates (`refreshFrame`). A view with no superview, or directly in a window, stays
    /// the host.
    static func insertionView(for tip: UIView, sheetView: UIView) -> UIView {
        guard tip === sheetView || hasNonViewParent(tip), let parent = tip.superview, !(parent is UIWindow) else { return tip }
        return parent
    }

    /// `view.next` is a responder that is not a view (a view controller, SwiftUI's key-press responder): the view is the root of
    /// something that manages it. Public `UIResponder.next` only; false for a view with no responder parent.
    static func hasNonViewParent(_ view: UIView) -> Bool {
        guard let next = view.next else { return false }
        return !(next is UIView)
    }

    /// The outcome the path selector reads (see `onOutcome`).
    static func publishedOutcome(of attribution: SheetAttribution?, placed: Bool) -> SheetAttribution.Outcome {
        if placed { return .sheet }
        guard let outcome = attribution?.outcome, outcome != .sheet else { return .unresolved }
        return outcome
    }

    /// The proxy's frame on the viewport, in its host's coordinates (the size is the idle sync's too: the viewport).
    func refreshFrame() {
        guard let proxy = shell?.view, let host = proxy.superview else { return }
        let frame = host.convert(viewport(), from: nil)
        if proxy.frame != frame {
            proxy.frame = frame
            shell?.invalidateGeometryCache()
        }
    }

    /// The proxy and its pan out of the sheet's views, and the shell gone. Nothing of ours stays.
    func drop() {
        guard let shell else { return }
        shell.teardown()
        self.shell = nil
        host = nil
        attribution = .unresolved
        #if DEBUG
        ZTronRenderCounters.increment("uikit.sheet.place.dropped")
        #endif
        onChange?(nil)
    }

    /// The view disappeared: the proxy is dropped and the path selector reads nothing resolved.
    func disappear() {
        drop()
        onOutcome?(.unresolved)
    }

    private func build() -> SheetProxyShell {
        let shell = SheetProxyShell()
        shell.view.isUserInteractionEnabled = false
        shell.view.reattribute = { [weak self] in self?.revalidate() ?? false }
        // The mark source: from 18 the viewport's mark recognizer (`SheetTouchMark`) gives the pan its per-touch confirmation; ≤ 17 has none.
        shell.view.markSource = markSource
        shell.view.beforeFirstTouch = { [weak self] in self?.refreshFrame() }
        self.shell = shell
        #if DEBUG
        ZTronRenderCounters.increment("uikit.sheet.made")
        #endif
        onChange?(shell)
        return shell
    }

    /// The pan's re-attribution at a touch-down (§5 item 1): a fresh scene walk (the event loop, not a SwiftUI update). A host
    /// that left its window, or an attribution that changed (`SheetDetector.needsRebuild`: dismissing, no longer a sheet, another
    /// sheet) declines the drag and asks for a hop that places or drops the proxy.
    private func revalidate() -> Bool {
        let stale = host?.window == nil || SheetDetector.needsRebuild(from: attribution, to: resolve() ?? .unresolved)
        if stale {
            #if DEBUG
            ZTronRenderCounters.increment("uikit.sheet.place.stale")
            #endif
            onStale()
        }
        return !stale
    }
}

extension SheetSceneWalk {
    /// `SheetPathInput.sceneSource` (§14.2 step 5): what the scene walk reads windows from. `candidateScenes` is nil exactly in
    /// an app extension that has seen no window, and then the hit route is unavailable (the view keeps today's path).
    static func sceneSource(inExtension: Bool = isAppExtension,
                            scenes: @MainActor () -> [ControlClaimCore.SceneWindows<UIWindow>]? = ViewWindowFinder.sceneSource) -> SheetSceneSource {
        SheetSceneSource.choose(isAppExtension: inExtension, hasObservedKeyWindow: inExtension && scenes() != nil)
    }
}
#endif

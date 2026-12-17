#if canImport(UIKit) && os(iOS)
import UIKit

// The UIKit side of D89's attribution (design docs/design/SHEET-parity.md §5 item 1, D91's window source), used by the control
// claim's route A in sheets (design docs/design/UIKIT-control-claim.md §9.3, D102; the view's own window, §10, D103) and meant
// for D87's proxy shell (S3). Public UIKit only: no class-name checks, no private API. The decisions are `SheetDetector`'s and
// `ControlClaimCore`'s (pure, `SheetDetectorTests`, `ControlClaimCoreTests`).

/// A view controller as `SheetDetector` reads it.
extension UIViewController: SheetPresentationNode {
    var sheetNodePresented: (any SheetPresentationNode)? { presentedViewController }
    var sheetNodeParent: (any SheetPresentationNode)? { parent }
    /// `presentationController` is read only for a presented controller: before a presentation UIKit would create one.
    var sheetNodePresentation: SheetPresentationKind {
        guard presentingViewController != nil else { return .notPresented }
        let controller = presentationController
        return SheetPresentationKind(sheet: controller is UISheetPresentationController,
                                     popover: controller is UIPopoverPresentationController,
                                     compactWidth: viewIfLoaded?.window?.traitCollection.horizontalSizeClass == .compact)
    }
    var sheetNodeIsBeingDismissed: Bool { isBeingDismissed }
    var sheetNodeIsBeingPresented: Bool { isBeingPresented }
    /// The push gate's question, from the sheet's public detents (`SheetSceneWalk.canExpand`). A controller that is not presented
    /// as a sheet, or an adapted popover whose sheet UIKit does not answer, cannot.
    var sheetNodeCanExpand: Bool {
        guard presentingViewController != nil, let sheet = SheetSceneWalk.sheet(of: presentationController) else { return false }
        return SheetSceneWalk.canExpand(sheet, supportsDetentIdentifiers: true)
    }
}

@MainActor
enum SheetSceneWalk {
    /// The view's candidate windows (design docs/design/UIKIT-control-claim.md §10.2, §10.3): in an app, each foreground window
    /// scene's; in an app extension, the windows the library has seen (`ZTronWindowRegistry`), or nil when it has seen none. In
    /// any other process (a test bundle without a host app, a command-line host) nil, as an extension that has seen no window:
    /// `UIApplication.shared` is read only where the main bundle is an `.app` (PICKER-s4 S1, gap 3 of PICKER-default-on.md §3).
    static func candidateScenes(inExtension: Bool = isAppExtension,
                                inApp: Bool = isApp) -> [ControlClaimCore.SceneWindows<UIWindow>]? {
        if inExtension {
            let known = ZTronWindowRegistry.windows
            return known.isEmpty ? nil : [ControlClaimCore.SceneWindows(windows: known)]
        }
        return inApp ? foregroundScenes() : nil
    }

    /// An app extension's main bundle is an `.appex`: no `UIApplication.shared` there. Per process.
    static let isAppExtension = SheetSceneSource.isAppExtension(bundleURL: Bundle.main.bundleURL)
    /// An app's main bundle is an `.app`: the only process where `UIApplication.shared` is read. Per process.
    static let isApp = SheetSceneSource.isApp(bundleURL: Bundle.main.bundleURL)

    /// D91's app source: each window scene in the foreground (active or inactive), in `connectedScenes`' order, its windows key
    /// window first; `interactive` from its session's role. Called in an app only (`candidateScenes`).
    static func foregroundScenes() -> [ControlClaimCore.SceneWindows<UIWindow>] {
        let foreground: [UIScene.ActivationState] = [.foregroundActive, .foregroundInactive]
        return UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            .filter { foreground.contains($0.activationState) }
            .map { ControlClaimCore.SceneWindows(windows: ControlClaimCore.keyFirst($0.windows, isKey: \.isKeyWindow),
                                                interactive: $0.session.role == .windowApplication) }
    }

    /// W1 (§10.2): the window's own undo manager, or one a controller of its presentation chain answers, is the view's
    /// SwiftUI `undoManager`. Public `undoManager`, `rootViewController` and `presentedViewController` reads only.
    static func answers(_ window: UIWindow, identity: AnyObject) -> Bool {
        if window.undoManager === identity { return true }
        guard let root = window.rootViewController else { return false }
        return SheetDetector.presentationChain(from: root).contains { ($0 as? UIViewController)?.undoManager === identity }
    }

    /// D89's attribution of a window point (the viewport's centre, in SwiftUI's `.global` space): each window's presentation
    /// chain top down, the first controller whose root view hit-tests the point decides. Called one run-loop hop out of
    /// SwiftUI's update (27.0 aborts on a hosting-view hit test inside it).
    static func attribute(windowPoint point: CGPoint, windows: [UIWindow]) -> SheetAttribution {
        SheetDetector.attribute(roots: windows.compactMap(\.rootViewController)) { hitTests($0, at: point) }
    }

    /// A presentation's sheet controller: its own, or the one an adapted popover answers (public `adaptiveSheetPresentationController`).
    static func sheet(of presentation: UIPresentationController?) -> UISheetPresentationController? {
        (presentation as? UISheetPresentationController) ?? (presentation as? UIPopoverPresentationController)?.adaptiveSheetPresentationController
    }

    /// D94's `sheetCanExpand`: `SheetExpansion` over the sheet's detents, selection and `prefersScrollingExpandsWhenScrolledToEdge`.
    /// Detent identifiers are 16+ (iOS 15 reads none, so the sheet counts as the largest); `supportsDetentIdentifiers` is the
    /// caller's, so both branches run on every lane.
    static func canExpand(_ sheet: UISheetPresentationController, supportsDetentIdentifiers: Bool) -> Bool {
        var detents: [SheetDetentInfo] = []
        if supportsDetentIdentifiers, #available(iOS 16, *) {
            detents = sheet.detents.map { SheetDetentInfo(id: $0.identifier.rawValue) }
        }
        return SheetExpansion.canExpand(prefersExpands: sheet.prefersScrollingExpandsWhenScrolledToEdge, detents: detents,
                                        selectedID: sheet.selectedDetentIdentifier?.rawValue)
    }

    /// The node's root view hit-tests the point into one of its descendants.
    static func hitTests(_ node: any SheetPresentationNode, at point: CGPoint) -> Bool {
        hitView(of: node, at: point) != nil
    }

    /// The descendant of the node's root view that the window point hits (the proxy's placement starts its walk there), or nil.
    static func hitView(of node: any SheetPresentationNode, at point: CGPoint) -> UIView? {
        guard let view = (node as? UIViewController)?.viewIfLoaded, let window = view.window else { return nil }
        return view.hitTest(view.convert(point, from: window), with: nil)
    }
}

/// §10.3 (E1, E3): the windows the library has seen: an app extension's window source, where no extension-safe API lists
/// windows. `ztronScrollWindowRoot()`'s anchor and the library's own anchors (the claim's, D31's and D88's) note theirs.
@MainActor
enum ZTronWindowRegistry {
    private final class Entry {
        weak var window: UIWindow?
        init(_ window: UIWindow) { self.window = window }
    }
    private static var entries: [Entry] = []

    /// Idempotent; windows that went away are dropped here.
    static func note(_ window: UIWindow?) {
        entries.removeAll { $0.window == nil }
        guard let window, !entries.contains(where: { $0.window === window }) else { return }
        entries.append(Entry(window))
    }

    /// The live windows that are not hidden, key window first.
    static var windows: [UIWindow] {
        ControlClaimCore.keyFirst(entries.compactMap(\.window).filter { !$0.isHidden }, isKey: \.isKeyWindow)
    }

    /// The unit tests' clean slate.
    static func reset() { entries = [] }
}
#endif

import Foundation

// Pure core of the sheet detector (D87, D89; design docs/design/SHEET-parity.md §4 "Scope rule", §5 item 1). No UIKit and
// no `#if`: it compiles everywhere and `SheetDetectorTests` covers it 100 %. The shell (S3) adapts each view controller to
// `SheetPresentationNode`, runs the hit tests behind `contains` and calls these functions one main-queue hop after the
// viewport's frame report, never inside SwiftUI's update (27.0 aborts on a hosting-view hit test there, §9).

/// How a view controller is presented, from public UIKit only (§9: no class-name checks).
enum SheetPresentationKind: Equatable, Sendable {
    /// Not presented: a window's root controller, or a child whose container is not presented either.
    case notPresented
    /// `presentationController` is a `UISheetPresentationController`: SwiftUI's `.sheet`, `.pageSheet`, `.formSheet`.
    case sheet
    /// A popover. `adaptsToSheet` while its `adaptiveSheetPresentationController` is in effect (a compact width).
    case popover(adaptsToSheet: Bool)
    /// Everything else: `.fullScreen`, `.overFullScreen`, a cover, a custom presentation.
    case other

    /// The proxy path applies (§4): a sheet, or an adapted popover while the adaptation is in effect.
    var isSheet: Bool {
        switch self {
        case .sheet: return true
        case let .popover(adaptsToSheet): return adaptsToSheet
        case .notPresented, .other: return false
        }
    }

    /// A presented controller, from its public `presentationController` (the shell's adapter, `SheetSceneWalk.swift`): a
    /// `UISheetPresentationController` → sheet; a `UIPopoverPresentationController` → popover, adapted to a sheet while its
    /// window is horizontally compact (UIKit's default adaptation; a popover an app keeps in a compact width reads as adapted,
    /// which only routes it as a sheet); anything else → other.
    init(sheet: Bool, popover: Bool, compactWidth: Bool) {
        if sheet {
            self = .sheet
        } else if popover {
            self = .popover(adaptsToSheet: compactWidth)
        } else {
            self = .other
        }
    }
}

/// What the shell's adapter exposes of one view controller. A node must be the presented root (the controller passed to
/// `present(_:animated:)`, whose `presentationController` is the sheet), never a child of it: `sheetNodeCanExpand` and
/// `sheetNodePresentation` read the node's own presentation. The names avoid UIKit's own (`parent`,
/// `presentedViewController`, `isBeingDismissed`), so `UIViewController` can conform in an extension.
@MainActor
protocol SheetPresentationNode: AnyObject {
    /// The controller this one presents (`presentedViewController` when this controller is its presenter).
    var sheetNodePresented: (any SheetPresentationNode)? { get }
    /// The containing controller (`parent`): a navigation or tab controller, a SwiftUI host's own container.
    var sheetNodeParent: (any SheetPresentationNode)? { get }
    var sheetNodePresentation: SheetPresentationKind { get }
    /// `isBeingDismissed`, interactive dismissals included while they run.
    var sheetNodeIsBeingDismissed: Bool { get }
    /// `isBeingPresented`: the presentation has started and not ended. Its views may not take hit tests yet (D116).
    var sheetNodeIsBeingPresented: Bool { get }
    /// The sheet can still expand when scrolling reaches its edge (`SheetExpansion.canExpand`, the push gate's question):
    /// false for a controller that is not a sheet.
    var sheetNodeCanExpand: Bool { get }
}

/// Where a view belongs. A view takes the proxy path only when `outcome == .sheet`.
@MainActor
struct SheetAttribution {
    enum Outcome: Equatable, Sendable {
        /// In a sheet that is not being dismissed: `node` is the sheet's presented controller.
        case sheet
        /// In a presentation that is no sheet (a cover, a real popover) or in a window's root content.
        case outside
        /// In a presentation that is being dismissed, or presented above one: no proxy, and an existing one is dropped.
        case dismissing
        /// No presentation claimed the viewport (no window yet, or the hit test found nothing). Re-run at the next
        /// appearance; until then the view keeps today's path.
        case unresolved
    }

    var outcome: Outcome
    /// The containing presented controller (`.sheet`, `.outside`, `.dismissing`), or the root for root content.
    var node: (any SheetPresentationNode)?
    /// `.outside` only: a presenter below `node` in its chain is a sheet (a cover or a popover presented from a sheet). The
    /// control claim keeps route A there (design docs/design/UIKIT-control-claim.md §10.1); S3's proxy reads `outcome` alone.
    var sheetBelow = false
    /// `.outside` or `.unresolved` only: a controller presented above the one that claimed the viewport (above any, when none did)
    /// is still being presented. Its views may not take hit tests yet (18.x: a sheet laid out at the large size and then at its
    /// detent refuses them for 50-100 ms), so the verdict is provisional until that presentation ends (D116, item 99).
    var pendingPresentation: (any SheetPresentationNode)?

    static let unresolved = SheetAttribution(outcome: .unresolved, node: nil)
}

/// The window source of the scene walk (§5 item 1). `UIApplication.shared` is unavailable in app extensions.
enum SheetSceneSource: Equatable, Sendable {
    /// In an app: the key window first, then the other windows of `UIApplication.shared.connectedScenes`'
    /// foreground window scenes.
    case connectedScenes
    /// In an app extension: the last window `UIWindow.didBecomeKeyNotification` reported (extension-safe).
    case observedKeyWindow
    /// An extension that has not seen a key window yet: the path is unavailable and the view keeps today's path.
    case unavailable

    static func choose(isAppExtension: Bool, hasObservedKeyWindow: Bool) -> SheetSceneSource {
        guard isAppExtension else { return .connectedScenes }
        return hasObservedKeyWindow ? .observedKeyWindow : .unavailable
    }

    /// An app extension's main bundle is an `.appex` (Foundation only, safe everywhere).
    static func isAppExtension(bundleURL: URL) -> Bool {
        bundleURL.pathExtension.lowercased() == "appex"
    }

    /// An app's main bundle is an `.app`; a test bundle's process without a host app, or a command-line host, has none.
    static func isApp(bundleURL: URL) -> Bool {
        bundleURL.pathExtension.lowercased() == "app"
    }
}

@MainActor
enum SheetDetector {
    /// A presentation chain deeper than this is treated as a cycle and cut (a misbehaving adapter, never UIKit).
    static let maximumDepth = 64

    /// The hit route's attribution (§5 item 1). `roots` are the windows' root controllers, frontmost window first.
    /// `contains(node)` is the shell's hit test: the node's root view hit-tests the viewport's centre into one of its
    /// descendants. Each window's presentation chain is walked top-down; the first node that contains the viewport
    /// decides:
    /// - it, or a presenter below it, is being dismissed → `.dismissing`;
    /// - it is a sheet → `.sheet`;
    /// - otherwise → `.outside` (a cover or a popover above a sheet claims the viewport before the sheet does), with
    ///   `sheetBelow` when a presenter below it is a sheet.
    /// No node contains it → `.unresolved`. A wrong `.sheet` (a root view under a sheet that overlaps it) is harmless:
    /// the proxy's pan begins only after a touch-down mark from its own viewport (§5 item 9).
    /// An `.outside` with a controller above `node` still being presented, or an `.unresolved` while any walked controller is,
    /// names the topmost such controller (`pendingPresentation`, D116): the verdict may change when its views take hit tests.
    static func attribute(roots: [any SheetPresentationNode],
                          contains: (any SheetPresentationNode) -> Bool) -> SheetAttribution {
        var inFlight: (any SheetPresentationNode)?
        for root in roots {
            let chain = presentationChain(from: root)
            for (index, node) in chain.enumerated().reversed() where contains(node) {
                if chain[...index].contains(where: { $0.sheetNodeIsBeingDismissed }) {
                    return SheetAttribution(outcome: .dismissing, node: node)
                }
                if node.sheetNodePresentation.isSheet { return SheetAttribution(outcome: .sheet, node: node) }
                return SheetAttribution(outcome: .outside, node: node,
                                        sheetBelow: chain[..<index].contains { $0.sheetNodePresentation.isSheet },
                                        pendingPresentation: chain[(index + 1)...].last { $0.sheetNodeIsBeingPresented })
            }
            inFlight = inFlight ?? chain.last { $0.sheetNodeIsBeingPresented }
        }
        var unresolved = SheetAttribution.unresolved
        unresolved.pendingPresentation = inFlight
        return unresolved
    }

    /// The representable route's attribution (§5 item 3's 18+ fallback, SHEET-s4's scope rule): the view's own
    /// controller, walked up through its containers to the controller that is presented (or to the root).
    static func attribute(viewControllerChainFrom node: any SheetPresentationNode) -> SheetAttribution {
        var top = node
        var depth = 0
        while let parent = top.sheetNodeParent, depth < maximumDepth {
            top = parent
            depth += 1
        }
        if top.sheetNodeIsBeingDismissed { return SheetAttribution(outcome: .dismissing, node: top) }
        return SheetAttribution(outcome: top.sheetNodePresentation.isSheet ? .sheet : .outside, node: top)
    }

    /// `root`, then what it presents, then what that presents, … A node that repeats ends the chain.
    static func presentationChain(from root: any SheetPresentationNode) -> [any SheetPresentationNode] {
        var chain: [any SheetPresentationNode] = [root]
        var seen: Set<ObjectIdentifier> = [ObjectIdentifier(root)]
        var current = root
        while let next = current.sheetNodePresented, seen.insert(ObjectIdentifier(next)).inserted, chain.count < maximumDepth {
            chain.append(next)
            current = next
        }
        return chain
    }

    /// Re-attribution (§5 item 1): at each appearance, at each touch-down (the proxy's `gestureRecognizerShouldBegin`),
    /// when the attributed sheet starts its dismissal and when the host leaves the window. A view whose attribution
    /// changes drops its proxy (`old` was `.sheet`) or builds one (`new` is `.sheet`); same node, same outcome: nothing.
    static func needsRebuild(from old: SheetAttribution, to new: SheetAttribution) -> Bool {
        guard old.outcome == new.outcome else { return old.outcome == .sheet || new.outcome == .sheet }
        guard new.outcome == .sheet else { return false }
        return old.node !== new.node
    }
}

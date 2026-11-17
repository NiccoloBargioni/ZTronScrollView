#if canImport(UIKit) && os(iOS)
import UIKit

// The UIKit side of D89's attribution (design docs/design/SHEET-parity.md §5 item 1, D91's window source), used by the control
// claim's route A in sheets (design docs/design/UIKIT-control-claim.md §9.3, D102) and meant for D87's proxy shell (S3). Public
// UIKit only: no class-name checks, no private API. The decision itself is `SheetDetector`'s (pure, `SheetDetectorTests`).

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
}

@MainActor
enum SheetSceneWalk {
    /// D91's app source: the windows of each window scene in the foreground (active or inactive), in `connectedScenes`' order.
    /// `UIApplication.shared` exists only in an app: app extensions never call this (`ControlClaimCore.route`).
    static func foregroundSceneWindows() -> [[UIWindow]] {
        let foreground: [UIScene.ActivationState] = [.foregroundActive, .foregroundInactive]
        return UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            .filter { foreground.contains($0.activationState) }
            .map(\.windows)
    }

    /// D89's attribution of a window point (the viewport's centre, in SwiftUI's `.global` space): each window's presentation
    /// chain top down, the first controller whose root view hit-tests the point decides. Called one run-loop hop out of
    /// SwiftUI's update (27.0 aborts on a hosting-view hit test inside it).
    static func attribute(windowPoint point: CGPoint, windows: [UIWindow]) -> SheetAttribution {
        SheetDetector.attribute(roots: windows.compactMap(\.rootViewController)) { hitTests($0, at: point) }
    }

    /// The node's root view hit-tests the point into one of its descendants.
    static func hitTests(_ node: any SheetPresentationNode, at point: CGPoint) -> Bool {
        guard let view = (node as? UIViewController)?.viewIfLoaded, let window = view.window else { return false }
        return view.hitTest(view.convert(point, from: window), with: nil) != nil
    }
}
#endif

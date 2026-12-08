#if canImport(UIKit) && os(iOS)
import SwiftUI
import UIKit

// E3 (D103; design docs/design/UIKIT-control-claim.md §10.3): an app extension has no API that lists its windows, so route A
// (the control claim's and D88's probe's, 17.x) learns them from the library's registry. `ztronScrollWindowRoot()` on the
// extension's root view puts one anchor there, outside every pager and sheet (a platform view at the root never makes a
// sheet large-only, SHEET-s4), and that anchor notes the window before any view's first check. Built only where the
// registry is read: an app extension on 17.x.

/// Zero-size and non-interactive: notes its window.
final class ZTronWindowRootView: UIView {
    override func didMoveToWindow() {
        super.didMoveToWindow()
        ZTronWindowRegistry.note(window)
    }
}

struct ZTronWindowRootAnchor: UIViewRepresentable {
    func makeUIView(context: Context) -> ZTronWindowRootView {
        let view = ZTronWindowRootView()
        view.isUserInteractionEnabled = false
        return view
    }

    func updateUIView(_ view: ZTronWindowRootView, context: Context) {}
}

/// Per process: an app extension on 17.x (where route A reads the registry). The unit tests set `override`.
enum ZTronWindowRootPolicy {
    @MainActor static var override: Bool?
    @MainActor static var builds: Bool { override ?? launch }
    @MainActor static let launch = isNeeded(inExtension: SheetSceneWalk.isAppExtension, route: ControlClaimRoutePolicy.launch)

    /// Only where route A reads the registry.
    static func isNeeded(inExtension: Bool, route: ControlClaimCore.Route) -> Bool { inExtension && route == .sheetCheck }
}

struct ZTronWindowRootModifier: ViewModifier {
    func body(content: Content) -> some View {
        if ZTronWindowRootPolicy.builds {
            content.background(ZTronWindowRootAnchor().frame(width: 0, height: 0).allowsHitTesting(false))
        } else {
            content
        }
    }
}

extension View {
    /// Marks an app extension's root view, so that on iOS 17 the `ZTronScrollView`s that opt into
    /// `ztronScrollUIKitPan(.inNativeScrollView)` or `ztronScrollPickersAbsorbDrags()` find the extension's window without
    /// a UIKit view in their own content. Without it, such a view in a `TabView(.page)` page in a sheet may make that sheet
    /// large-only on iOS 17, as any UIKit-backed view in such a page does.
    ///
    /// Apply it once, to the root view the extension hosts, outside any `TabView` and sheet. In an app, and on other iOS
    /// versions, it does nothing.
    public func ztronScrollWindowRoot() -> some View {
        modifier(ZTronWindowRootModifier())
    }
}
#endif

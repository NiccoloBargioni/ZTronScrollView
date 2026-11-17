#if canImport(UIKit)
import SwiftUI
import UIKit
import ZTronScrollView

// UIKITPAN-s5, design docs/design/UIKIT-control-claim.md §10.5 (spike W1). `-ZTronW1Probe`: each probe leaf logs SwiftUI's
// `\.undoManager` against every window's and every presented controller's `undoManager` ("ZTRON-W1 …", read with `log show`),
// at its appearance, one run-loop hop later, 2 s later and at each change. `-ZTronSheetAutoPresent` presents the sheet screen's
// sheet at launch. `-ZTronOverlayWindow`: a key pass-through window above the app's (a toast library's shape, design §10 (c)),
// whose root hosting view hit-tests every point while the window passes touches through; it holds a probe leaf of its own.

enum WindowIdentityProbeArgs {
    static var w1: Bool { ProcessInfo.processInfo.arguments.contains("-ZTronW1Probe") }
    static var overlay: Bool { ProcessInfo.processInfo.arguments.contains("-ZTronOverlayWindow") }
    static var autoPresent: Bool { ProcessInfo.processInfo.arguments.contains("-ZTronSheetAutoPresent") }
}

/// The probe leaf: `Color.clear` in a background. Its box keeps the latest environment value for the later reports.
struct UndoManagerProbe: View {
    let tag: String
    @Environment(\.undoManager) private var undoManager
    @State private var box = Box()

    final class Box { weak var latest: UndoManager? }

    var body: some View {
        let _ = (box.latest = undoManager)
        Color.clear
            .onAppear {
                WindowIdentityProbe.report(tag, "appear", box.latest)
                RunLoop.main.perform(inModes: [.common]) { MainActor.assumeIsolated { WindowIdentityProbe.report(tag, "hop", box.latest) } }
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) { WindowIdentityProbe.report(tag, "2s", box.latest) }
            }
            .onChange(of: undoManager.map(ObjectIdentifier.init)) { _ in WindowIdentityProbe.report(tag, "change", box.latest) }
    }
}

@MainActor
enum WindowIdentityProbe {
    static func id(_ object: AnyObject?) -> String {
        guard let object else { return "nil" }
        return String(UInt(bitPattern: ObjectIdentifier(object).hashValue) & 0xFFFFFF, radix: 16)
    }

    /// One line per report: the leaf's value, then each window (key, level, its `undoManager`, a match) and each controller
    /// of its presentation chain (its `undoManager`, a match).
    static func report(_ tag: String, _ when: String, _ leaf: UndoManager?) {
        var parts: [String] = []
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        for (s, scene) in scenes.enumerated() {
            for (w, window) in scene.windows.enumerated() {
                let um = window.undoManager
                var line = "s\(s)w\(w)[key=\(window.isKeyWindow ? 1 : 0) lvl=\(Int(window.windowLevel.rawValue)) "
                    + "hidden=\(window.isHidden ? 1 : 0) um=\(id(um)) match=\(leaf != nil && um === leaf ? 1 : 0)"
                var vc = window.rootViewController
                var depth = 0
                while let c = vc, depth < 6 {
                    line += " vc\(depth)=\(id(c.undoManager))\(leaf != nil && c.undoManager === leaf ? "*" : "")"
                    vc = c.presentedViewController
                    depth += 1
                }
                parts.append(line + "]")
            }
        }
        let type = leaf.map { String(describing: Swift.type(of: $0)) } ?? "-"
        NSLog("ZTRON-W1 tag=%@ when=%@ leaf=%@ type=%@ %@", tag, when, id(leaf), type, parts.joined(separator: " "))
        if tag == "sheet", when == "2s" { NSLog("ZTRON-W1 sheetState %@", sheetState()) }
    }

    /// The presented sheet's top (window space) and UIKit detents, as P2 reads them.
    static func sheetState() -> String {
        guard let vc = SheetScene.presentedSheet() else { return "none" }
        let top = vc.view.convert(vc.view.bounds, to: nil).minY
        let c = { (k: String) in ZTronRenderCounters.value(k) }
        return "top=\(Int(top.rounded())) detents=\(SheetScene.detentIDs(SheetScene.sheetController(vc))) "
            + "rs=\(c("claim.route.sheet")) ra=\(c("claim.route.anchor")) rw=\(c("claim.route.wait")) "
            + "pwin=\(c("probe.route.window")) pa=\(c("probe.route.anchor")) pw=\(c("probe.route.wait"))"
    }
}

/// `-ZTronOverlayWindow`: a pass-through window made key above the app's window.
@MainActor
enum OverlayWindowProbe {
    private static var window: UIWindow?

    final class PassThroughWindow: UIWindow {
        override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
            let hit = super.hitTest(point, with: event)
            return hit === rootViewController?.view ? nil : hit
        }
    }

    static func installIfAsked() {
        guard WindowIdentityProbeArgs.overlay, window == nil,
              let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first else { return }
        let overlay = PassThroughWindow(windowScene: scene)
        overlay.windowLevel = UIWindow.Level(rawValue: UIWindow.Level.normal.rawValue + 1)
        let host = UIHostingController(rootView: OverlayContent())
        host.view.backgroundColor = .clear
        overlay.rootViewController = host
        overlay.makeKeyAndVisible()
        window = overlay
    }

    struct OverlayContent: View {
        var body: some View {
            VStack {
                Text("overlay").font(.caption2).padding(4).background(Color.yellow.opacity(0.6))
                    .accessibilityIdentifier("overlay.label")
                Spacer()
            }
            .background { if WindowIdentityProbeArgs.w1 { UndoManagerProbe(tag: "overlay") } }
        }
    }
}
#endif

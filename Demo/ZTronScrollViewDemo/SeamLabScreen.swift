import SwiftUI
import UIKit
import ZTronScrollView

// M8b-3 R5: the seam lab (`-ZTronScreen seamlab`). A full-screen scaling-header scroll view drawn in pure colors so a
// screen recording can be classified per pixel (scripts/seam/analyze.py): pure blue background (also behind the
// content), a pure red header filling its live frame, a pure green first row (80 pt), then 40 rows alternating pure
// yellow / pure magenta (60 pt). No text in the measured column.
// `-ZTronHeaderSize fixed|aspect|fit` (fixed = .fixed(min: 64, max: 240), aspect = .aspectRatio(16/9, min: 64),
// fit = .fit(min: 64) over a 16:9 red view), `-ZTronHeaderBehavior preserve|stretch`, `-ZTronSeamStart rest|half|collapsed`
// (half = snapHeader(.progress(0.5), animated: false) before the first layout; collapsed = snapHeader(.collapsed)), `-ZTronSeamInset <pt>`
// (contentInset.top: the analyzer's control, a known gap between the header's bottom and the content's top).
// The white square at the bottom-trailing corner (`seam.width`) animates the scroll view's width between full and 60 %
// of the screen (easeInOut 1.2 s), centered: an app-driven animated viewport resize.

enum SeamLab {
    static let red = Color(red: 1, green: 0, blue: 0)
    static let green = Color(red: 0, green: 1, blue: 0)
    static let blue = Color(red: 0, green: 0, blue: 1)
    static let yellow = Color(red: 1, green: 1, blue: 0)
    static let magenta = Color(red: 1, green: 0, blue: 1)

    static var size: ZTronHeaderSize {
        switch HeaderDemo.argument("-ZTronHeaderSize", "fixed") {
        case "aspect": return .aspectRatio(16.0 / 9.0, min: 64)
        case "fit": return .fit(min: 64)
        default: return .fixed(min: 64, max: 240)
        }
    }

    static var isFit: Bool { HeaderDemo.argument("-ZTronHeaderSize", "fixed") == "fit" }

    static var behavior: ZTronHeaderScalingBehavior {
        HeaderDemo.argument("-ZTronHeaderBehavior", "preserve") == "stretch" ? .stretch : .preserve
    }

    static var startsHalf: Bool { HeaderDemo.argument("-ZTronSeamStart", "rest") == "half" }

    /// `-ZTronSeamStart collapsed`: snapHeader(.collapsed) before the first layout.
    static var startsCollapsed: Bool { HeaderDemo.argument("-ZTronSeamStart", "rest") == "collapsed" }

    /// `-ZTronSeamTitle 1`: a white "sticky overlay" (bottom-leading, outside the measured column) to watch in the frames.
    static var showsTitle: Bool { HeaderDemo.argument("-ZTronSeamTitle", "0") == "1" }

    /// `-ZTronSeamMarkers 1`: marks at the green row's top and bottom edges (see `SeamLabContent`).
    static var showsMarkers: Bool { HeaderDemo.argument("-ZTronSeamMarkers", "0") == "1" }

    static var inset: CGFloat { CGFloat(Double(HeaderDemo.argument("-ZTronSeamInset", "0")) ?? 0) }
}

struct SeamLabScreen: View {
    @State private var state: ZTronScrollState = {
        let s = ZTronScrollState()
        s.contentInset.top = SeamLab.inset
        // Queued before the first layout: applied unanimated once the header, viewport and content are known.
        if SeamLab.startsHalf { s.snapHeader(to: .progress(0.5), animated: false) }
        if SeamLab.startsCollapsed { s.snapHeader(to: .collapsed, animated: false) }
        #if DEBUG
        // Spike B: `-ZTronSeamTrace` logs the library's trace lines with the UIKit animation context (demo-only UIKit).
        if ProcessInfo.processInfo.arguments.contains("-ZTronSeamTrace") {
            ZTronSeamTrace.log = { line in
                NSLog("SEAMB %.4f %@ inh=%.3f dis=%d", CACurrentMediaTime(), line, UIView.inheritedAnimationDuration,
                      CATransaction.disableActions() ? 1 : 0)
                if line.hasPrefix("setViewport"), UIView.inheritedAnimationDuration > 0 {
                    DispatchQueue.main.async { MainActor.assumeIsolated { SeamLayerDump.dump("next-turn") } }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { MainActor.assumeIsolated { SeamLayerDump.dump("+100ms") } }
                }
            }
        }
        #endif
        return s
    }()
    @State private var narrow = false

    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .bottomTrailing) {
                // Laid out in the safe area like a native ScrollView: the library extends the viewport to the screen
                // edges it touches and reserves the safe area in adjustedContentInset (top0 = the safe-area top).
                ZTronScrollView(.vertical, state: state) { SeamLabContent() }
                    .scrollIndicators(.hidden)
                    .withScalingHeader(size: SeamLab.size, scalingBehavior: SeamLab.behavior) { _ in SeamLabHeader() }
                    .background(SeamLab.blue)
                    .frame(width: narrow ? g.size.width * 0.6 : g.size.width, height: g.size.height)
                    .frame(maxWidth: .infinity)
                Button {
                    withAnimation(.easeInOut(duration: 1.2)) { narrow.toggle() }
                } label: {
                    Color.white.frame(width: 24, height: 24)
                }
                .accessibilityIdentifier("seam.width")
                .padding(.trailing, 4)
                .padding(.bottom, 4)
            }
        }
        .background(SeamLab.blue.ignoresSafeArea())
    }
}

/// The header: pure red filling the live frame. Under `.fit` a 16:9 red view measures W · 9/16 at the proposed width.
struct SeamLabHeader: View {
    var body: some View {
        fill.overlay(alignment: .bottomLeading) {
            if SeamLab.showsTitle { Color.white.frame(width: 56, height: 18).padding(.leading, 8).padding(.bottom, 6) }
        }
    }

    @ViewBuilder private var fill: some View {
        if SeamLab.isFit {
            SeamLab.red
                .aspectRatio(16.0 / 9.0, contentMode: .fit)
                .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
                .background(SeamLab.red)
        } else {
            SeamLab.red
        }
    }
}

struct SeamLabContent: View {
    var body: some View {
        VStack(spacing: 0) {
            SeamLab.green.frame(height: 80)
                .overlay(alignment: .topLeading) {
                    // `-ZTronSeamMarkers 1` (Spike B): 2 pt cyan / orange marks at the green row's top / bottom edge,
                    // leading 55 pt (outside the measured column): who covers the green row in a rotation?
                    if SeamLab.showsMarkers {
                        VStack(spacing: 0) {
                            Color.cyan.frame(width: 55, height: 2)
                            Spacer(minLength: 0)
                            Color(red: 1, green: 0.5, blue: 0).frame(width: 55, height: 2)
                        }
                        .frame(height: 80)
                    }
                }
            ForEach(0..<40, id: \.self) { i in
                (i % 2 == 0 ? SeamLab.yellow : SeamLab.magenta).frame(height: 60)
            }
        }
        .frame(maxWidth: .infinity)
        .background(SeamLab.blue)
    }
}

#if DEBUG
/// Spike B: dumps the key window's layer tree (layers with animations, and the pure red / green / white / orange ones).
@MainActor
enum SeamLayerDump {
    static func dump(_ tag: String) {
        guard let window = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene })
            .flatMap(\.windows).first(where: \.isKeyWindow) else { return }
        NSLog("SEAMDUMP %@ begin", tag)
        walk(window.layer, depth: 0, tag: tag)
        NSLog("SEAMDUMP %@ end", tag)
    }

    private static func color(_ l: CALayer) -> String {
        guard let c = l.backgroundColor, let comps = c.components, comps.count >= 3 else { return "" }
        return String(format: "bg(%.2f,%.2f,%.2f)", comps[0], comps[1], comps[2])
    }

    private static func walk(_ l: CALayer, depth: Int, tag: String) {
        let keys = l.animationKeys() ?? []
        let col = color(l)
        let interesting = !keys.isEmpty || col == "bg(1.00,0.00,0.00)" || col == "bg(0.00,1.00,0.00)"
            || col == "bg(1.00,1.00,1.00)" || col.hasPrefix("bg(1.00,0.50") || col == "bg(1.00,1.00,0.00)" || col == "bg(1.00,0.00,1.00)" || l.masksToBounds
        if interesting {
            var anims: [String] = []
            for k in keys {
                guard let a = l.animation(forKey: k) else { continue }
                if let b = a as? CABasicAnimation {
                    var tf = "nil"
                    if let f = b.timingFunction {
                        var c1: [Float] = [0, 0], c2: [Float] = [0, 0]
                        f.getControlPoint(at: 1, values: &c1)
                        f.getControlPoint(at: 2, values: &c2)
                        tf = String(format: "(%.2f,%.2f,%.2f,%.2f)", c1[0], c1[1], c2[0], c2[1])
                    }
                    var spring = ""
                    if let s = b as? CASpringAnimation {
                        spring = String(format: " spring(m=%.2f k=%.1f c=%.2f v=%.2f settle=%.2f)", s.mass, s.stiffness,
                                        s.damping, s.initialVelocity, s.settlingDuration)
                    }
                    anims.append("\(k){\(type(of: b)) \(b.keyPath ?? "?") from=\(String(describing: b.fromValue)) add=\(b.isAdditive) d=\(b.duration) begin=\(String(format: "%.4f", b.beginTime)) tf=\(tf)\(spring) speed=\(b.speed)}")
                } else {
                    anims.append("\(k){\(type(of: a)) d=\(a.duration)}")
                }
            }
            NSLog("SEAMDUMP %@ d=%d clip=\(l.masksToBounds ? 1 : 0) %@ %@ frame=%@ pos=%@ bounds=%@ tf=%@ anims=%@", tag, depth,
                  String(describing: type(of: l)), col, NSCoder.string(for: l.frame), NSCoder.string(for: l.position),
                  NSCoder.string(for: l.bounds), CATransform3DIsIdentity(l.transform) ? "id" : "T(ty=\(l.transform.m42))",
                  anims.joined(separator: " | "))
        }
        for sub in l.sublayers ?? [] { walk(sub, depth: depth + 1, tag: tag) }
        if let m = l.mask {
            NSLog("SEAMDUMP %@ d=%d mask-of-above:", tag, depth)
            walk(m, depth: depth + 1, tag: tag)
        }
    }
}
#endif

import SwiftUI
import UIKit
import ZTronScrollView

// SPIKE (open item 28, scratch only): diagnostics for the seam lab.
// `-ZTronSpikeDump <s>`: s seconds after launch, print the key window's layer tree (header region) to stdout.
// `-ZTronSpikeCounters <s>[,<s>...]`: print the render counters at those times.
@MainActor enum Spike28Lab {
    static func arg(_ name: String) -> String? {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: name), i + 1 < a.count else { return nil }
        return a[i + 1]
    }

    static func start() {
        if let d = arg("-ZTronSpikeDump").flatMap(Double.init) {
            for (n, t) in [d, d + 2].enumerated() {
                DispatchQueue.main.asyncAfter(deadline: .now() + t) { dump(tag: "dump\(n)") }
            }
        }
        // d76:uikit: `-ZTronSpikeDumpAt t1,t2,...` (dumps tagged at<t>)
        if let list = arg("-ZTronSpikeDumpAt") {
            for t in list.split(separator: ",").compactMap({ Double($0) }) {
                DispatchQueue.main.asyncAfter(deadline: .now() + t) { dump(tag: "at\(t)") }
            }
        }
        // d76:uikit: `-ZTronSpikeFrames <start>,<duration>`: a CADisplayLink frame logger (demo diagnostics only).
        if let spec = arg("-ZTronSpikeFrames") {
            let v = spec.split(separator: ",").compactMap { Double($0) }
            if v.count == 2 { SpikeFrameLogger.shared.start(after: v[0], for: v[1]) }
        }
        // d76:uikit: `-ZTronSpikeRotate <t>`: an app-requested rotation to landscape at t, back to portrait at t + 3 (16+).
        if let t = arg("-ZTronSpikeRotate").flatMap(Double.init) {
            for (dt, land) in [(t, true), (t + 3, false)] {
                DispatchQueue.main.asyncAfter(deadline: .now() + dt) { rotate(landscape: land) }
            }
        }
        if let list = arg("-ZTronSpikeCounters") {
            for t in list.split(separator: ",").compactMap({ Double($0) }) {
                DispatchQueue.main.asyncAfter(deadline: .now() + t) {
                    #if DEBUG
                    let s = ZTronRenderCounters.snapshot.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }
                    print("SPIKE28 counters t=\(t) " + s.joined(separator: " "))
                    #endif
                }
            }
        }
    }

    static func dump(tag: String) {
        guard let window = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene })
            .flatMap { $0.windows }.first(where: { $0.isKeyWindow }) else { print("SPIKE28 \(tag) no window"); return }
        print("SPIKE28 \(tag) BEGIN screen.scale=\(window.screen.scale) traits.displayScale=\(window.traitCollection.displayScale)")
        let root = window.layer
        func f(_ v: CGFloat) -> String { String(format: "%.2f", v) }
        func walk(_ layer: CALayer, _ depth: Int) {
            let r = layer.convert(layer.bounds, to: root)
            let t = layer.transform
            let interesting = (r.minY < 520 && r.maxY > 40) || arg("-ZTronSpikeDumpAll") == "1"
            if interesting {
                var line = String(repeating: " ", count: depth) + "\(type(of: layer))"
                if let d = layer.delegate { line += " d=\(type(of: d))" }
                line += " fr=(\(f(r.minX)),\(f(r.minY)),\(f(r.width)),\(f(r.height))) b=(\(f(layer.bounds.width)),\(f(layer.bounds.height)))"
                if !CATransform3DIsIdentity(t) { line += " T=(a \(f(t.m11)) d \(f(t.m22)) tx \(f(t.m41)) ty \(f(t.m42)))" }
                line += " cs=\(f(layer.contentsScale))"
                if layer.shouldRasterize { line += " RASTER rs=\(f(layer.rasterizationScale))" }
                if layer.masksToBounds { line += " clip" }
                if layer.mask != nil { line += " MASK" }
                if let fl = layer.filters, !fl.isEmpty { line += " filters=\(fl)" }
                if let c = layer.compositingFilter { line += " comp=\(c)" }
                if layer.minificationFilter != .linear || layer.magnificationFilter != .linear {
                    line += " min=\(layer.minificationFilter.rawValue) mag=\(layer.magnificationFilter.rawValue)"
                }
                if let c = layer.contents {
                    let cf = c as CFTypeRef
                    if CFGetTypeID(cf) == CGImage.typeID {
                        let img = c as! CGImage
                        line += " contents=CGImage \(img.width)x\(img.height)"
                    } else {
                        line += " contents=\(type(of: c))"
                    }
                }
                if layer.allowsGroupOpacity == false { line += " noGroupOpacity" }
                if layer.opacity != 1 { line += " op=\(f(CGFloat(layer.opacity)))" }
                if layer.isOpaque { line += " opaque" }
                if layer.drawsAsynchronously { line += " async" }
                if let bg = layer.backgroundColor, let comps = bg.components { line += " bg=\(comps.map { f($0) })" }
                // d76:uikit: the probe, the drawn classification (public properties), needsDisplay
                if let v = layer.delegate as? UIView, String(describing: type(of: v)).contains("HeaderRasterProbe") { line += " <<PROBE>>" }
                if layer.delegate != nil, let c = layer.contents, CFGetTypeID(c as CFTypeRef) != CGImage.typeID { line += " DRAWN" }
                if layer.needsDisplay() { line += " nd" }
                if layer.delegate != nil || layer.contents != nil {
                    let cls: AnyClass = type(of: layer)
                    if class_getMethodImplementation(cls, #selector(CALayer.draw(in:))) != class_getMethodImplementation(CALayer.self, #selector(CALayer.draw(in:))) { line += " ovDraw" }
                    if class_getMethodImplementation(cls, #selector(CALayer.display)) != class_getMethodImplementation(CALayer.self, #selector(CALayer.display)) { line += " ovDisp" }
                    if let d = layer.delegate as? NSObject {
                        if d.responds(to: #selector(CALayerDelegate.draw(_:in:))) { line += " dDraw" }
                        if d.responds(to: #selector(CALayerDelegate.display(_:))) { line += " dDisp" }
                    }
                    if layer.contentsGravity != .resize { line += " grav=\(layer.contentsGravity.rawValue)" }
                    if layer.contentsFormat != .RGBA8Uint { line += " fmt=\(layer.contentsFormat.rawValue)" }
                    if layer.needsDisplayOnBoundsChange { line += " ndobc" }
                    if layer.isGeometryFlipped { line += " flipped" }
                    if layer.contentsAreFlipped() { line += " cflipped" }
                    if layer.contentsRect != CGRect(x: 0, y: 0, width: 1, height: 1) { line += " cr=\(layer.contentsRect)" }
                    if let c = layer.contents { line += " cid=\(ObjectIdentifier(c as AnyObject).hashValue & 0xffffff)" }
                    line += " lid=\(ObjectIdentifier(layer).hashValue & 0xffffff)"
                }
                if let v = layer.delegate as? UIView, v.contentScaleFactor != layer.contentsScale { line += " csf=\(f(v.contentScaleFactor))" }
                print("SPIKE28 \(tag) " + line)
            }
            for sub in layer.sublayers ?? [] { walk(sub, depth + 1) }
        }
        walk(root, 0)
        print("SPIKE28 \(tag) END")
    }
}


// MARK: d76:uikit diagnostics (scratch only)
extension Spike28Lab {
    static func rotate(landscape: Bool) {
        guard #available(iOS 16, *), let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first else { return }
        print("SPIKE28 rotate landscape=\(landscape) t=\(CACurrentMediaTime())")
        scene.requestGeometryUpdate(.iOS(interfaceOrientations: landscape ? .landscapeRight : .portrait)) { e in print("SPIKE28 rotate error \(e)") }
        scene.windows.first?.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations()
    }
}

/// CADisplayLink frame logger (demo-side diagnostics only; the library never uses CADisplayLink).
@MainActor final class SpikeFrameLogger: NSObject {
    static let shared = SpikeFrameLogger()
    private var link: CADisplayLink?
    private var last: CFTimeInterval = 0
    private var end: CFTimeInterval = 0
    private var dts: [Double] = []

    func start(after delay: Double, for duration: Double) {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            self.end = CACurrentMediaTime() + duration
            let l = CADisplayLink(target: self, selector: #selector(self.tick(_:)))
            if #available(iOS 15, *) { l.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120) }
            l.add(to: .main, forMode: .common)
            self.link = l
        }
    }

    @objc func tick(_ l: CADisplayLink) {
        let t = l.timestamp
        if last > 0 { dts.append((t - last) * 1000); print(String(format: "FRAME t=%.4f dt=%.2f dur=%.2f", t, (t - last) * 1000, l.duration * 1000)) }
        last = t
        if t >= end {
            l.invalidate(); link = nil
            let sorted = dts.sorted()
            let med = sorted.isEmpty ? 0 : sorted[sorted.count / 2]
            let hitches = dts.filter { $0 > med * 1.5 }
            print(String(format: "FRAMES n=%d median=%.2fms max=%.2fms hitches(>1.5x)=%d sumHitch=%.1fms", dts.count, med, sorted.last ?? 0, hitches.count, hitches.reduce(0, +)))
        }
    }
}

/// Q6: the header text hosted in a child UIHostingController whose trait collection overrides displayScale.
struct SpikeHostedText: UIViewControllerRepresentable {
    let text: String
    let size: CGFloat
    let scale: CGFloat

    func makeUIViewController(context: Context) -> UIViewController {
        let parent = UIViewController()
        parent.view.backgroundColor = .clear
        let child = UIHostingController(rootView: Text(text).font(.system(size: size, weight: .bold)).foregroundColor(.black))
        child.view.backgroundColor = .clear
        parent.addChild(child)
        parent.view.addSubview(child.view)
        child.view.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([child.view.centerXAnchor.constraint(equalTo: parent.view.centerXAnchor),
                                     child.view.centerYAnchor.constraint(equalTo: parent.view.centerYAnchor)])
        child.didMove(toParent: parent)
        parent.setOverrideTraitCollection(UITraitCollection(displayScale: scale), forChild: child)
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            print("SPIKE28 HC child traits.displayScale=\(child.traitCollection.displayScale) view.csf=\(child.view.contentScaleFactor) layer.cs=\(child.view.layer.contentsScale)")
        }
        return parent
    }

    func updateUIViewController(_ vc: UIViewController, context: Context) {}
}

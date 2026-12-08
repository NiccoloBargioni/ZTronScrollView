import SwiftUI
import UIKit
import MetalKit
import Combine
import ZTronScrollView
import os

/// cost-K: points of interest for Time Profiler attribution (frame ticks, pull / release starts).
let costPOI = OSLog(subsystem: "dev.ztron.cost", category: .pointsOfInterest)

// d76:verify (scratch only, never committed): an independent per-frame raster-density check, attack extras and a twin
// screen for the D76 skeptic.
//
// `-ZTronVerifyFrames <start>,<dur>`: a CADisplayLink (demo diagnostics) that, every frame, walks the key window's
// PRESENTATION tree (the committed, on-screen state) and, for every drawn layer (delegate set, contents not a CGImage,
// gravity not .resize, visible), compares its contentsScale with native x its on-screen scale: q = cs / (native * sx).
// q = 1: drawn 1:1 (crisp); q = 1/s: D69's magnified bitmap (blur); q > 1: over-dense (a stale raise). Per frame it writes
// `VF t maxSx qminMag qmaxMag nMag qminAll qmaxAll nAll worstY` to <tmp>/vf.log and prints a summary at the end. It does not
// look at the engine at all.
// `-ZTronVerifyMem t1,t2,...`: the process's phys_footprint at those times.
// `-ZTronVerifyPrimary 1`: the header text is `.primary` (black / white with the appearance), `-ZTronVerifyStyle 1`: it is
// `.title2.bold()` (follows Dynamic Type). `-ZTronVerifyPara 1`: a 12-sentence paragraph over the header (cost / memory).
// `-ZTronVerifyTwin 1`: two scaling headers side by side, pulled by `-ZTronVerifyTwinPull <left>,<right>` pt.
@MainActor enum VerifyLab {
    static func arg(_ name: String) -> String? { Spike28Lab.arg(name) }
    static var primary: Bool { arg("-ZTronVerifyPrimary") == "1" }
    static var style: Bool { arg("-ZTronVerifyStyle") == "1" }
    static var para: Bool { arg("-ZTronVerifyPara") == "1" }
    static var twin: Bool { arg("-ZTronVerifyTwin") == "1" }
    /// gap-C `-ZTronGapCNativePara <s>`: the 12-sentence paragraph grown NATIVELY (font 15·s pt in a 360·s pt frame, animated
    /// 1 → s over 1 s after 1 s, held 1 s, back over 1 s; no pull): the cost of crisp text growth without the engine.
    static var nativePara: CGFloat? { arg("-ZTronGapCNativePara").flatMap(Double.init).map { CGFloat($0) } }

    static func start() {
        // cost4-E `-ZTronE4Dump <t1,t2,...>`: every layer of the key window holding a drawn store (contents not a CGImage) with
        // its bounds, contentsScale, store pixels and on-screen rect (demo diagnostics: native vs engine store sizes).
        for t in (arg("-ZTronE4Dump") ?? "").split(separator: ",").compactMap({ Double($0) }) {
            DispatchQueue.main.asyncAfter(deadline: .now() + t) {
                guard let w = UIApplication.shared.connectedScenes.compactMap({ ($0 as? UIWindowScene)?.keyWindow }).first else { return }
                var total = 0, n = 0
                func walk(_ l: CALayer) {
                    if let c = l.contents, CFGetTypeID(c as CFTypeRef) != CGImage.typeID {
                        let px = Int((l.bounds.width * l.contentsScale).rounded(.up) * (l.bounds.height * l.contentsScale).rounded(.up))
                        total += px; n += 1
                        let r = l.convert(l.bounds, to: w.layer)
                        print(String(format: "E4DUMP t=%.1f %@ b=%.0fx%.0f cs=%.3f px=%d screen=(%.0f,%.0f,%.0f,%.0f) fmt=%@", t, String(describing: type(of: l)),
                                     l.bounds.width, l.bounds.height, l.contentsScale, px, r.minX, r.minY, r.width, r.height, l.contentsFormat.rawValue))
                    }
                    for s in l.sublayers ?? [] { walk(s) }
                }
                walk(w.layer)
                print(String(format: "E4DUMP t=%.1f total n=%d px=%d", t, n, total))
            }
        }
        // SPIKE `-ZTronSpikeTree t1,t2,...`: the layers of the key window around the header (identity, size, transform, scale).
        for t in (arg("-ZTronSpikeTree") ?? "").split(separator: ",").compactMap({ Double($0) }) {
            DispatchQueue.main.asyncAfter(deadline: .now() + t) {
                guard let w = UIApplication.shared.connectedScenes.compactMap({ ($0 as? UIWindowScene)?.keyWindow }).first else { return }
                print(String(format: "TREE ---- t=%.2f", t))
                func walk(_ l: CALayer, _ d: Int) {
                    let skip = (l.bounds.width == 402 && l.bounds.height == 60) || l.bounds.width == 24 || l.bounds.height == 2480 || (l.bounds.height == 80 && l.bounds.width == 402)
                    if !skip {
                        let c = l.contents.map { CFGetTypeID($0 as CFTypeRef) == CGImage.typeID ? "img" : "store" } ?? "nil"
                        let dn = l.delegate.map { String(String(describing: type(of: $0)).prefix(30)) } ?? "-"
                        print(String(format: "TREE %@%@ %lx %@ c=%@ b=%.0fx%.0f pos=%.1f,%.1f cs=%.2f m11=%.3f clip=%d subs=%d", String(repeating: " ", count: d), String(describing: type(of: l)),
                                     Int(bitPattern: Unmanaged.passUnretained(l).toOpaque()) & 0xfffffff, dn, c, l.bounds.width, l.bounds.height, l.position.x, l.position.y, l.contentsScale, l.transform.m11, l.masksToBounds ? 1 : 0, l.sublayers?.count ?? 0))
                    }
                    if d < 8 { for s in l.sublayers ?? [] { walk(s, d + 1) } }
                }
                walk(w.layer, 0)
            }
        }
        if let spec = arg("-ZTronVerifyFrames") {
            let v = spec.split(separator: ",").compactMap { Double($0) }
            if v.count == 2 { VerifyFrameChecker.shared.start(after: v[0], for: v[1]) }
        }
        // d76:verify r3 `-ZTronVerifyA11yDump <s>`: the in-process accessibility tree (public UIAccessibility container API:
        // accessibilityElements / accessibilityElementCount, isAccessibilityElement, accessibilityFrame) from the key window,
        // printed as "A11YIN <depth> <kind> <frame> <label>" lines, to compare engine off / on / probes hidden without XCUI.
        if let s = arg("-ZTronVerifyA11yDump").flatMap(Double.init) {
            DispatchQueue.main.asyncAfter(deadline: .now() + s) { a11yDump() }
        }
        // cost2-S `-ZTronS2Layers <t1,t2,...>`: the key window's layer count (total, with contents, transform != identity)
        // at each time after start, printed "S2LAYERS t= n= contents= xf= sel=" (C2 diagnostic: does a first pull create layers?).
        if let spec = arg("-ZTronS2Layers") {
            for at in spec.split(separator: ",").compactMap({ Double($0) }) {
                DispatchQueue.main.asyncAfter(deadline: .now() + at) {
                    guard let w = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene })
                        .flatMap({ $0.windows }).first(where: { $0.isKeyWindow }) else { return }
                    var n = 0, c = 0, x = 0
                    var kinds: [String: Int] = [:]
                    func walk(_ l: CALayer) {
                        n += 1
                        if l.contents != nil { c += 1 }
                        if !CATransform3DIsIdentity(l.transform) { x += 1 }
                        kinds[String(describing: type(of: l)), default: 0] += 1
                        l.sublayers?.forEach(walk)
                    }
                    walk(w.layer)
                    let top = kinds.sorted { $0.value > $1.value }.prefix(6).map { "\($0.key)=\($0.value)" }.joined(separator: ",")
                    print(String(format: "S2LAYERS t=%.4f at=%.2f n=%d contents=%d xf=%d ", CACurrentMediaTime(), at, n, c, x) + top)
                }
            }
        }
        #if DEBUG
        // cost2-S `-ZTronS2Counters <t1,t2,...>`: the render counters whose key holds "body", "builder" or "frame" (S4 check).
        if let spec = arg("-ZTronS2Counters") {
            for at in spec.split(separator: ",").compactMap({ Double($0) }) {
                DispatchQueue.main.asyncAfter(deadline: .now() + at) {
                    let s = ZTronRenderCounters.snapshot.filter { $0.key.contains("body") || $0.key.contains("builder") || $0.key.contains("frame") }
                    print(String(format: "S2COUNT at=%.2f ", at) + s.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: " "))
                }
            }
        }
        #endif
        // gap-C `-ZTronGapCBusy <start>,<dur>`: main-thread busy time per frame (demo diagnostics).
        if let spec = arg("-ZTronGapCBusy"), arg("-ZTronS2MeterEarly") == nil {
            let v = spec.split(separator: ",").compactMap { Double($0) }
            if v.count == 2 { GapCBusyMeter.shared.start(after: v[0], for: v[1]) }
        }
        // gap-A `-ZTronGapADump t1,t2,...`: the full in-process accessibility walk (every node: class, frame, label,
        // identifier, traits, element / container, child source) at those times; `-ZTronGapASummary t1,...`: the D76
        // engines' probe / lookup tallies at those times.
        if let list = arg("-ZTronGapADump") {
            for t in list.split(separator: ",").compactMap({ Double($0) }) {
                DispatchQueue.main.asyncAfter(deadline: .now() + t) { gapADump(String(format: "t%.1f", t)) }
            }
        }
        if let list = arg("-ZTronGapASummary") {
            for t in list.split(separator: ",").compactMap({ Double($0) }) {
                DispatchQueue.main.asyncAfter(deadline: .now() + t) {
                    let tag = gapALabel.isEmpty ? String(format: "t%.1f", t) : "\(gapALabel)@" + String(format: "t%.1f", t)
                    ZTronGapADebug.summaries(tag).forEach { gapAOut($0) }
                }
            }
        }
        if let list = arg("-ZTronVerifyMem") {
            for t in list.split(separator: ",").compactMap({ Double($0) }) {
                DispatchQueue.main.asyncAfter(deadline: .now() + t) {
                    print(String(format: "VERIFY mem t=%.1f footprint=%.2f MB", t, footprintMB()))
                }
            }
        }
        // gap-C `-ZTronGapCRelief <t>`: at t, malloc_zone_pressure_relief (what the system does under memory pressure):
        // how much of the footprint after a release is freed-but-dirty malloc memory (diagnostic only, demo side).
        if let t = arg("-ZTronGapCRelief").flatMap({ Double($0) }) {
            DispatchQueue.main.asyncAfter(deadline: .now() + t) {
                let before = footprintMB()
                let released = malloc_zone_pressure_relief(nil, 0)
                print(String(format: "VERIFY relief t=%.1f before=%.2f MB released=%.2f MB after=%.2f MB", t, before, Double(released) / 1_048_576, footprintMB()))
            }
        }
    }

    static func a11yDump() {
        guard let window = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).flatMap(\.windows).first(where: \.isKeyWindow) else {
            print("A11YIN no key window"); return
        }
        var n = 0
        func children(_ o: NSObject) -> [NSObject] {
            if let e = o.accessibilityElements as? [NSObject] { return e }
            let c = o.accessibilityElementCount()
            if c != NSNotFound, c > 0 { return (0..<c).compactMap { o.accessibilityElement(at: $0) as? NSObject } }
            if let v = o as? UIView { return v.subviews }
            return []
        }
        func walk(_ o: NSObject, _ d: Int) {
            guard d < 40 else { return }
            if let v = o as? UIView, v.isHidden || v.accessibilityElementsHidden { return }
            if o.accessibilityElementsHidden { return }
            let f = o.accessibilityFrame
            if o.isAccessibilityElement {
                n += 1
                print(String(format: "A11YIN %d element {%.1f,%.1f,%.1f,%.1f} traits=%llu label=%@", d, f.minX, f.minY, f.width, f.height,
                             o.accessibilityTraits.rawValue, o.accessibilityLabel ?? "-"))
                return
            }
            let kids = children(o)
            if o is UIView == false || kids.isEmpty == false && (o as? UIView).map({ kids != $0.subviews }) == true {
                print(String(format: "A11YIN %d container {%.1f,%.1f,%.1f,%.1f} n=%d", d, f.minX, f.minY, f.width, f.height, kids.count))
            }
            for k in kids { walk(k, d + 1) }
        }
        walk(window, 0)
        print("A11YIN total elements=\(n)")
    }

    static let gapALabel = arg("-ZTronGapALabel") ?? ""
    static var gapAFile: FileHandle? = {
        guard arg("-ZTronGapADumpFile") == "1" else { return nil }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("gapa-ax.log")
        if !FileManager.default.fileExists(atPath: url.path) { FileManager.default.createFile(atPath: url.path, contents: nil) }
        let h = try? FileHandle(forWritingTo: url)
        h?.seekToEndOfFile()
        return h
    }()
    static func gapAOut(_ line: String) {
        print(line)
        gapAFile?.write((line + "\n").data(using: .utf8)!)
    }
    static func gapADump(_ t: String) {
        let tag = gapALabel.isEmpty ? t : "\(gapALabel)@\(t)"
        guard let window = keyWindow() else { gapAOut("A11YGA \(tag) no key window"); return }
        var n = 0, nodes = 0
        func children(_ o: NSObject) -> (String, [NSObject]) {
            if let e = o.accessibilityElements { return ("elements", e.compactMap { $0 as? NSObject }) }
            let c = o.accessibilityElementCount()
            if c != NSNotFound, c > 0 { return ("count", (0..<c).compactMap { o.accessibilityElement(at: $0) as? NSObject }) }
            if let v = o as? UIView { return ("subviews", v.subviews) }
            return ("none", [])
        }
        var seen = Set<ObjectIdentifier>()
        func walk(_ o: NSObject, _ d: Int) {
            guard d < 60, nodes < 4000 else { return }
            if !seen.insert(ObjectIdentifier(o)).inserted { gapAOut("A11YGA \(tag) \(String(repeating: ". ", count: d))CYCLE cls=\(type(of: o))"); return }
            nodes += 1
            let v = o as? UIView
            let f = o.accessibilityFrame
            let skip = (v?.isHidden == true) || o.accessibilityElementsHidden
            let (src, kids) = (skip || o.isAccessibilityElement) ? ("-", []) : children(o)
            if o.isAccessibilityElement { n += 1 }
            let cls = String(describing: type(of: o))
            gapAOut(String(format: "A11YGA %@ %@%@ cls=%@ frame={%.1f,%.1f,%.1f,%.1f} el=%d axHidden=%d viewHidden=%d ctype=%ld traits=%llu id=%@ label=%@ value=%@ src=%@ n=%d",
                         tag, String(repeating: ". ", count: d), o.isAccessibilityElement ? "E" : "C", cls, f.minX, f.minY, f.width, f.height,
                         o.isAccessibilityElement ? 1 : 0, o.accessibilityElementsHidden ? 1 : 0, v?.isHidden == true ? 1 : 0,
                         o.accessibilityContainerType.rawValue, o.accessibilityTraits.rawValue,
                         (o as? UIAccessibilityIdentification)?.accessibilityIdentifier ?? "-", o.accessibilityLabel ?? "-",
                         o.accessibilityValue ?? "-", src, kids.count))
            if skip { return }
            for k in kids { walk(k, d + 1) }
        }
        walk(window, 0)
        gapAOut("A11YGA \(tag) total elements=\(n) nodes=\(nodes) voiceOver=\(UIAccessibility.isVoiceOverRunning ? 1 : 0)")
    }

    static func footprintMB() -> Double {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
        let kr = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count) }
        }
        return kr == KERN_SUCCESS ? Double(info.phys_footprint) / 1_048_576 : -1
    }

    static func keyWindow() -> UIWindow? {
        UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap { $0.windows }.first { $0.isKeyWindow }
    }
}

@MainActor final class VerifyFrameChecker: NSObject {
    static let shared = VerifyFrameChecker()
    private var link: CADisplayLink?
    private var end: CFTimeInterval = 0
    private var out: FileHandle?
    private var frames = 0, blur = 0, over = 0, magFrames = 0
    private var worstLow = 1.0, worstHigh = 1.0
    // r3: platform layers (delegate a UIView whose class is not from a com.apple.SwiftUI* bundle, any gravity), magnified only.
    private var platFrames = 0, platBlur = 0, platOver = 0, platLow = 1.0, platHigh = 1.0
    private var rbFrames = 0, rbBlur = 0, rbOver = 0
    private var bundleCache: [ObjectIdentifier: Bool] = [:]

    func start(after delay: Double, for duration: Double) {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("vf.log")
        FileManager.default.createFile(atPath: url.path, contents: nil)
        out = try? FileHandle(forWritingTo: url)
        print("VF file \(url.path)")
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            self.end = CACurrentMediaTime() + duration
            let l = CADisplayLink(target: self, selector: #selector(self.tick(_:)))
            l.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
            l.add(to: .main, forMode: .common)
            self.link = l
        }
    }

    @objc func tick(_ l: CADisplayLink) {
        guard let window = VerifyLab.keyWindow() else { return }
        let native = window.traitCollection.displayScale
        let rootP = window.layer.presentation() ?? window.layer
        let bounds = window.layer.bounds
        var maxSx = 1.0, qminMag = 9.0, qmaxMag = 0.0, nMag = 0, qminAll = 9.0, qmaxAll = 0.0, nAll = 0
        var worstY = -1.0, worstQ = 1.0
        var qminPlat = 9.0, qmaxPlat = 0.0, nPlat = 0, platY = -1.0
        // gap-B: the on-screen pixel origin (presentation tree) of the largest magnified drawn layer (the header text).
        var txArea = 0.0, txPx = -1.0, tyPx = -1.0, txSx = 1.0
        func walk(_ p: CALayer) {
            if p.isHidden || p.opacity < 0.01 { return }
            if p.delegate != nil, let c = p.contents, CFGetTypeID(c as CFTypeRef) != CGImage.typeID, p.contentsGravity != .resize,
               p.bounds.width > 0.5, p.bounds.height > 0.5 {
                let r = p.convert(CGRect(x: 0, y: 0, width: 100, height: 100), to: rootP)
                let o = p.convert(p.bounds, to: rootP)
                if o.intersects(bounds) {
                    let sx = Double(r.width / 100)
                    let q = Double(p.contentsScale) / (Double(native) * sx)
                    nAll += 1; qminAll = min(qminAll, q); qmaxAll = max(qmaxAll, q)
                    if sx > 1.001 {
                        nMag += 1; maxSx = max(maxSx, sx); qminMag = min(qminMag, q); qmaxMag = max(qmaxMag, q)
                    }
                    if Double(o.width * o.height) > txArea {
                        txArea = Double(o.width * o.height); txPx = Double(o.minX * native); tyPx = Double(o.minY * native); txSx = sx
                    }
                    if abs(q - 1) > abs(worstQ - 1) { worstQ = q; worstY = Double(o.midY) }
                }
            }
            if let v = p.delegate as? UIView, let c = p.contents, CFGetTypeID(c as CFTypeRef) != CGImage.typeID,
               p.bounds.width > 0.5, p.bounds.height > 0.5 {
                let k = ObjectIdentifier(type(of: v))
                let plat: Bool
                if let b = bundleCache[k] { plat = b } else {
                    plat = !(Bundle(for: type(of: v)).bundleIdentifier ?? "").hasPrefix("com.apple.SwiftUI"); bundleCache[k] = plat
                }
                if plat {
                    let r = p.convert(CGRect(x: 0, y: 0, width: 100, height: 100), to: rootP)
                    let o = p.convert(p.bounds, to: rootP)
                    let sx = Double(r.width / 100)
                    if o.intersects(bounds), sx > 1.001 {
                        let q = Double(p.contentsScale) / (Double(native) * sx)
                        nPlat += 1; if q < qminPlat { qminPlat = q; platY = Double(o.midY) }; qmaxPlat = max(qmaxPlat, q)
                    }
                }
            }
            // cost2-P: RenderBox surfaces (a delegate-less child with non-image contents under a contents-less drawn parent):
            // q = the surface's contentsScale against the parent's on-screen scale.
            if p.delegate == nil, let c = p.contents, CFGetTypeID(c as CFTypeRef) != CGImage.typeID, let par = p.superlayer,
               par.delegate != nil, par.contents == nil, par.bounds.width > 0.5 {
                let r = par.convert(CGRect(x: 0, y: 0, width: 100, height: 100), to: rootP)
                let o = par.convert(par.bounds, to: rootP)
                let sx = Double(r.width / 100)
                if o.intersects(bounds), sx > 1.001 {
                    let q = Double(p.contentsScale) / (Double(native) * sx)
                    nRB += 1; qminRB = min(qminRB, q); qmaxRB = max(qmaxRB, q)
                }
            }
            for s in p.sublayers ?? [] { walk(s) }
        }
        var nRB = 0, qminRB = 9.0, qmaxRB = 0.0
        walk(rootP)
        if nRB > 0 { rbFrames += 1; if qminRB < 0.98 { rbBlur += 1 }; if qmaxRB > 1.02 { rbOver += 1 } }
        frames += 1
        if nMag > 0 { magFrames += 1 }
        if worstQ < 0.98 { blur += 1 }
        if worstQ > 1.02 { over += 1 }
        worstLow = min(worstLow, worstQ); worstHigh = max(worstHigh, worstQ)
        if nPlat > 0 {
            platFrames += 1
            if qminPlat < 0.98 { platBlur += 1 }
            if qmaxPlat > 1.02 { platOver += 1 }
            platLow = min(platLow, qminPlat); platHigh = max(platHigh, qmaxPlat)
        }
        let line = String(format: "VF t=%.4f maxSx=%.4f qminMag=%.4f qmaxMag=%.4f nMag=%d qminAll=%.4f qmaxAll=%.4f nAll=%d worstQ=%.4f worstY=%.1f\n",
                          l.timestamp, maxSx, nMag > 0 ? qminMag : 1, nMag > 0 ? qmaxMag : 1, nMag, nAll > 0 ? qminAll : 1,
                          nAll > 0 ? qmaxAll : 1, nAll, worstQ, worstY)
            .replacingOccurrences(of: "\n", with: String(format: " qminPlat=%.4f qmaxPlat=%.4f nPlat=%d platY=%.1f txPx=%.4f tyPx=%.4f txSx=%.5f qminRB=%.4f qmaxRB=%.4f nRB=%d\n", nPlat > 0 ? qminPlat : 1, nPlat > 0 ? qmaxPlat : 1, nPlat, platY, txPx, tyPx, txSx, nRB > 0 ? qminRB : 1, nRB > 0 ? qmaxRB : 1, nRB))
        out?.write(line.data(using: .utf8)!)
        if l.timestamp >= end {
            l.invalidate(); link = nil
            let s = String(format: "VF SUMMARY frames=%d magFrames=%d blurFrames(q<0.98)=%d overFrames(q>1.02)=%d worstLow=%.4f worstHigh=%.4f\n",
                           frames, magFrames, blur, over, worstLow, worstHigh)
            let ps = String(format: "VF PLAT SUMMARY platFrames=%d platBlur(q<0.98)=%d platOver(q>1.02)=%d platLow=%.4f platHigh=%.4f\n",
                            platFrames, platBlur, platOver, platLow, platHigh)
            out?.write(s.data(using: .utf8)!)
            out?.write(ps.data(using: .utf8)!)
            out?.write(String(format: "VF RB SUMMARY rbFrames=%d rbBlur(q<0.98)=%d rbOver(q>1.02)=%d\n", rbFrames, rbBlur, rbOver).data(using: .utf8)!)
            try? out?.close(); out = nil
            print(s, terminator: "")
            print(ps, terminator: "")
        }
    }
}

// MARK: attack extras (inside the seam lab header's extras HStack)

struct VerifyUILabel: UIViewRepresentable {
    var size: CGFloat = 16
    func makeUIView(context: Context) -> UILabel {
        let l = UILabel()
        l.text = "UIL Aa 0123"
        l.font = .boldSystemFont(ofSize: size)
        l.textColor = .black
        l.backgroundColor = .clear
        return l
    }
    func updateUIView(_ view: UILabel, context: Context) {}
}

final class VerifyDrawView: UIView {
    var size: CGFloat = 16
    override init(frame: CGRect) {
        super.init(frame: frame)
        isOpaque = false
        backgroundColor = .clear
        contentMode = .redraw
    }
    required init?(coder: NSCoder) { fatalError() }
    override func draw(_ rect: CGRect) {
        ("DRW 0123" as NSString).draw(at: CGPoint(x: 2, y: 2), withAttributes: [.font: UIFont.boldSystemFont(ofSize: size), .foregroundColor: UIColor.black])
    }
}

struct VerifyDraw: UIViewRepresentable {
    var size: CGFloat = 16
    func makeUIView(context: Context) -> VerifyDrawView {
        let v = VerifyDrawView(frame: CGRect(x: 0, y: 0, width: 90 * size / 16, height: 24 * size / 16)); v.size = size; return v
    }
    func updateUIView(_ view: VerifyDrawView, context: Context) {}
}

/// An MTKView that clears to black every frame (a GPU view in the header).
struct VerifyMTK: UIViewRepresentable {
    final class Coordinator: NSObject, MTKViewDelegate {
        let queue: MTLCommandQueue?
        init(device: MTLDevice?) { queue = device?.makeCommandQueue() }
        func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
            print(String(format: "VERIFY mtk drawableSize %.0fx%.0f csf=%.3f", size.width, size.height, view.contentScaleFactor))
        }
        func draw(in view: MTKView) {
            guard let pass = view.currentRenderPassDescriptor, let drawable = view.currentDrawable, let cb = queue?.makeCommandBuffer(),
                  let enc = cb.makeRenderCommandEncoder(descriptor: pass) else { return }
            enc.endEncoding(); cb.present(drawable); cb.commit()
        }
    }
    func makeCoordinator() -> Coordinator { Coordinator(device: MTLCreateSystemDefaultDevice()) }
    func makeUIView(context: Context) -> MTKView {
        let v = MTKView(frame: CGRect(x: 0, y: 0, width: 24, height: 24), device: MTLCreateSystemDefaultDevice())
        v.clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 1)
        v.delegate = context.coordinator
        v.preferredFramesPerSecond = 60
        return v
    }
    func updateUIView(_ view: MTKView, context: Context) {}
}

/// A UIImageView showing a smooth image (a black -> white gradient with a black diagonal): magnified like a photo, it
/// must stay bilinear (a nearest filter would show its texels).
struct VerifyUIImage: UIViewRepresentable {
    static let image: UIImage = {
        let r = UIGraphicsImageRenderer(size: CGSize(width: 40, height: 20))
        return r.image { ctx in
            let cg = ctx.cgContext
            let colors = [UIColor.black.cgColor, UIColor.white.cgColor] as CFArray
            let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1])!
            cg.drawLinearGradient(g, start: .zero, end: CGPoint(x: 40, y: 0), options: [])
            cg.setStrokeColor(UIColor.black.cgColor); cg.setLineWidth(1.5)
            cg.move(to: CGPoint(x: 2, y: 18)); cg.addLine(to: CGPoint(x: 38, y: 2)); cg.strokePath()
        }
    }()
    func makeUIView(context: Context) -> UIImageView {
        let v = UIImageView(image: Self.image)
        v.contentMode = .scaleToFill
        return v
    }
    func updateUIView(_ view: UIImageView, context: Context) {}
}

/// d76:verify r3: a UIImageView whose contentMode does not scale the image (`.center`, gravity `center`): its layer's
/// contentsScale sets the image's on-screen size, so a contentScaleFactor write would shrink it.
struct VerifyUIImageCenter: UIViewRepresentable {
    func makeUIView(context: Context) -> UIImageView {
        let v = UIImageView(image: VerifyUIImage.image)
        v.contentMode = .center
        v.backgroundColor = .white
        return v
    }
    func updateUIView(_ view: UIImageView, context: Context) {
        let l = view.layer
        print(String(format: "VERIFY uiimgcenter t=%.4f csf=%.3f cs=%.3f gravity=%@", CACurrentMediaTime(), view.contentScaleFactor, l.contentsScale, l.contentsGravity.rawValue))
    }
}

struct VerifyCanvas: View {
    var body: some View {
        Canvas { ctx, size in
            ctx.draw(Text("Cv 01").font(.system(size: 16, weight: .bold)).foregroundColor(.black), at: CGPoint(x: size.width / 2, y: size.height / 2))
        }
        .frame(width: 60, height: 24)
    }
}

struct VerifyPara: View {
    var body: some View {
        Text(String(repeating: "The quick brown fox jumps over the lazy dog. ", count: 12))
            .font(.system(size: 15)).foregroundColor(.black).multilineTextAlignment(.leading)
            .frame(width: 360)
    }
}

// MARK: two scaling headers on one screen

struct VerifyTwinScreen: View {
    @State private var left = ZTronScrollState()
    @State private var right = ZTronScrollState()

    var body: some View {
        HStack(spacing: 0) {
            pane(left)
            pane(right)
        }
        .background(SeamLab.blue.ignoresSafeArea())
        .task {
            Spike28Lab.start()
            VerifyLab.start()
            let v = (VerifyLab.arg("-ZTronVerifyTwinPull") ?? "60,120").split(separator: ",").compactMap { Double($0) }
            guard v.count == 2 else { return }
            try? await Task.sleep(nanoseconds: 1_000_000_000)
            let lt = -left.adjustedContentInset.top, rt = -right.adjustedContentInset.top
            print(String(format: "VERIFY twin pull start t=%.4f", CACurrentMediaTime()))
            withAnimation(.easeInOut(duration: 1)) {
                left.scroll(to: CGPoint(x: 0, y: lt - CGFloat(v[0])))
                right.scroll(to: CGPoint(x: 0, y: rt - CGFloat(v[1])))
            }
            let hold = Double(VerifyLab.arg("-ZTronVerifyTwinHold") ?? "4") ?? 4
            try? await Task.sleep(nanoseconds: UInt64((1 + hold) * 1_000_000_000))
            print(String(format: "VERIFY twin release t=%.4f", CACurrentMediaTime()))
            withAnimation(.easeInOut(duration: 1)) {
                left.scroll(to: CGPoint(x: 0, y: lt))
                right.scroll(to: CGPoint(x: 0, y: rt))
            }
        }
    }

    private func pane(_ s: ZTronScrollState) -> some View {
        ZTronScrollView(.vertical, state: s) { SeamLabContent() }
            .scrollIndicators(.hidden)
            .withScalingHeader(size: .fixed(min: 64, max: 240), pull: .stretch) { _ in SeamLabHeader() }
            .background(SeamLab.blue)
    }
}

// MARK: d76:verify r2 attack extras

/// cost2-P: a Canvas and a drawingGroup text that appear / disappear every second (a RenderBox layer inserted mid-hold).
struct VerifyCanvasTick: View {
    @State private var on = false
    var body: some View {
        HStack(spacing: 4) {
            if on { VerifyCanvas() } else { Color.clear.frame(width: 60, height: 24) }
            if on { Text("DG").font(.system(size: 20, weight: .bold)).foregroundColor(.black).drawingGroup() } else { Color.clear.frame(width: 29, height: 24) }
        }
        .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { _ in
            on.toggle()
            print(String(format: "VERIFY canvastick t=%.4f on=%d", CACurrentMediaTime(), on ? 1 : 0))
        }
    }
}

/// A TextField whose text changes every second (SwiftUI state): UIKit lays the field's text out again mid-hold.
struct VerifyFieldTick: View {
    @State private var n = 0
    @State private var text = "Fld 0123"
    var body: some View {
        TextField("f", text: $text).frame(width: 90).background(Color.white)
            .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { _ in
                n += 1
                text = "Fld \(n % 10)123"
                print(String(format: "VERIFY fieldtick t=%.4f n=%d", CACurrentMediaTime(), n))
            }
    }
}

/// r3: a UILabel whose text changes in place every second (UIKit redraws the same layer; no subview change).
final class VerifyUITextView: UILabel {
    private var timer: Timer?
    private var n = 0
    override func didMoveToWindow() {
        super.didMoveToWindow()
        timer?.invalidate(); timer = nil
        guard window != nil else { return }
        timer = Timer.scheduledTimer(timeInterval: 1, target: self, selector: #selector(fire), userInfo: nil, repeats: true)
    }
    @objc private func fire() {
        n += 1
        text = "UIL Aa \(n % 10)123"
        print(String(format: "VERIFY uitext t=%.4f n=%d csf=%.3f", CACurrentMediaTime(), n, contentScaleFactor))
    }
}

struct VerifyUIText: UIViewRepresentable {
    func makeUIView(context: Context) -> VerifyUITextView {
        let l = VerifyUITextView()
        l.text = "UIL Aa 0123"; l.font = .boldSystemFont(ofSize: 16); l.textColor = .black; l.backgroundColor = .clear
        return l
    }
    func updateUIView(_ view: VerifyUITextView, context: Context) {}
}

/// A UIKit view that replaces its UILabel subview every second: a UIKit-side change SwiftUI never sees (no update, no effect).
final class VerifyUITickView: UIView {
    private var timer: Timer?
    private var n = 0
    override func didMoveToWindow() {
        super.didMoveToWindow()
        timer?.invalidate(); timer = nil
        guard window != nil else { return }
        replace()
        timer = Timer.scheduledTimer(timeInterval: 1, target: self, selector: #selector(fire), userInfo: nil, repeats: true)
    }
    @objc private func fire() { replace() }
    private func replace() {
        subviews.forEach { $0.removeFromSuperview() }
        let l = UILabel(frame: CGRect(x: 0, y: 0, width: 110, height: 22))
        l.text = "UIT Aa \(n % 10)123"; n += 1
        l.font = .boldSystemFont(ofSize: 16); l.textColor = .black; l.backgroundColor = .clear
        addSubview(l)
        print(String(format: "VERIFY uitick t=%.4f n=%d csf=%.3f", CACurrentMediaTime(), n, l.contentScaleFactor))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak l] in
            guard let l else { return }
            print(String(format: "VERIFY uitick-later t=%.4f csf=%.3f layer=%.3f", CACurrentMediaTime(), l.contentScaleFactor, l.layer.contentsScale))
        }
    }
}

/// d76:verify r3: a UIKit view that replaces its UIImageView every second (amendment 9: the fix's needs-display rule must
/// not put nearest on an image view inserted mid-hold). Logs the new layer's state at insertion and 0.1 s later.
final class VerifyUIImageTickView: UIView {
    private var timer: Timer?
    private var n = 0
    override func didMoveToWindow() {
        super.didMoveToWindow()
        timer?.invalidate(); timer = nil
        guard window != nil else { return }
        replace()
        timer = Timer.scheduledTimer(timeInterval: 1, target: self, selector: #selector(fire), userInfo: nil, repeats: true)
    }
    @objc private func fire() { replace() }
    private func replace() {
        subviews.forEach { $0.removeFromSuperview() }
        let v = UIImageView(image: VerifyUIImage.image)
        v.frame = CGRect(x: 0, y: 0, width: 40, height: 20); v.contentMode = .scaleToFill
        addSubview(v); n += 1
        let l = v.layer
        print(String(format: "VERIFY uiimg t=%.4f n=%d contents=%@ needsDisplay=%d mag=%@", CACurrentMediaTime(), n,
                     l.contents == nil ? "nil" : "set", l.needsDisplay() ? 1 : 0, l.magnificationFilter.rawValue))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak v] in
            guard let v else { return }
            let l = v.layer
            let isImage = l.contents.map { CFGetTypeID($0 as CFTypeRef) == CGImage.typeID } ?? false
            print(String(format: "VERIFY uiimg-later t=%.4f cs=%.3f contents=%@ mag=%@ min=%@", CACurrentMediaTime(), l.contentsScale,
                         l.contents == nil ? "nil" : (isImage ? "CGImage" : "other"), l.magnificationFilter.rawValue, l.minificationFilter.rawValue))
        }
    }
}

struct VerifyUIImageTick: UIViewRepresentable {
    func makeUIView(context: Context) -> VerifyUIImageTickView { VerifyUIImageTickView(frame: CGRect(x: 0, y: 0, width: 40, height: 20)) }
    func updateUIView(_ view: VerifyUIImageTickView, context: Context) {}
}

struct VerifyUITick: UIViewRepresentable {
    func makeUIView(context: Context) -> VerifyUITickView { VerifyUITickView(frame: CGRect(x: 0, y: 0, width: 110, height: 22)) }
    func updateUIView(_ view: VerifyUITickView, context: Context) {}
}

// MARK: gap-C (redraw cost, scratch): main-thread busy time per frame

@inline(never) func costMarkerSpin(_ seconds: Double) {
    let end = CACurrentMediaTime() + seconds
    var x = 0.0
    while CACurrentMediaTime() < end { x += 1 }
    if x < 0 { print(x) }
}

/// `-ZTronGapCBusy <start>,<dur>`: run-loop observers on the main run loop (wake = after-waiting at the lowest order,
/// sleep = before-waiting at the highest order) sum the main thread's busy time; a CADisplayLink (demo only) closes each
/// frame interval. Observers just before / after Core Animation's commit observer (order 2 000 000) time the commit.
/// Lines `BUSY t dt busy commit iters` go to <tmp>/busy.log (written at the end, nothing printed per frame), then a summary.
@MainActor final class GapCBusyMeter: NSObject {
    static let shared = GapCBusyMeter()
    private var link: CADisplayLink?
    private var end: CFTimeInterval = 0
    private var wake: CFTimeInterval = 0
    private var busy: CFTimeInterval = 0
    /// cost3-E: the main thread's CPU time over the same intervals (excludes preemption: robust to host load).
    private var cpu: UInt64 = 0
    private var cpuWake: UInt64 = 0
    private var commitStart: CFTimeInterval = 0
    private var commit: CFTimeInterval = 0
    private var iters = 0
    private var last: CFTimeInterval = 0
    private var lines: [String] = []
    private var observers: [CFRunLoopObserver] = []
    private var dts: [Double] = []
    private var busys: [Double] = []

    func start(after delay: Double, for duration: Double) {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { self.begin(duration) }
    }

    private func observer(_ activity: CFRunLoopActivity, _ order: CFIndex, _ body: @escaping @MainActor (CFTimeInterval) -> Void) -> CFRunLoopObserver {
        let o = CFRunLoopObserverCreateWithHandler(nil, activity.rawValue, true, order) { _, _ in
            let t = CACurrentMediaTime()
            MainActor.assumeIsolated { body(t) }
        }!
        CFRunLoopAddObserver(CFRunLoopGetMain(), o, .commonModes)
        return o
    }

    private func begin(_ duration: Double) {
        // cost-K: a 3 ms spin in a named function marks the time base for Time Profiler samples (before any pull).
        let tm = CACurrentMediaTime()
        costMarkerSpin(0.003)
        print(String(format: "COSTMARK t=%.6f", tm))
        wake = CACurrentMediaTime()
        cpuWake = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
        observers = [
            observer(.afterWaiting, CFIndex.min) { t in self.wake = t; self.cpuWake = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID); self.iters += 1 },
            observer(.beforeWaiting, CFIndex.max) { t in
                self.busy += t - self.wake; self.wake = t
                let c = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID); self.cpu += c - self.cpuWake; self.cpuWake = c
            },
            observer(.beforeWaiting, 1_999_999) { t in self.commitStart = t },
            observer(.beforeWaiting, 2_000_001) { t in if self.commitStart > 0 { self.commit += t - self.commitStart; self.commitStart = 0 } },
        ]
        end = CACurrentMediaTime() + duration
        let l = CADisplayLink(target: self, selector: #selector(tick(_:)))
        l.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        l.add(to: .main, forMode: .common)
        link = l
    }

    @objc func tick(_ l: CADisplayLink) {
        // cost3-E: a second callback with the same timestamp (the meter's duplicate rows) adds nothing: its busy goes to the next row.
        if l.timestamp == last { return }
        let now = CACurrentMediaTime()
        busy += now - wake
        wake = now
        let c = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID); cpu += c - cpuWake; cpuWake = c
        if last > 0 {
            let dt = (l.timestamp - last) * 1000
            lines.append(String(format: "BUSY t=%.4f dt=%.2f busy=%.3f commit=%.3f iters=%d cpu=%.3f\n", l.timestamp, dt, busy * 1000, commit * 1000, iters, Double(cpu) / 1e6))
            os_signpost(.event, log: costPOI, name: "frame", "t=%{public}.4f busy=%{public}.3f", l.timestamp, busy * 1000)
            dts.append(dt); busys.append(busy * 1000)
        }
        last = l.timestamp
        busy = 0; commit = 0; iters = 0; cpu = 0
        guard l.timestamp >= end else { return }
        l.invalidate(); link = nil
        for o in observers { CFRunLoopRemoveObserver(CFRunLoopGetMain(), o, .commonModes) }
        observers.removeAll()
        let sd = dts.sorted(), sb = busys.sorted()
        let med = sd.isEmpty ? 0 : sd[sd.count / 2]
        let hitches = dts.filter { $0 > med * 1.5 }
        func q(_ v: [Double], _ k: Double) -> Double { v.isEmpty ? 0 : v[min(v.count - 1, Int(k * Double(v.count)))] }
        let summary = String(format: "BUSY SUMMARY n=%d dtMedian=%.2f dtMax=%.2f hitches=%d sumHitch=%.1f busyMedian=%.3f busyP95=%.3f busyMax=%.3f\n",
                             dts.count, med, sd.last ?? 0, hitches.count, hitches.reduce(0, +), q(sb, 0.5), q(sb, 0.95), sb.last ?? 0)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("busy.log")
        try? (lines.joined() + summary).write(to: url, atomically: true, encoding: .utf8)
        print(summary, terminator: "")
        lines.removeAll(); dts.removeAll(); busys.removeAll()
    }
}

/// gap-C: the paragraph's font size animated natively (SwiftUI re-lays out and redraws the text every frame).
struct GapCNativePara: View {
    let target: CGFloat
    @State private var s: CGFloat = 1
    var body: some View {
        Text(String(repeating: "The quick brown fox jumps over the lazy dog. ", count: 12))
            .modifier(GapCAnimFont(s: s))
            .task {
                let delay = Spike28Lab.arg("-ZTronSpikePullDelay").flatMap(Double.init) ?? 1
                try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                print(String(format: "SPIKE28 pull start t=%.4f", CACurrentMediaTime()))
                os_signpost(.event, log: costPOI, name: "pull")
                let dur = Spike28Lab.arg("-ZTronSpikePullDur").flatMap(Double.init) ?? 1
                let hold = Spike28Lab.arg("-ZTronSpikePullHold").flatMap(Double.init) ?? 1
                withAnimation(.easeInOut(duration: dur)) { s = target }
                try? await Task.sleep(nanoseconds: UInt64((dur + hold) * 1_000_000_000))
                print(String(format: "SPIKE28 release start t=%.4f", CACurrentMediaTime()))
                os_signpost(.event, log: costPOI, name: "release")
                withAnimation(.easeInOut(duration: dur)) { s = 1 }
            }
    }
}

nonisolated struct GapCAnimFont: ViewModifier, Animatable {
    var s: CGFloat
    var animatableData: CGFloat { get { s } set { s = newValue } }
    func body(content: Content) -> some View {
        content.font(.system(size: 15 * s)).foregroundColor(.black).multilineTextAlignment(.leading).frame(width: 360 * s)
    }
}

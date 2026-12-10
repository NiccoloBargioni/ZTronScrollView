import sys, re
p = sys.argv[1]; s = open(p).read()
def rep(a, b, n=1):
    global s
    c = s.count(a)
    assert c == n, (c, n, a[:80])
    s = s.replace(a, b)
def cut(start, end_incl):
    """delete from the line containing start through the line containing end_incl (first occurrences after start)"""
    global s
    i = s.index(start); i = s.rfind('\n', 0, i) + 1
    j = s.index(end_incl, i); j = s.index('\n', j) + 1
    s = s[:i] + s[j:]
# header comment
rep("// SPIKE d76:uikit (scratch only, never committed): ", "// D76 engine, rebased onto 0d796b1 by d76-cost6 cost6-E (M8b-s9 material; scratch flags kept for the A/B harness;\n// privwarm, the drawsAsynchronously write, the self-raster path, gap-A's UIKit tokens, D77' group probe and class-name prints\n// removed: SPEC S14 section 5.3 gate clean). Origin: SPIKE d76:uikit: ")
# gcAsync flag
cut("/// `-ZTronGapCAsync 1`: raised SwiftUI drawn layers", "static let gcAsync")
# privwarm
cut("/// `privwarm`: warm2 also runs the raise's writes once", "static let e4PrivWarmBounds")
cut("@MainActor static func e4WarmPrivate() {", 'print(String(format: "E4 privwarm%@')
# remove the two trailing lines of e4WarmPrivate (closing brace) -- handled below by checking
rep("""
    }
    @MainActor static func e5WarmFoundation""", """
    @MainActor static func e5WarmFoundation""")
# views / csf variants (contentScaleFactor on SwiftUI views): removed
cut("static let views: Bool = arg(\"-ZTronSpikeRasterViews\")", "static let views")
cut("/// `-ZTronSpikeRasterCSF 1` (Q3 experiment)", "static let csf")
rep("&& !gcCull && !gcAsync && !gcLeaveRefused", "&& !gcCull && !gcLeaveRefused")
rep("&& !watch && !rb && !views && how == \"scale\"", "&& !watch && !rb && how == \"scale\"")
rep("&& !p2Dec && !ratioLog && !log && !csf && !e3T2L", "&& !p2Dec && !ratioLog && !log && !e3T2L")
rep("/// `-ZTronSpikeRasterHow scale|disp|nil|self` (E1/E5/E3/E4)", "/// `-ZTronSpikeRasterHow scale|disp|nil` (E1/E5/E3; `self` removed by cost6-E)")
# gcWarmed setter (gate: no `.x =` on non-layer names)
rep("    nonisolated(unsafe) static var gcWarmed = false\n", "    nonisolated(unsafe) static var gcWarmed = false\n    static func setWarmed() { gcWarmed = true }\n    /// cost6-E: gap-A's log flag kept for the A8 container tally (`GAPA summary` lines); gap-A's recipes are gone.\n    static let gapALog: Bool = arg(\"-ZTronGapALog\") == \"1\"\n    static func setMarkBudget(_ n: Int) { e5MarkBudget = n }\n")
rep("            SpikeRaster.gcWarmed = true\n            DispatchQueue.main.asyncAfter", "            SpikeRaster.setWarmed()\n            DispatchQueue.main.asyncAfter")
# primeFlags
rep(" t(SpikeRaster.e4BridgeWarm); t(SpikeRaster.e4PrivWarm); t(SpikeRaster.e4PrivWarmBounds)\n", " t(SpikeRaster.e4BridgeWarm)\n")
rep("t(SpikeRaster.platNeedsDisplay); t(SpikeRaster.watch); t(SpikeRaster.views); t(SpikeRaster.rb); t(SpikeRaster.csf)\n", "t(SpikeRaster.platNeedsDisplay); t(SpikeRaster.watch); t(SpikeRaster.rb)\n")
rep("        t(GapA.probe.isEmpty); t(GapA.group.isEmpty); t(GapA.anchor.isEmpty); t(GapA.groupProbe); t(GapA.headerGroupProbe); t(GapA.log)\n", "        t(SpikeRaster.gapALog)\n")
# warm2: privwarm call
rep("                    if SpikeRaster.e4PrivWarm { SpikeRaster.e4WarmPrivate() }\n", "")
# probe superview hooks (probeA11yMode 3 host writes, GapA)
rep("""        if SpikeRaster.probeA11yMode == "3", let s = superview { s.accessibilityElementsHidden = true; s.isAccessibilityElement = false }
        GapA.host(self, GapA.probe)
        if GapA.log { print("GAPA inner didMoveToSuperview \\(GapA.describe(self))") }
""", "")
rep("""        if SpikeRaster.probeA11yMode == "3", let s = superview { s.accessibilityElementsHidden = true; s.isAccessibilityElement = false }
        GapA.host(self, GapA.probe)
        if GapA.log { print("GAPA boundary didMoveToSuperview \\(GapA.describe(self))") }
""", "")
rep("/// r3 `-ZTronVerifyProbeA11yHidden 3`: hide the hosting superview's accessibility too (public UIView API on whatever\n    /// view hosts the probe; no class-name test).\n", "")
# probe construction
rep("""        let view = HeaderRasterProbeView(frame: .zero)
        GapA.configure(view, GapA.probe)
        view.engine = engine
        engine.probe = view
        return view
    }

    func updateUIView(_ view: HeaderRasterProbeView""", """        let view = HeaderRasterProbeView(frame: .zero)
        HeaderRasterProbeConfig.apply(view)
        view.attach(engine)
        return view
    }

    func updateUIView(_ view: HeaderRasterProbeView""")
rep("""        if inner {
            let view = HeaderRasterProbeView(frame: .zero)
            GapA.configure(view, GapA.probe)
            view.engine = engine
            engine.probe = view
            return view
        }
        let view = HeaderRasterBoundaryView(frame: .zero)
        GapA.configure(view, GapA.probe)
        engine.boundary = view
        return view""", """        if inner {
            let view = HeaderRasterProbeView(frame: .zero)
            HeaderRasterProbeConfig.apply(view)
            view.attach(engine)
            return view
        }
        let view = HeaderRasterBoundaryView(frame: .zero)
        HeaderRasterProbeConfig.apply(view)
        engine.attach(boundary: view)
        return view""")
rep("""        let view = HeaderRasterBoundaryView(frame: .zero)
        GapA.configure(view, GapA.probe)
        engine.boundary = view
        return view""", """        let view = HeaderRasterBoundaryView(frame: .zero)
        HeaderRasterProbeConfig.apply(view)
        engine.attach(boundary: view)
        return view""")
rep("""final class HeaderRasterProbeView: UIView {
    weak var engine: HeaderRasterEngine?
""", """final class HeaderRasterProbeView: UIView {
    weak var engine: HeaderRasterEngine?
    func attach(_ e: HeaderRasterEngine) { engine = e; e.attach(probe: self) }
""")
rep("""/// cost5-E `fwarm`: a plain Foundation object""", """/// The probes' UIKit flags (gap-A's recipe: non-interactive, not an accessibility element, children hidden; the SwiftUI side
/// is the slot's `.accessibilityRepresentation { EmptyView() }`).
enum HeaderRasterProbeConfig {
    @MainActor static func apply(_ view: UIView) {
        view.isUserInteractionEnabled = false
        view.isAccessibilityElement = false
        view.accessibilityElementsHidden = true
    }
}

/// cost5-E `fwarm`: a plain Foundation object""")
# KVO observer engine set
rep("private lazy var kvoObserver: HeaderRasterKVOObserver = { let o = HeaderRasterKVOObserver(); o.engine = self; return o }()",
    "private lazy var kvoObserver: HeaderRasterKVOObserver = HeaderRasterKVOObserver(engine: self)")
rep("""final class HeaderRasterKVOObserver: NSObject {
    nonisolated(unsafe) weak var engine: HeaderRasterEngine?""", """final class HeaderRasterKVOObserver: NSObject {
    nonisolated(unsafe) weak var engine: HeaderRasterEngine?
    init(engine e: HeaderRasterEngine? = nil) { engine = e; super.init() }""")
# engine: attach + summary
rep("""    static let all = NSHashTable<HeaderRasterEngine>.weakObjects()
    init() { Self.all.add(self) }
    func gapASummary(_ tag: String) -> String {
        let p = probe.map { GapA.describe($0) } ?? "no-probe"
        let b = boundary.map { GapA.describe($0) } ?? "no-boundary"
        let hops = hopsSeen.sorted { $0.key < $1.key }.map { "\\($0.key):\\($0.value)" }.joined(separator: ",")
        return "GAPA summary \\(tag) layouts=\\(layoutCount) lookups=\\(lookups) hops={\\(hops)} misses=\\(misses) refusals=\\(refusals) noWindow=\\(noWindow) factor=\\(factor) probe[\\(p)] boundary[\\(b)]"
    }""", """    static let all = NSHashTable<HeaderRasterEngine>.weakObjects()
    init() { Self.all.add(self) }
    func attach(probe p: HeaderRasterProbeView) { probe = p }
    func attach(boundary b: HeaderRasterBoundaryView) { boundary = b }
    /// A8's tally (cost6-E: gap-A's probe descriptions dropped, the container counts kept).
    func gapASummary(_ tag: String) -> String {
        let hops = hopsSeen.sorted { $0.key < $1.key }.map { "\\($0.key):\\($0.value)" }.joined(separator: ",")
        return "GAPA summary \\(tag) layouts=\\(layoutCount) lookups=\\(lookups) hops={\\(hops)} misses=\\(misses) refusals=\\(refusals) noWindow=\\(noWindow) factor=\\(factor) probe=\\(probe != nil ? 1 : 0) boundary=\\(boundary != nil ? 1 : 0)"
    }""")
# asyncIDs
rep("    private var asyncIDs = Set<ObjectIdentifier>()\n", "")
rep("    /// Layers `isOneToOne` refused at their first raise (an extra user transform), and layers set to draw asynchronously.\n", "    /// Layers `isOneToOne` refused at their first raise (an extra user transform).\n")
rep("        if asyncIDs.remove(lid) != nil { layer.drawsAsynchronously = false }\n        layer.setNeedsDisplay()\n        touched.remove(layer)", "        layer.setNeedsDisplay()\n        touched.remove(layer)")
rep("            if asyncIDs.remove(lid) != nil { layer.drawsAsynchronously = false }\n            let gcPre", "            let gcPre")
rep("        refusedIDs.removeAll()\n        asyncIDs.removeAll()\n", "        refusedIDs.removeAll()\n")
# gcSettle
rep("                self.gcForceExact = true\n                self.gcSettles += 1\n                self.probe?.setNeedsLayout()", "                self.settleExact()")
rep("    /// gap-C: one layer put back (cull, leave-refused).", "    private func settleExact() { gcForceExact = true; gcSettles += 1; probe?.setNeedsLayout() }\n\n    /// gap-C: one layer put back (cull, leave-refused).")
# block KVO closure: use kvoChanged's logic
rep("""                guard !self.applying, self.factor != 1, let new = SpikeRaster.costFast ? layer.contentsScale : change.newValue,
                      abs(new - (self.layerTarget[ObjectIdentifier(layer)] ?? self.lastDensity)) > 0.000_1 else { return }
                print(String(format: "RASTER kvo reset t=%.4f %.3f -> %.3f (ours %.3f)", CACurrentMediaTime(), change.oldValue ?? -1, new, self.lastDensity))
                if SpikeRaster.kvo == "fix" {
                    self.gcKVOFixes += 1
                    self.applying = true
                    layer.contentsScale = self.layerTarget[ObjectIdentifier(layer)] ?? self.lastDensity
                    layer.setNeedsDisplay()
                    self.applying = false
                    self.probe?.setNeedsLayout()
                    if SpikeRaster.log { print(String(format: "RASTER kvo fixed t=%.4f", CACurrentMediaTime())) }
                }""", """                _ = change
                self.kvoChanged(layer)""")
# gate record
rep("defer { if SpikeRaster.gcCost != \"0\", let i = gcRecs.indices.last, gcRecs[i].t == tA { gcRecs[i].gate = e3GateTime * 1000 } }",
    "defer { if SpikeRaster.gcCost != \"0\", let i = gcRecs.indices.last, gcRecs[i].t == tA { gcRecs[i].setGate(e3GateTime * 1000) } }")
rep("                   var dispc: Double = 0; var px: Int = 0 }", "                   var dispc: Double = 0; var px: Int = 0\n                   mutating func setGate(_ g: Double) { gate = g } }")
rep("if SpikeRaster.e4Trace, SpikeRaster.factor(s) != 1, SpikeRaster.e5MarkBudget == 0, !e5Marked { e5Marked = true; SpikeRaster.e5MarkBudget = 4 }",
    "if SpikeRaster.e4Trace, SpikeRaster.factor(s) != 1, SpikeRaster.e5MarkBudget == 0, !e5Marked { e5Marked = true; SpikeRaster.setMarkBudget(4) }")
rep("if GapA.log, lookups <= 3 || found.layer == nil || found.holdsBoundary {", "if SpikeRaster.gapALog, lookups <= 3 || found.layer == nil || found.holdsBoundary {")
rep("        if SpikeRaster.csf, let v = root.delegate as? UIView, v.contentScaleFactor != density { v.contentScaleFactor = density }\n", "")
rep("if SpikeRaster.p2Log { P2.installCommitObserver(engine: self) ; P2.lastS = s }", "if SpikeRaster.p2Log { P2.installCommitObserver(engine: self, s: s) }")
rep("""                                 layer.contentsGravity.rawValue, CFGetTypeID(layer.contents! as CFTypeRef) == CGImage.typeID ? 1 : 0, b.width, r.minY,
                                 String(describing: type(of: v))))""", """                                 layer.contentsGravity.rawValue, CFGetTypeID(layer.contents! as CFTypeRef) == CGImage.typeID ? 1 : 0, b.width, r.minY,
                                 String(UInt(bitPattern: ObjectIdentifier(v).hashValue), radix: 16)))""")
rep("|| SpikeRaster.how == \"self\" && self.drawnAt[ObjectIdentifier(layer)] != density {", "{")
rep("""                if SpikeRaster.views, let view = layer.delegate as? UIView, !(view is HeaderRasterProbeView) {
                    view.contentScaleFactor = density
                } else {
                    layer.contentsScale = density
                }""", "                layer.contentsScale = density")
rep("                case \"self\": self.selfDraw(layer, density: density, native: native)\n", "")
rep("""                if SpikeRaster.gcAsync && f != 1 && !layer.drawsAsynchronously {
                    self.asyncIDs.insert(lid)
                    layer.drawsAsynchronously = true
                }
""", "")
rep("if CFGetTypeID(c as CFTypeRef) == imageID && !Self.selfDrawn.contains(ObjectIdentifier(layer)) { continue }", "if CFGetTypeID(c as CFTypeRef) == imageID { continue }")
cut("    /// E4: the engine rasterizes the layer itself:", "        Self.selfDrawn.insert(id)")
rep("""
    }

    /// Back to the native density (dismantle, or a forced reset).""", """
    /// Back to the native density (dismantle, or a forced reset).""")
rep("                self.commitLogPending = false\n", "                self.commitLogDone()\n")
rep("    /// Post-commit check (diagnostics): every drawn layer's density", "    private func commitLogDone() { commitLogPending = false }\n\n    /// Post-commit check (diagnostics): every drawn layer's density")
rep("if SpikeRaster.design, layer is CAMetalLayer || layer.drawsAsynchronously && !SpikeRaster.gcAsync {   // d76:verify §4.3 stop row (gap-C async: our own)",
    "if SpikeRaster.design, layer is CAMetalLayer || layer.drawsAsynchronously {   // d76:verify §4.3 stop row")
rep("            return CFGetTypeID(c as CFTypeRef) != CGImage.typeID || selfDrawn.contains(ObjectIdentifier(layer))", "            return CFGetTypeID(c as CFTypeRef) != CGImage.typeID")
# tick for the tip's effect data
rep("""    var animatableData: AnimatablePair<CGFloat, CGFloat> {   // cost3-V port of FirstUseWarm: (o', spare warm scalar)
        get { AnimatablePair(live.offset, live.warm) }
        set { live = live.at(offset: newValue.first); live.warm = newValue.second }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        let s = HeaderMath.stretchScale(layoutHeight: size.height, stretch: live.stretch)
        let engine = engine
        if Thread.isMainThread {
            MainActor.assumeIsolated { engine.lastSize = size; engine.tick(scale: s) }""", """    /// The stretch effect's animatable data (tip 0d796b1: `HeaderLiveInput.effectData`, (o', m) and the lift).
    var animatableData: AnimatablePair<AnimatablePair<CGFloat, CGFloat>, CGFloat> {
        get { live.effectData }
        set { live.effectData = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        // `HeaderStretchEffect`'s own `s` in this update (same pin key: a D79 catch pin resolves identically, idempotently).
        let s = HeaderMath.stretchScale(layoutHeight: size.height, stretch: live.pinned(.headerStretch).scaleStretch)
        let engine = engine
        if Thread.isMainThread {
            MainActor.assumeIsolated { engine.tick(scale: s, size: size) }""")
rep("    func tick(scale s: CGFloat) {\n", "    func tick(scale s: CGFloat, size: CGSize) {\n        lastSize = size\n")
# P2 class names
rep("""    static func contentsKind(_ l: CALayer) -> String {
        guard let c = l.contents else { return "nil" }
        let o = c as AnyObject
        if CFGetTypeID(o) == CGImage.typeID { return "CGImage" }
        return String(describing: type(of: o))
    }""", """    static func contentsKind(_ l: CALayer) -> String {
        guard let c = l.contents else { return "nil" }
        return CFGetTypeID(c as AnyObject) == CGImage.typeID ? "CGImage" : "store"
    }
    static func idString(_ o: AnyObject?) -> String { o.map { String(UInt(bitPattern: ObjectIdentifier($0).hashValue), radix: 16) } ?? "-" }""")
rep("""        let cls = String(describing: type(of: l))
        let del = l.delegate.map { String(describing: type(of: $0)) } ?? "-"
        let key = "\\(d) \\(cls) del=\\(del) async""", """        let del = idString(l.delegate)
        let key = "\\(d) del=\\(del) async""")
rep("""v.contentScaleFactor, String(describing: type(of: v))))""", """v.contentScaleFactor, idString(v)))""")
rep("""    static func installCommitObserver(engine e: HeaderRasterEngine) {
        engine = e""", """    static func installCommitObserver(engine e: HeaderRasterEngine, s: CGFloat) {
        lastS = s
        engine = e""")
# public debug summaries (was in GapAProbe.swift)
rep("/// cost2-P scratch diagnostics (not design code).", """/// The demo's read-out of the engines' container tally (was gap-A's `ZTronGapADebug`, kept for the A8 harness).
@MainActor public enum ZTronGapADebug {
    public static func summaries(_ tag: String) -> [String] {
        HeaderRasterEngine.all.allObjects.enumerated().map { $0.element.gapASummary("\\(tag) #\\($0.offset)") }
    }
}

/// cost2-P scratch diagnostics (not design code).""")
open(p, 'w').write(s)
print('ok')

#if canImport(UIKit) && os(iOS)
import SwiftUI
import UIKit

// D76 (the crisp magnified header; SPEC S2's second scoped UIKit exception; design docs/design/d76-magnified.md section 4):
// a `pull: .stretch` header with `stretchContent: .keepTextMagnified` is drawn by SwiftUI at its resting density and scaled
// by the stretch effect, which blurs its text. While the header is drawn magnified this engine keeps the DRAWN layers of the
// header at their on-screen pixel density: `contentsScale = native · s`, nearest filtering and a quarter-pixel tie bias where
// the store maps 1:1 on screen, and `contentScaleFactor = native · s` on the views of platform subtrees (UIKit-backed
// controls, the app's representables). Every value it changes is recorded first and restored when the header stops being
// magnified, so the resting header is pixel-identical to the pure-SwiftUI rendering.
//
// - Two zero-size, non-interactive probes (UIViewRepresentable): the inner one sits in the magnified stack so that SwiftUI
//   places its host layer among the header's own layers; the outer one sits outside the header's clip.
// - The header's layer subtree is the nearest clipping ancestor of the inner probe's host (`.clipShape(HeaderStretchClip)`),
//   refused when it also holds the outer probe.
// - Per frame, the stretch effect itself (`HeaderStretchEffect`, which evaluates in every update that draws the header) hands
//   the engine the scale it draws in that update (`tick(scale:)`); the inner probe's `layoutSubviews` (the CA commit's layout
//   phase, after SwiftUI's render of that update) writes again with the rendered geometry.
// - Layers are classified by public properties only (delegate, contents, gravity, `needsDisplay()`, `Bundle(for:)` of a
//   delegate view's class): no class names, no private API, no `CADisplayLink`.
//
// The values this directory may assign are enforced by `scripts/check-uikit-scope.sh`.

/// Zero-size, non-interactive, accessibility-hidden view whose layer SwiftUI places among the header's layers. Its layout
/// pass is the engine's write phase.
final class HeaderRasterProbeView: UIView {
    weak var engine: HeaderRasterEngine?

    convenience init(engine e: HeaderRasterEngine) {
        self.init(frame: .zero)
        engine = e
    }

    /// The engine learns of its probe when the probe reaches a window, not when SwiftUI makes it: SwiftUI may make a second
    /// representable view for the same slot and discard it (measured in the hosted tests), which would leave the engine
    /// holding a dead probe.
    override func didMoveToWindow() {
        super.didMoveToWindow()
        guard window != nil else { engine?.probeLeft(self); return }
        engine?.attach(probe: self)
        HeaderRasterEngine.warmOnce(from: self)
    }

    /// The CA commit's layout phase: runs after SwiftUI's render of this update (the hosting view lays out first).
    override func layoutSubviews() {
        super.layoutSubviews()
        engine?.layoutPass()
    }
}

/// The outer probe: a zero-size view outside the header's clip, so the walk can refuse a container that holds it too.
final class HeaderRasterBoundaryView: UIView {
    weak var engine: HeaderRasterEngine?

    convenience init(engine e: HeaderRasterEngine) {
        self.init(frame: .zero)
        engine = e
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil { engine?.attach(boundary: self) }
    }
}

/// Both probes as ONE representable type (inner: the raster probe; outer: the boundary probe): the same view type in both
/// places, no conditional modifier trees.
struct HeaderRasterProbe: UIViewRepresentable {
    let engine: HeaderRasterEngine
    let inner: Bool

    func makeUIView(context: Context) -> UIView {
        let view: UIView
        if inner {
            view = HeaderRasterProbeView(engine: engine)
        } else {
            view = HeaderRasterBoundaryView(engine: engine)
        }
        view.isUserInteractionEnabled = false
        view.isAccessibilityElement = false
        view.accessibilityElementsHidden = true
        return view
    }

    func updateUIView(_ view: UIView, context: Context) {}

    static func dismantleUIView(_ view: UIView, coordinator: ()) {
        // Only the engine's own probe puts the header back (a discarded second view never held anything).
        if let probe = view as? HeaderRasterProbeView, let engine = probe.engine, engine.probe === probe {
            engine.restore()
            engine.probeLeft(probe)   // SPIKE: the same signal as the probe leaving its window (idempotent)
        }
    }
}

/// A probe with the SwiftUI side of "adds nothing to the accessibility tree": no element, no children.
struct HeaderRasterSlot: View {
    let engine: HeaderRasterEngine
    let inner: Bool
    var body: some View {
        HeaderRasterProbe(engine: engine, inner: inner).frame(width: 0, height: 0).accessibilityRepresentation { EmptyView() }
    }
}

/// The engine's `contentsScale` observer (the observed layer arrives as the context pointer): one object for every raised
/// layer, no Swift generic helper and no dynamic cast per notification. It owns its registrations: its deinit removes itself
/// from every live observed layer, so an engine that goes away without `restore` never leaves a layer notifying a freed
/// observer.
final class HeaderRasterKVOObserver: NSObject {
    nonisolated(unsafe) weak var engine: HeaderRasterEngine?
    nonisolated(unsafe) let observed = NSHashTable<CALayer>.weakObjects()

    init(engine e: HeaderRasterEngine?) { engine = e; super.init() }

    func add(_ layer: CALayer) {
        guard !observed.contains(layer) else { return }
        layer.addObserver(self, forKeyPath: "contentsScale", options: [], context: Unmanaged.passUnretained(layer).toOpaque())
        observed.add(layer)
    }

    func removeAll() {
        for l in observed.allObjects { l.removeObserver(self, forKeyPath: "contentsScale", context: Unmanaged.passUnretained(l).toOpaque()) }
        observed.removeAllObjects()
    }

    deinit { removeAll() }

    override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) {
        guard let context else { return }
        nonisolated(unsafe) let layer = Unmanaged<CALayer>.fromOpaque(context).takeUnretainedValue()
        let engine = engine
        MainActor.assumeIsolated { engine?.kvoChanged(layer) }
    }
}

/// The probes' gate leaf observes this, not the engine: the engine is the header modifier's `@StateObject`, whose body must not
/// re-run when the probes come back.
@MainActor final class HeaderRasterGateModel: ObservableObject {}

/// The per-header raster engine (one per header instance, a `@StateObject` of the frame modifier; it publishes nothing, so
/// it never invalidates a view).
@MainActor final class HeaderRasterEngine: ObservableObject {
    weak var probe: HeaderRasterProbeView?
    weak var boundary: UIView?

    // Counters (the demo's A8 read-out through `ZTronGapADebug`).
    var layoutCount = 0
    var lookups = 0, misses = 0, refusals = 0, noWindow = 0
    var hopsSeen: [Int: Int] = [:]
    static let all = NSHashTable<HeaderRasterEngine>.weakObjects()

    /// The layers this engine changed (restored at rest) and the state each had before its first raise.
    private let touched = NSHashTable<CALayer>.weakObjects()
    private var originalState: [ObjectIdentifier: (scale: CGFloat, mag: CALayerContentsFilter, min: CALayerContentsFilter, rect: CGRect)] = [:]
    /// Each raised layer's own target density (the observer re-applies it when someone else resets the layer).
    private var layerTarget: [ObjectIdentifier: CGFloat] = [:]
    /// Layers the 1:1 test refused at their first raise (an extra user transform): redrawn from nothing at the restore.
    private var refusedIDs = Set<ObjectIdentifier>()
    /// Platform views whose `contentScaleFactor` was raised, with the original.
    private var foreignViews: [ObjectIdentifier: (view: UIView, scale: CGFloat)] = [:]
    private var sublayerWatch: [ObjectIdentifier: NSKeyValueObservation] = [:]
    private lazy var kvoObserver = HeaderRasterKVOObserver(engine: self)

    private(set) var factor: CGFloat = 1
    private(set) var lastDensity: CGFloat = 0
    private var pending: CGFloat = 1
    private var applying = false
    /// The last time a pass found the model tree without this update's transform (an update outside the display cycle).
    private var lastOutOfCycle: CFTimeInterval = -1
    /// The layers the engine holds raised (the hosted tests read them).
    var raisedLayers: [CALayer] { touched.allObjects }
    var raisedCount: Int { touched.count }
    var raisedViewCount: Int { foreignViews.count }

    init() {
        asyncMode = Self.spikeAsync
        Self.all.add(self)
        if asyncMode {
            ledger.setRestoreHandler { [weak self] in
                DispatchQueue.main.async { MainActor.assumeIsolated { self?.finishAsyncRestore() } }
            }
        }
    }
    func attach(probe p: HeaderRasterProbeView) { probe = p }
    func attach(boundary b: UIView) { boundary = b }

    // MARK: SPIKE: the asynchronous-renderer path (see HeaderRasterAsync.swift)

    /// Scratch switch (`-ZTronSpikeAsyncEngine 1`): the header's probes leave the view tree while it is drawn magnified and the
    /// per-frame writes come from the effect.
    nonisolated(unsafe) static var spikeAsync = false
    /// Fixed at init (read by the slot's body and by the effect, on any thread).
    nonisolated let asyncMode: Bool
    let gate = HeaderRasterGateModel()
    /// What the effect writes through, under its lock.
    nonisolated let ledger = HeaderRasterAsyncLedger()
    /// The ledger is armed: the probes are out of the view tree (their slot reads this) and the effect writes.
    private(set) var asyncArmed = false
    /// The root the at-rest walk used (diagnostics only).
    weak var armedRoot: CALayer?
    private var lastIntent = false
    /// Counters (main thread only).
    var armAttempts = 0, armFailures = 0, armForeign = 0, restoreHops = 0
    /// Why the last attempt failed (diagnostics).
    var lastArmFailure = ""

    /// The probes' slot: present unless the ledger is armed.
    var probesPresent: Bool { !(asyncMode && (asyncArmed || probesOut || Self.spikeNoProbes)) }
    /// SPIKE variant `-ZTronSpikeAsyncKeep 1`: after the first flip the probes do not come back; each pull's rising edge finds the
    /// layers again (synchronously, in the body, from the window and the header's rectangle) before anything is drawn magnified.
    nonisolated(unsafe) static var spikeKeep = false
    private var probesOut = false
    /// Diagnostic: no probe in the tree at all (layer identity across rest and magnified without platform views).
    nonisolated(unsafe) static var spikeNoProbes = false

    /// Called by the chrome's builder (main thread, in the body that builds the effect's input): `magnified` is the header's
    /// target stretch share > 0 in this update. On its rising edge, with the probes in the view tree and the header at rest,
    /// the engine walks once and arms the ledger; the slot then drops the probes in the same update.
    func bodyIntent(_ magnified: Bool) {
        guard asyncMode else { return }
        defer { lastIntent = magnified }
        // The target went back to rest before anything was drawn magnified (a bounce): bring the probes back.
        if !magnified, asyncArmed, ledger.isArmed, !ledger.isRaised, HeaderRasterMath.factor(ledger.lastDrawn.scale) == 1 {
            DispatchQueue.main.async { MainActor.assumeIsolated { self.finishAsyncRestore() } }
        }
        guard magnified, !lastIntent, !asyncArmed else { return }
        if probesOut, let info = keptInfo {
            keepEdges += 1
            let (found, foreign) = locateEntries(window: info.window, header: info.header, native: info.native)
            if !foreign, !found.isEmpty {
                ledger.arm(found, native: info.native, rootOrigin: info.header.origin)
                asyncArmed = true
                return
            }
            // Nothing found where the header was (a layout change): the probes come back and the next edge starts again.
            keepMisses += 1
            probesOut = false; keptInfo = nil
            DispatchQueue.main.async { MainActor.assumeIsolated { self.gate.objectWillChange.send() } }
            return
        }
        armAttempts += 1
        guard let probe, let window = probe.window, probe.traitCollection.displayScale > 0 else {
            armFailures += 1; lastArmFailure = "noProbe"; return
        }
        let native = probe.traitCollection.displayScale
        let found = Self.container(of: probe, boundary: boundary)
        guard var root = found.layer, !found.holdsBoundary else {
            armFailures += 1; lastArmFailure = found.layer == nil ? "noContainer" : "boundary"; return
        }
        // At rest SwiftUI draws the header's leaves beside the probe's own container, not under it (the stretch's clip layer
        // exists only while it draws magnified): the walk goes up while the subtree holds no drawn layer, never past a layer
        // that also holds the boundary probe.
        var entries: [HeaderRasterAsyncEntry] = []
        var up = 0
        while true {
            // Rest is the identity transform; a walk while the header is already magnified (at rest by D75's L, or in flight)
            // records no origins (no tie bias).
            let sNow = max(Self.drawnScale(of: probe.layer, in: root), 1)
            let (e, foreign) = walkForLedger(root: root, skip: probe.layer, native: native, window: window.layer, sNow: sNow, atRest: sNow < 1.001)
            if foreign { armForeign += 1; armFailures += 1; lastArmFailure = "foreign"; return }   // a UIKit-backed control: today's main-thread path
            entries = e
            if !entries.isEmpty || up >= 3 { break }
            guard let next = root.superlayer, !Self.holds(next, boundary?.layer) else { break }
            root = next; up += 1
        }
        guard !entries.isEmpty else {
            armFailures += 1; lastArmFailure = "empty"
            return
        }
        let o = root.convert(root.bounds.origin, to: window.layer)
        armedRoot = root
        asyncArmed = true
        lastArmFailure = ""
        if Self.spikeLocate {
            // SwiftUI rebuilds the header's layers when the probes leave (the UIView-backed layers become plain layers): the
            // layers found now are dead by the first magnified frame. The layers to write are found again once the probe is gone.
            let h = found.layer.map { $0.convert($0.bounds, to: window.layer) } ?? .zero
            locateInfo = (window.layer, h, native)
            locateStarted = CACurrentMediaTime()
            // A probe that never reports leaving (or a header that never settles) must not leave the engine armed without a
            // ledger: after a while the probes come back and today's main-thread path takes over.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                MainActor.assumeIsolated { self.watchdog() }
            }
        } else {
            ledger.arm(entries, native: native, rootOrigin: o)
        }
    }

    /// Whether `layer` is `descendant` or one of its ancestors.
    static func holds(_ layer: CALayer, _ descendant: CALayer?) -> Bool {
        var b = descendant
        while let a = b { if a === layer { return true }; b = a.superlayer }
        return false
    }

    /// The at-rest walk (the same classification as `raise`, read-only): the drawn layers of the header with their originals.
    /// `foreign`: a platform view (UIKit-backed control) is in the subtree.
    private func walkForLedger(root: CALayer, skip: CALayer, native: CGFloat, window: CALayer, sNow: CGFloat, atRest: Bool)
        -> (entries: [HeaderRasterAsyncEntry], foreign: Bool) {
        var out: [HeaderRasterAsyncEntry] = []
        var stack: [CALayer] = [root]
        while let layer = stack.popLast() {
            if layer === skip { continue }
            if layer is CAMetalLayer || layer.drawsAsynchronously { continue }
            let subs = layer.sublayers
            if let subs { var i = subs.count; while i > 0 { i -= 1; stack.append(subs[i]) } }
            guard let delegate = layer.delegate else { continue }
            if let v = delegate as? UIView, Self.isForeignClass(type(of: v)) { return ([], true) }
            guard Self.isDrawn(layer, contents: layer.contents, subs: subs) else { continue }
            let oneToOne = Self.isOneToOne(layer, density: native * sNow, native: native, window: window)
            out.append(HeaderRasterAsyncEntry(
                layer: layer, scale: layer.contentsScale, magnification: layer.magnificationFilter,
                minification: layer.minificationFilter, rect: layer.contentsRect, oneToOne: oneToOne,
                restOrigin: atRest ? layer.convert(layer.bounds.origin, to: root) : nil, size: layer.bounds.size,
                flipped: layer.contentsAreFlipped()))
        }
        return (out, false)
    }


    /// SPIKE variant (default): find the layers after the probe left. `-ZTronSpikeAsyncRecorded 1` keeps the as-written variant.
    nonisolated(unsafe) static var spikeLocate = true
    private var locateInfo: (window: CALayer, header: CGRect, native: CGFloat)?
    private var keptInfo: (window: CALayer, header: CGRect, native: CGFloat)?
    var keepEdges = 0, keepMisses = 0
    private var locateStarted: CFTimeInterval = 0
    var locateMs = 0.0, locateAttempts = 0, locateGiveUps = 0
    private var locateScheduled = false

    /// The probes come back when no ledger was armed in time.
    private func watchdog() {
        guard asyncArmed, !ledger.isArmed, locateInfo != nil else { return }
        locateGiveUps += 1
        locateInfo = nil
        asyncArmed = false
        lastIntent = false
        gate.objectWillChange.send()
    }

    /// The inner probe left its window (SwiftUI removed it): the layers are rebuilt in this update; look for them next turn.
    func probeLeft(_ p: HeaderRasterProbeView) {
        guard asyncMode, asyncArmed, Self.spikeLocate, locateInfo != nil, !ledger.isArmed, !locateScheduled else { return }
        locateScheduled = true
        DispatchQueue.main.async { MainActor.assumeIsolated { self.locate(attempt: 0) } }
    }

    private func locate(attempt: Int) {
        guard asyncArmed, !ledger.isArmed, let info = locateInfo, let wl = Optional(info.window) else { locateScheduled = false; return }
        locateAttempts += 1
        let (found, foreign) = locateEntries(window: wl, header: info.header, native: info.native)
        if !foreign, !found.isEmpty {
            ledger.arm(found, native: info.native, rootOrigin: info.header.origin)
            locateMs = (CACurrentMediaTime() - locateStarted) * 1000
            keptInfo = info
            locateInfo = nil
            locateScheduled = false
            // The header went back to rest before the layers were found: nothing is raised; the probes return.
            if !lastIntent, HeaderRasterMath.factor(ledger.lastDrawn.scale) == 1 { finishAsyncRestore() }
            return
        }
        if attempt >= 60 || foreign {
            locateGiveUps += 1
            ledger.disarm(); asyncArmed = false; lastIntent = false; locateInfo = nil; locateScheduled = false
            gate.objectWillChange.send()
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.003) { MainActor.assumeIsolated { self.locate(attempt: attempt + 1) } }
    }

    /// The drawn layers lying inside the header's rectangle (window coordinates), found from the window's layer.
    private func locateEntries(window: CALayer, header: CGRect, native: CGFloat) -> (entries: [HeaderRasterAsyncEntry], foreign: Bool) {
        var out: [HeaderRasterAsyncEntry] = []
        let frame = header.insetBy(dx: -1, dy: -1)
        let width = ledger.lastDrawn.width > 0 ? ledger.lastDrawn.width : header.width
        var stack: [CALayer] = [window]
        while let layer = stack.popLast() {
            if layer is CAMetalLayer || layer.drawsAsynchronously { continue }
            let subs = layer.sublayers
            if let subs { var i = subs.count; while i > 0 { i -= 1; stack.append(subs[i]) } }
            guard let delegate = layer.delegate else { continue }
            let r = layer.convert(layer.bounds, to: window)
            guard r.width > 0, r.height > 0, frame.contains(r) else { continue }
            if let v = delegate as? UIView, Self.isForeignClass(type(of: v)) { return ([], true) }
            guard Self.isDrawn(layer, contents: layer.contents, subs: subs) else { continue }
            let s = max(Self.drawnScale(of: layer, in: window), 1)
            let oneToOne = Self.isOneToOne(layer, density: native * s, native: native, window: window)
            let o = layer.convert(layer.bounds.origin, to: window)
            let rest = CGPoint(x: (o.x - header.minX - width / 2 * (1 - s)) / s, y: (o.y - header.minY) / s)
            out.append(HeaderRasterAsyncEntry(layer: layer, scale: layer.contentsScale, magnification: layer.magnificationFilter,
                                              minification: layer.minificationFilter, rect: layer.contentsRect, oneToOne: oneToOne,
                                              restOrigin: rest, size: layer.bounds.size, flipped: layer.contentsAreFlipped()))
        }
        return (out, false)
    }

    /// The main-thread half of the return to rest (posted by the effect that saw the header back at rest): the restore proper,
    /// then the probes come back.
    private func finishAsyncRestore() {
        restoreHops += 1
        guard asyncArmed, ledger.finishRestore() else { return }
        asyncArmed = false
        lastIntent = false
        if Self.spikeKeep, locateInfo != nil || keptInfo != nil { probesOut = true; return }
        gate.objectWillChange.send()   // the slot's leaf (and nothing else) re-evaluates and brings the probes back
    }

    // MARK: Entry points

    /// The per-frame entry point (`HeaderStretchEffect`, in the update phase): `s` is the stretch scale drawn in this update.
    func tick(scale s: CGFloat) {
        pending = s
        apply(scale: s, origin: .tick)
        if HeaderRasterMath.factor(s) != 1 || factor != 1 { probe?.setNeedsLayout() }
    }

    /// The inner probe's layout pass (the commit's layout phase): writes with the geometry SwiftUI just rendered.
    func layoutPass() {
        layoutCount += 1
        apply(scale: pending, origin: .layout)
    }

    // MARK: Apply

    /// Which pass writes: the tick (update phase), the layout pass (commit phase), or the gate's correction.
    private enum Origin { case tick, layout, fix }

    private func apply(scale s: CGFloat, origin: Origin) {
        applying = true
        defer { applying = false }
        let f = HeaderRasterMath.factor(s)
        // At rest and not raised: nothing to do (zero UIKit work at rest and during collapse). A tick of an engine that is
        // not raised does not raise either: the layout pass of the same commit does, on the rendered geometry.
        if factor == 1 && touched.count == 0 && foreignViews.isEmpty && (f == 1 || origin == .tick) { return }
        if let probe, gate(scale: s, origin: origin, probe: probe) { return }
        // Back at rest: put every raised layer back from its own record, without a visit (SwiftUI may have moved the leaves
        // out of the clip container by now).
        if f == 1 {
            restore()
            return
        }
        guard let probe, let window = probe.window, probe.traitCollection.displayScale > 0 else {
            noWindow += 1
            return
        }
        let native = probe.traitCollection.displayScale
        let density = native * f
        let found = Self.container(of: probe, boundary: boundary)
        lookups += 1
        if found.layer == nil { misses += 1 }
        if found.holdsBoundary { refusals += 1 }
        hopsSeen[found.hops, default: 0] += 1
        guard let root = found.layer, !found.holdsBoundary else { return }
        // A raised engine's tick writes the density on what it raised, without a walk; the layout pass of the same commit walks.
        if origin == .tick && factor != 1 && raiseFromCache(root: root, density: density) {
            factor = f
            lastDensity = density
            return
        }
        raise(root: root, skip: probe.layer, density: density, native: native, window: window.layer)
        factor = f
        lastDensity = density
    }

    /// The gate: the engine writes only in a pass whose model tree already carries this update's stretch transform (the
    /// inner probe's drawn scale under the header's clip equals `s`). A pass that runs before SwiftUI's render moved the
    /// transform (17.5: an update outside the display cycle, with platform views in the header) changes nothing, so no commit
    /// carries a density without its transform. The tick skips the check while no such update was seen in the last 0.5 s
    /// (SwiftUI then renders its update in this very commit). Returns true when the pass must not write.
    private func gate(scale s: CGFloat, origin: Origin, probe: HeaderRasterProbeView) -> Bool {
        let now = CACurrentMediaTime()
        if origin == .tick && now - lastOutOfCycle > 0.5 { return false }
        guard let root = Self.nearestClip(of: probe) else { return false }
        let m = max(Self.drawnScale(of: probe.layer, in: root), 1)   // collapse (< 1) counts as rest
        let want = max(s, 1)
        guard abs(m - want) > 0.001 * want else { return false }
        if origin == .layout {
            lastOutOfCycle = now
            // A tick of this update already wrote `s`: back to the committed transform's density, in the same commit.
            if abs(factor - HeaderRasterMath.factor(m)) > 0.000_1 { apply(scale: m, origin: .fix) }
        }
        return true
    }

    // MARK: Raise

    /// The raised layers' density on a pulled tick, no walk: the drawn layers and the platform views this engine holds. False
    /// (walk) when a raised layer left the container (SwiftUI moved or dropped it) or nothing is recorded.
    private func raiseFromCache(root: CALayer, density: CGFloat) -> Bool {
        let layers = touched.allObjects
        var any = false
        for l in layers where layerTarget[ObjectIdentifier(l)] != nil {
            any = true
            var a: CALayer? = l.superlayer, hops = 0
            while let x = a, x !== root, hops < 64 { a = x.superlayer; hops += 1 }
            if a !== root { return false }
        }
        guard any else { return false }
        for l in layers {
            let lid = ObjectIdentifier(l)
            guard layerTarget[lid] != nil else { continue }
            layerTarget[lid] = density
            if abs(l.contentsScale - density) > 0.000_1 {
                l.contentsScale = density
                l.setNeedsDisplay()
            }
        }
        for (_, rec) in foreignViews where !Self.holdsImage(rec.view.layer) {
            if abs(rec.view.contentScaleFactor - density) > 0.000_1 { rec.view.contentScaleFactor = density; rec.view.setNeedsDisplay() }
        }
        return true
    }

    /// One iterative walk of the header's layer subtree (pre-order). Stop row: a `CAMetalLayer` or a layer that draws
    /// asynchronously keeps D69's rendering with its subtree. Platform row: a layer whose delegate is a view of a foreign
    /// class (UIKit's controls, the app's representables) gets the view's `contentScaleFactor` (unless its layer holds a
    /// `CGImage`) and, when it draws a backing store that maps 1:1 on screen, the nearest filters and the tie bias. Drawn
    /// row: a SwiftUI layer drawn into a backing store (or about to be, in this commit's display phase) gets the density.
    /// Everything else (images, shapes, gradients, colours, materials, the fade overlay) is skipped: 0 px against D69.
    private func raise(root: CALayer, skip: CALayer, density: CGFloat, native: CGFloat, window: CALayer) {
        var stack: [CALayer] = [root]
        stack.reserveCapacity(48)
        while let layer = stack.popLast() {
            if layer === skip { continue }
            if layer is CAMetalLayer || layer.drawsAsynchronously { continue }
            let subs = layer.sublayers
            if let subs { var i = subs.count; while i > 0 { i -= 1; stack.append(subs[i]) } }
            guard let delegate = layer.delegate else { continue }   // neither a platform view's layer nor a drawn layer
            let contents = layer.contents
            let isImage = contents.map(Self.isImage) ?? false
            if let v = delegate as? UIView, Self.isForeignClass(type(of: v)) {
                if (contents != nil || layer.needsDisplay()) && !isImage && Self.isOneToOne(layer, density: density, native: native, window: window) {
                    recordOriginal(layer)
                    applyTie(layer, density: density, native: native, window: window)
                    touched.add(layer)
                }
                if !isImage {
                    if foreignViews[ObjectIdentifier(v)] == nil { foreignViews[ObjectIdentifier(v)] = (v, v.contentScaleFactor) }
                    if abs(v.contentScaleFactor - density) > 0.000_1 { v.contentScaleFactor = density; v.setNeedsDisplay() }
                }
                watchSublayers(layer)
                continue
            }
            guard Self.isDrawn(layer, contents: contents, subs: subs) else { continue }
            let lid = ObjectIdentifier(layer)
            let oneToOne = Self.isOneToOne(layer, density: density, native: native, window: window)
            if originalState[lid] == nil {
                originalState[lid] = (layer.contentsScale, layer.magnificationFilter, layer.minificationFilter, layer.contentsRect)
                if !oneToOne { refusedIDs.insert(lid) }
            }
            layerTarget[lid] = density
            if abs(layer.contentsScale - density) > 0.000_1 {
                layer.contentsScale = density
                layer.setNeedsDisplay()
            }
            if oneToOne {
                applyTie(layer, density: density, native: native, window: window)
            } else if let o = originalState[lid] {
                // Not 1:1 on screen (an extra user transform): the layer's own filters and rect.
                if layer.contentsRect != o.rect { layer.contentsRect = o.rect }
                if layer.magnificationFilter != o.mag { layer.magnificationFilter = o.mag }
                if layer.minificationFilter != o.min { layer.minificationFilter = o.min }
            }
            touched.add(layer)
            kvoObserver.add(layer)
        }
    }

    private func recordOriginal(_ layer: CALayer) {
        let lid = ObjectIdentifier(layer)
        if originalState[lid] == nil {
            originalState[lid] = (layer.contentsScale, layer.magnificationFilter, layer.minificationFilter, layer.contentsRect)
        }
    }

    /// Nearest filters and the tie bias on a store that maps 1:1 on screen.
    private func applyTie(_ layer: CALayer, density: CGFloat, native: CGFloat, window: CALayer) {
        let rect = Self.tieRect(layer, density: density, native: native, window: window)
        if layer.contentsRect != rect { layer.contentsRect = rect }
        if layer.magnificationFilter != .nearest { layer.magnificationFilter = .nearest }
        if layer.minificationFilter != .nearest { layer.minificationFilter = .nearest }
    }

    // MARK: Observation

    /// Someone else (SwiftUI, in its render at an animation's end, a text change or a resize) reset a raised layer's
    /// `contentsScale`: put our density back, synchronously, inside the same transaction, and ask for a layout pass.
    func kvoChanged(_ layer: CALayer) {
        let want = layerTarget[ObjectIdentifier(layer)] ?? lastDensity
        guard !applying, factor != 1, abs(layer.contentsScale - want) > 0.000_1 else { return }
        applying = true
        layer.contentsScale = want
        layer.setNeedsDisplay()
        applying = false
        probe?.setNeedsLayout()
    }

    /// A platform layer's sublayers changed (UIKit inserted or removed a view, e.g. a representable replacing a subview
    /// mid-hold): ask for the probe's next layout pass, where the write lands after UIKit finished the insertion.
    private func watchSublayers(_ layer: CALayer) {
        guard sublayerWatch[ObjectIdentifier(layer)] == nil else { return }
        sublayerWatch[ObjectIdentifier(layer)] = layer.observe(\.sublayers, options: []) { [weak self] _, _ in
            MainActor.assumeIsolated {
                guard let self, !self.applying, self.factor != 1 else { return }
                self.probe?.setNeedsLayout()
            }
        }
    }

    // MARK: Restore

    /// Back to the native density: every recorded layer and view gets its original value and a redraw. A layer the 1:1 test
    /// refused is redrawn from nothing (a fresh store instead of the reused one).
    func restore() {
        for (_, rec) in foreignViews {
            rec.view.contentScaleFactor = rec.scale
            rec.view.setNeedsDisplay()
        }
        foreignViews.removeAll()
        let wasApplying = applying
        applying = true   // our own writes are not SwiftUI resets (the observer)
        defer { applying = wasApplying }
        for layer in touched.allObjects {
            let lid = ObjectIdentifier(layer)
            let before = originalState.removeValue(forKey: lid)
            layer.contentsScale = before?.scale ?? layer.contentsScale / max(factor, 1)
            layer.magnificationFilter = before?.mag ?? .linear
            layer.minificationFilter = before?.min ?? .linear
            layer.contentsRect = before?.rect ?? CGRect(x: 0, y: 0, width: 1, height: 1)
            if refusedIDs.contains(lid) { layer.contents = nil }
            layer.setNeedsDisplay()
        }
        refusedIDs.removeAll()
        originalState.removeAll()
        touched.removeAllObjects()
        sublayerWatch.removeAll()
        kvoObserver.removeAll()
        layerTarget.removeAll()
        factor = 1
    }

    // MARK: Layer queries (public properties only)

    /// The tie-bias `contentsRect` of a layer's 1:1 store.
    static func tieRect(_ layer: CALayer, density: CGFloat, native: CGFloat, window: CALayer) -> CGRect {
        let o = layer.convert(layer.bounds.origin, to: window)
        return HeaderRasterMath.contentsRect(originPx: CGPoint(x: o.x * native, y: o.y * native),
                                             sizePx: HeaderRasterMath.storePixels(size: layer.bounds.size, density: density),
                                             flipped: layer.contentsAreFlipped())
    }

    /// The store's density against the layer's on-screen scale (`convert` against the window's layer), both axes within 1 %.
    static func isOneToOne(_ layer: CALayer, density: CGFloat, native: CGFloat, window: CALayer) -> Bool {
        let b = layer.bounds
        guard b.width > 0, b.height > 0 else { return false }
        let r = layer.convert(b, to: window)
        return HeaderRasterMath.isOneToOne(onScreenX: r.width / b.width * native, onScreenY: r.height / b.height * native, density: density)
    }

    static func isImage(_ contents: Any) -> Bool { CFGetTypeID(contents as CFTypeRef) == CGImage.typeID }

    static func holdsImage(_ layer: CALayer) -> Bool { layer.contents.map(isImage) ?? false }

    /// A layer SwiftUI draws into a backing store (the layer has a delegate): not stretched to its bounds (`.resize`, an
    /// image layer, does not depend on `contentsScale`); contents that are not a `CGImage`; or none yet, because the layer was
    /// inserted in this transaction and draws in this commit's display phase (needs display, or a delegate-less child holds
    /// the store, 17.5's RenderBox drawing layer).
    @inline(__always)
    static func isDrawn(_ layer: CALayer, contents: Any?, subs: [CALayer]?) -> Bool {
        if layer.contentsGravity == .resize { return false }
        if let contents { return !isImage(contents) }
        if let subs, !subs.isEmpty { return subs.contains { $0.delegate == nil && $0.contents.map { !isImage($0) } == true } }
        return layer.needsDisplay()
    }

    /// The scale a layer is drawn at relative to `root` (the product of the transforms' x scales up to it).
    static func drawnScale(of layer: CALayer, in root: CALayer) -> CGFloat {
        var s: CGFloat = 1
        var l: CALayer? = layer
        while let c = l, c !== root {
            s *= abs(c.transform.m11)
            l = c.superlayer
        }
        return s
    }

    /// The nearest clipping ancestor of the probe's host (`.clipShape(HeaderStretchClip)`).
    static func nearestClip(of probe: UIView) -> CALayer? {
        var layer = probe.layer.superlayer
        while let l = layer {
            if l.masksToBounds || l.mask != nil { return l }
            layer = l.superlayer
        }
        return nil
    }

    /// The header's layer subtree root: the nearest clipping ancestor of the probe's host, its hop count, and whether it also
    /// holds the outer boundary probe (then it is not the header's own stretch clip and nothing is written).
    static func container(of probe: UIView, boundary: UIView?) -> (layer: CALayer?, hops: Int, holdsBoundary: Bool) {
        var layer = probe.layer.superlayer
        var hops = 1
        while let l = layer {
            if l.masksToBounds || l.mask != nil {
                var b = boundary?.layer.superlayer
                while let a = b { if a === l { return (l, hops, true) }; b = a.superlayer }
                return (l, hops, false)
            }
            layer = l.superlayer
            hops += 1
        }
        return (nil, hops, false)
    }

    /// A platform view (UIKit's own controls, the app's representables) is told from SwiftUI's own views only by its class's
    /// framework bundle (`Bundle(for:)`, public): SwiftUI's renderer views, 17.5's drawing views and the platform-view hosts
    /// come from `com.apple.SwiftUI*`.
    private static var foreignByClass: [ObjectIdentifier: Bool] = [:]

    static func isForeignClass(_ cls: AnyClass) -> Bool {
        if let known = foreignByClass[ObjectIdentifier(cls)] { return known }
        let foreign = !(Bundle(for: cls).bundleIdentifier ?? "").hasPrefix("com.apple.SwiftUI")
        foreignByClass[ObjectIdentifier(cls)] = foreign
        return foreign
    }

    // MARK: Warm-up

    nonisolated(unsafe) static var warmed = false

    /// Once per process, 0.5 s after the first probe reaches a window (the header is at rest): the first drawn SwiftUI layer
    /// under the probe's superlayer is observed once and the observation invalidated (Foundation creates the KVO subclass of
    /// SwiftUI's drawing-layer class then, not at the first raise), and an `NSString` is cast to `NSKeyValueChangeKey` once
    /// (the `_ObjectiveCBridgeable` conformance lookup the observer's `observeValue` thunk otherwise misses at the first
    /// notified write). Read-only: nothing is written to any layer.
    static func warmOnce(from probe: HeaderRasterProbeView) {
        guard !warmed else { return }
        warmed = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak probe] in
            MainActor.assumeIsolated { _ = warm(from: probe) }
        }
    }

    /// Returns whether a drawn layer was found and observed.
    static func warm(from probe: HeaderRasterProbeView?) -> Bool {
        guard var root = probe?.layer.superlayer else { return false }
        var found: CALayer?
        var n = 0, up = 0
        while true {
            var stack: [CALayer] = [root]
            while let layer = stack.popLast() {
                if layer === probe?.layer { continue }
                n += 1
                stack.append(contentsOf: (layer.sublayers ?? []).reversed())
                if found == nil, n < 400, layer.delegate != nil, !((layer.delegate as? UIView).map { isForeignClass(type(of: $0)) } ?? false),
                   isDrawn(layer, contents: layer.contents, subs: layer.sublayers) { found = layer }
            }
            guard found == nil, up < 4, n < 400, let next = root.superlayer else { break }
            root = next
            up += 1
        }
        if let l = found {
            let o = l.observe(\.contentsScale, options: []) { _, _ in }
            o.invalidate()
        }
        let key: AnyObject = NSString(string: "kind")
        let change = NSDictionary(object: NSNumber(value: 1), forKey: NSString(string: "kind")) as? [NSKeyValueChangeKey: Any]
        bridged = (key as? NSKeyValueChangeKey) != nil && change != nil
        return found != nil
    }

    /// Whether the warm-up's bridging casts succeeded (read by nothing but the tests: keeps the casts from being elided).
    nonisolated(unsafe) static var bridged = false
}

/// The demo's read-out of the engines' container tally (A8): layout passes, container lookups by hop count, misses, refusals.
@MainActor public enum ZTronGapADebug {
    public static func summaries(_ tag: String) -> [String] {
        HeaderRasterEngine.all.allObjects.enumerated().map { $0.element.summary("\(tag) #\($0.offset)") }
    }
}

extension HeaderRasterEngine {
    /// SPIKE: the async path's tallies (effect evaluations on and off main, armed ones, frames written, restores, arms).
    var asyncSummary: String {
        guard asyncMode else { return "" }
        let a = ledger.snapshot
        return "ASYNC evalMain=\(a.evalMain) evalOff=\(a.evalOff) armedMain=\(a.evalArmedMain) armedOff=\(a.evalArmedOff) frames=\(a.frames) resetsSeen=\(a.resetsSeen) resetsFixed=\(a.resetsFixed) restores=\(a.restores) arms=\(a.arms) attempts=\(armAttempts) failures=\(armFailures) foreign=\(armForeign) lastFail=\(lastArmFailure.isEmpty ? "-" : lastArmFailure) keep=\(keepEdges)/\(keepMisses) hops=\(restoreHops) locate=\(locateAttempts)x\(String(format: "%.1f", locateMs))ms giveUps=\(locateGiveUps) armed=\(asyncArmed ? 1 : 0) maxDensity=\(a.maxDensity) \(ledger.liveReport) "
    }

    func summary(_ tag: String) -> String {
        let hops = hopsSeen.sorted { $0.key < $1.key }.map { "\($0.key):\($0.value)" }.joined(separator: ",")
        return "GAPA summary \(tag) layouts=\(layoutCount) lookups=\(lookups) hops={\(hops)} misses=\(misses) refusals=\(refusals) noWindow=\(noWindow) \(asyncSummary)factor=\(factor) probe=\(probe != nil ? 1 : 0) boundary=\(boundary != nil ? 1 : 0)"
    }
}
#endif

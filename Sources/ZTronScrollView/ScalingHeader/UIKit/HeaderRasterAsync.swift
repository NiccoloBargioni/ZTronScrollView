#if canImport(UIKit) && os(iOS)
import QuartzCore
import Foundation

// SPIKE (claude/spike-async-engine, never folded): the crisp magnified header on SwiftUI's asynchronous renderer.
//
// This file is everything the header chrome's effect (`HeaderStretchEffect.effectValue`, evaluated on whatever thread SwiftUI
// draws the frame on) can reach. Rule (d76-magnified.md 18.6 item 2, third delta): code reachable from a `GeometryEffect` /
// `Animatable` member touches no view type (only `CALayer`) and no main-actor state other than this locked ledger. So this
// file imports QuartzCore and Foundation only, has no main-actor isolation, and every stored value sits behind `lock`.
//
// Life cycle (the engine, `HeaderRasterEngine`, on the main thread):
//  1. At rest, with the probes in the view tree, the engine walks the header's layers once and `arm`s the ledger with what it
//     found (the layers are held weakly; their original values are recorded).
//  2. The probes leave the view tree (the engine tells their slot), so SwiftUI may render the header off the main thread.
//  3. While the header is drawn magnified, every evaluation of the effect calls `apply(scale:width:)`: the raster property
//     writes and `setNeedsDisplay` of THAT frame, on the evaluating thread, only to the recorded layers.
//  4. At the first evaluation back at rest the effect writes the originals and posts `onRestore` to the main thread, which
//     calls `finishRestore()` (the restore proper, at rest, on the main thread) and brings the probes back.

/// One recorded layer: its values before the first raise and what the per-frame write needs.
struct HeaderRasterAsyncEntry {
    weak var layer: CALayer?
    let scale: CGFloat
    let magnification: CALayerContentsFilter
    let minification: CALayerContentsFilter
    let rect: CGRect
    /// The 1:1 test at the walk (filters and tie bias only where the store maps 1:1 on screen).
    let oneToOne: Bool
    /// The layer's origin in the header root's coordinates at rest (the stack's identity transform), points; nil when the walk
    /// ran while the header was already drawn magnified (no tie bias then).
    let restOrigin: CGPoint?
    let size: CGSize
    let flipped: Bool
}

final class HeaderRasterAsyncLedger: @unchecked Sendable {
    private let lock = NSLock()
    private var entries: [HeaderRasterAsyncEntry] = []
    private var armed = false
    private var raised = false
    private var restorePosted = false
    private var native: CGFloat = 0
    /// The header root's origin in the window, points (at the walk).
    private var rootOrigin = CGPoint.zero
    /// Called (once per return to rest) on the thread that saw the header back at rest; the engine hops to main.
    var onRestore: (@Sendable () -> Void)?

    // Counters (DEBUG read-outs and tests).
    private var evalMain = 0, evalOff = 0, evalArmedMain = 0, evalArmedOff = 0, frames = 0, restores = 0, arms = 0
    private var lastScale: CGFloat = 1, lastDensity: CGFloat = 0, maxDensity: CGFloat = 0

    var isArmed: Bool { lock.lock(); defer { lock.unlock() }; return armed }
    var count: Int { lock.lock(); defer { lock.unlock() }; return entries.count }
    var isRaised: Bool { lock.lock(); defer { lock.unlock() }; return raised }

    /// MAIN THREAD, at rest: record the layers the walk found.
    func arm(_ found: [HeaderRasterAsyncEntry], native n: CGFloat, rootOrigin o: CGPoint) {
        lock.lock(); defer { lock.unlock() }
        entries = found
        native = n
        rootOrigin = o
        armed = true
        raised = false
        restorePosted = false
        arms += 1
    }

    /// The per-frame write, from the effect, on the thread SwiftUI evaluates it on. Returns false when the ledger is not armed
    /// (the engine's main-thread path is then the caller's).
    func apply(scale s: CGFloat, width: CGFloat, onMain: Bool) -> Bool {
        lock.lock()
        if onMain { evalMain += 1 } else { evalOff += 1 }
        guard armed else { lock.unlock(); return false }
        if onMain { evalArmedMain += 1 } else { evalArmedOff += 1 }
        let f = HeaderRasterMath.factor(s)
        lastScale = s
        if f == 1 {
            var post = false
            if raised {
                writeOriginals()
                raised = false
                if !restorePosted { restorePosted = true; post = true }
            }
            let cb = post ? onRestore : nil
            lock.unlock()
            cb?()
            return true
        }
        raised = true
        frames += 1
        var maxD: CGFloat = 0
        for e in entries {
            guard let layer = e.layer else { continue }
            let density = e.scale * f
            maxD = max(maxD, density)
            if abs(layer.contentsScale - density) > 0.000_1 {
                layer.contentsScale = density
                layer.setNeedsDisplay()
            }
            if e.oneToOne {
                var rect = e.rect
                if let o = e.restOrigin {
                    // The window origin of the layer this frame: the stack's transform x -> W/2 + s (x - W/2), y -> s y applied to
                    // the layer's rest origin, below the header root.
                    let px = (rootOrigin.x + width / 2 * (1 - s) + s * o.x) * native
                    let py = (rootOrigin.y + s * o.y) * native
                    rect = HeaderRasterMath.contentsRect(originPx: CGPoint(x: px, y: py),
                                                         sizePx: HeaderRasterMath.storePixels(size: e.size, density: density),
                                                         flipped: e.flipped)
                }
                if layer.contentsRect != rect { layer.contentsRect = rect }
                if layer.magnificationFilter != .nearest { layer.magnificationFilter = .nearest }
                if layer.minificationFilter != .nearest { layer.minificationFilter = .nearest }
            } else {
                if layer.contentsRect != e.rect { layer.contentsRect = e.rect }
                if layer.magnificationFilter != e.magnification { layer.magnificationFilter = e.magnification }
                if layer.minificationFilter != e.minification { layer.minificationFilter = e.minification }
            }
        }
        lastDensity = maxD
        maxDensity = max(maxDensity, maxD)
        lock.unlock()
        return true
    }

    /// Caller holds the lock: the frame at rest writes every recorded value back (the same properties, the same thread).
    private func writeOriginals() {
        for e in entries {
            guard let layer = e.layer else { continue }
            if layer.contentsScale != e.scale { layer.contentsScale = e.scale; layer.setNeedsDisplay() }
            if layer.contentsRect != e.rect { layer.contentsRect = e.rect }
            if layer.magnificationFilter != e.magnification { layer.magnificationFilter = e.magnification }
            if layer.minificationFilter != e.minification { layer.minificationFilter = e.minification }
        }
    }

    /// MAIN THREAD, at rest: the restore proper (originals, a fresh store for the layers the 1:1 test refused, a redraw) and
    /// disarm. False when a magnified frame arrived after the effect posted (nothing is restored; the ledger stays armed).
    func finishRestore() -> Bool {
        lock.lock(); defer { lock.unlock() }
        guard armed else { return true }
        if raised { restorePosted = false; return false }
        for e in entries {
            guard let layer = e.layer else { continue }
            layer.contentsScale = e.scale
            layer.magnificationFilter = e.magnification
            layer.minificationFilter = e.minification
            layer.contentsRect = e.rect
            if !e.oneToOne { layer.contents = nil }
            layer.setNeedsDisplay()
        }
        entries.removeAll()
        armed = false
        restorePosted = false
        restores += 1
        return true
    }

    /// MAIN THREAD: drop everything without writing (the engine is going away; the layers keep what they hold).
    func disarm() {
        lock.lock(); defer { lock.unlock() }
        entries.removeAll()
        armed = false
        raised = false
        restorePosted = false
    }

    struct Snapshot {
        var evalMain = 0, evalOff = 0, evalArmedMain = 0, evalArmedOff = 0, frames = 0, restores = 0, arms = 0
        var lastScale: CGFloat = 1, lastDensity: CGFloat = 0, maxDensity: CGFloat = 0
    }

    var snapshot: Snapshot {
        lock.lock(); defer { lock.unlock() }
        return Snapshot(evalMain: evalMain, evalOff: evalOff, evalArmedMain: evalArmedMain, evalArmedOff: evalArmedOff, frames: frames,
                        restores: restores, arms: arms, lastScale: lastScale, lastDensity: lastDensity, maxDensity: maxDensity)
    }

    func resetCounters() {
        lock.lock(); defer { lock.unlock() }
        evalMain = 0; evalOff = 0; evalArmedMain = 0; evalArmedOff = 0; frames = 0; restores = 0
    }
}
#endif

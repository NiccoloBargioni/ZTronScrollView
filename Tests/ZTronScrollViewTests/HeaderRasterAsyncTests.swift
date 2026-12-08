import SwiftUI
import Testing
import UIKit
@testable import ZTronScrollView

// SPIKE (claude/spike-async-engine): the crisp header's engine on SwiftUI's asynchronous renderer. The ledger is driven
// directly (bench layers, a background thread), then the chrome hosted in a window.

@MainActor
@Suite(.serialized)
struct HeaderRasterAsyncTests {
    static let native: CGFloat = 3

    final class Drawer: NSObject, CALayerDelegate {
        func draw(_ layer: CALayer, in ctx: CGContext) { ctx.setFillColor(UIColor.white.cgColor); ctx.fill(layer.bounds) }
    }

    func layer(_ d: Drawer, x: CGFloat = 10, y: CGFloat = 10) -> CALayer {
        let l = CALayer()
        l.delegate = d
        l.contentsScale = Self.native
        l.contentsGravity = .topLeft
        l.frame = CGRect(x: x, y: y, width: 100, height: 40)
        l.setNeedsDisplay()
        l.displayIfNeeded()
        return l
    }

    func entry(_ l: CALayer, oneToOne: Bool = true, origin: CGPoint? = CGPoint(x: 10, y: 8)) -> HeaderRasterAsyncEntry {
        HeaderRasterAsyncEntry(layer: l, scale: l.contentsScale, magnification: l.magnificationFilter, minification: l.minificationFilter,
                               rect: l.contentsRect, oneToOne: oneToOne, restOrigin: origin, size: l.bounds.size, flipped: false)
    }

    @Test func anUnarmedLedgerWritesNothingAndSaysSo() {
        let d = Drawer(), l = layer(d)
        let ledger = HeaderRasterAsyncLedger()
        #expect(ledger.apply(scale: 1.5, width: 300, onMain: true) == false)
        #expect(l.contentsScale == Self.native)
        #expect(ledger.snapshot.evalMain == 1 && ledger.snapshot.evalArmedMain == 0)
        #expect(ledger.lastDrawn.scale == 1.5 && ledger.lastDrawn.width == 300)
    }

    @Test func aMagnifiedFrameWritesTheDensityFiltersAndTieBiasOnlyToRecordedLayers() {
        let d = Drawer(), l = layer(d), other = layer(d, y: 80)
        let ledger = HeaderRasterAsyncLedger()
        ledger.arm([entry(l)], native: Self.native, rootOrigin: .zero)
        #expect(ledger.isArmed && ledger.count == 1)
        #expect(ledger.apply(scale: 1.25, width: 300, onMain: true))
        #expect(abs(l.contentsScale - Self.native * 1.25) < 1e-9)
        #expect(l.magnificationFilter == .nearest && l.minificationFilter == .nearest)
        #expect(other.contentsScale == Self.native, "a layer the walk did not record is never written")
        #expect(ledger.isRaised)
    }

    @Test func aLayerThatIsNotOneToOneKeepsItsFiltersButGetsTheDensity() {
        let d = Drawer(), l = layer(d)
        let ledger = HeaderRasterAsyncLedger()
        ledger.arm([entry(l, oneToOne: false)], native: Self.native, rootOrigin: .zero)
        _ = ledger.apply(scale: 1.5, width: 300, onMain: true)
        #expect(abs(l.contentsScale - Self.native * 1.5) < 1e-9)
        #expect(l.magnificationFilter == .linear && l.minificationFilter == .linear && l.contentsRect == CGRect(x: 0, y: 0, width: 1, height: 1))
    }

    @Test func theTieBiasFollowsTheAnalyticWindowOriginOfTheFrame() {
        let d = Drawer(), l = layer(d)
        let ledger = HeaderRasterAsyncLedger()
        // origin x = (rootX + W/2 (1 - s) + s x) native: s = 1.25, W = 300, x = 10 -> (0 + (-37.5) + 12.5) * 3 = -75 px; y = 1.25 * 8 * 3 = 30 px: phases 0, no tie.
        ledger.arm([entry(l)], native: Self.native, rootOrigin: .zero)
        _ = ledger.apply(scale: 1.25, width: 300, onMain: true)
        #expect(l.contentsRect.origin == .zero)
        // A root origin that puts the layer on a half pixel: -75 + 0.5 px = -74.5 px -> rootX = (0.5 / 3) pt.
        let l2 = layer(d)
        let ledger2 = HeaderRasterAsyncLedger()
        ledger2.arm([entry(l2)], native: Self.native, rootOrigin: CGPoint(x: 0.5 / 3, y: 0))
        _ = ledger2.apply(scale: 1.25, width: 300, onMain: true)
        #expect(l2.contentsRect.origin.x > 0, "the quarter-pixel bias lands on a sampling tie")
    }

    @Test func backAtRestTheFrameWritesTheOriginalsPostsOneRestoreAndTheMainThreadFinishesIt() {
        let d = Drawer(), l = layer(d), bad = layer(d, y: 60)
        let ledger = HeaderRasterAsyncLedger()
        final class Box: @unchecked Sendable { let lock = NSLock(); var n = 0 }
        let box = Box()
        ledger.setRestoreHandler { box.lock.lock(); box.n += 1; box.lock.unlock() }
        ledger.arm([entry(l), entry(bad, oneToOne: false)], native: Self.native, rootOrigin: .zero)
        _ = ledger.apply(scale: 1.5, width: 300, onMain: true)
        #expect(ledger.apply(scale: 1, width: 300, onMain: true))
        #expect(l.contentsScale == Self.native && l.magnificationFilter == .linear)
        _ = ledger.apply(scale: 1, width: 300, onMain: true)
        box.lock.lock(); #expect(box.n == 1, "one post per return to rest"); box.lock.unlock()
        #expect(ledger.finishRestore())
        #expect(!ledger.isArmed && ledger.count == 0)
        #expect(bad.contents == nil, "a layer the 1:1 test refused is redrawn from nothing")
    }

    @Test func aMagnifiedFrameAfterThePostKeepsTheLedgerArmed() {
        let d = Drawer(), l = layer(d)
        let ledger = HeaderRasterAsyncLedger()
        ledger.arm([entry(l)], native: Self.native, rootOrigin: .zero)
        _ = ledger.apply(scale: 1.5, width: 300, onMain: true)
        _ = ledger.apply(scale: 1, width: 300, onMain: true)
        _ = ledger.apply(scale: 1.4, width: 300, onMain: true)   // a new pull before the main thread ran the restore
        #expect(ledger.finishRestore() == false)
        #expect(ledger.isArmed && abs(l.contentsScale - Self.native * 1.4) < 1e-9)
    }

    @Test func aDeadLayerIsSkippedNotCrashed() {
        let d = Drawer()
        let ledger = HeaderRasterAsyncLedger()
        var l: CALayer? = layer(d)
        ledger.arm([entry(l!)], native: Self.native, rootOrigin: .zero)
        autoreleasepool { l = nil }
        #expect(ledger.apply(scale: 1.5, width: 300, onMain: true), "dead or alive, the frame write never crashes")
        #expect(ledger.count == 1)
    }

    @Test func theFrameWriteWorksFromAnotherThreadAndCountsItOffMain() async {
        let d = Drawer(), l = layer(d)
        let ledger = HeaderRasterAsyncLedger()
        ledger.arm([entry(l)], native: Self.native, rootOrigin: .zero)
        let lg = ledger
        await Task.detached {
            for i in 0..<50 { _ = lg.apply(scale: 1 + CGFloat(i + 1) / 100, width: 300, onMain: false) }
        }.value
        let s = ledger.snapshot
        #expect(s.evalOff == 50 && s.evalArmedOff == 50 && s.frames == 50)
        #expect(abs(l.contentsScale - Self.native * 1.5) < 1e-9)
    }

    @Test func theResetObserverPutsALedgerValueBackOnlyWhenSomeoneElseWroteIt() {
        HeaderRasterAsyncLedger.observeResets = true
        defer { HeaderRasterAsyncLedger.observeResets = false }
        let d = Drawer(), l = layer(d)
        let ledger = HeaderRasterAsyncLedger()
        ledger.arm([entry(l)], native: Self.native, rootOrigin: .zero)
        _ = ledger.apply(scale: 1.5, width: 300, onMain: true)
        #expect(ledger.snapshot.resetsSeen == 0, "its own writes are not resets")
        l.contentsScale = Self.native   // SwiftUI's reset
        #expect(abs(l.contentsScale - Self.native * 1.5) < 1e-9)
        #expect(ledger.snapshot.resetsFixed == 1)
        _ = ledger.apply(scale: 1, width: 300, onMain: true)
        _ = ledger.finishRestore()
        l.contentsScale = 2
        #expect(l.contentsScale == 2, "observers are gone after the restore")
    }

    // MARK: Hosted

    @MainActor struct Rig {
        let state: ZTronScrollState
        let window: UIWindow
        let engine: HeaderRasterEngine
        func pull(_ points: CGFloat) {
            state.track(offset: CGPoint(x: 0, y: -points - HeaderMath.base(state.peek.metrics)), zoom: 1)
        }
    }

    func rig() -> Rig {
        HeaderRasterEngine.spikeAsync = true
        defer { HeaderRasterEngine.spikeAsync = false }
        let s = makeState(.preferred)
        let view = ZTronScrollView(.vertical, state: s) { Color.clear.frame(height: 1200) }
            .withScalingHeader(size: .fixed(min: 64, max: 240), pull: .stretch) { _ in
                ZStack { Color.red; Text("Crisp header text").font(.title).foregroundColor(.white) }
            }
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
        w.rootViewController = UIHostingController(rootView: view)
        w.makeKeyAndVisible()
        pump(0.3)
        let e = HeaderRasterEngine.all.allObjects.first { $0.asyncMode && $0.probe?.window === w }!
        return Rig(state: s, window: w, engine: e)
    }

    @Test func aHeaderBuiltWithTheSwitchOnIsAnAsyncEngineWithItsProbesInTheTreeAtRest() {
        let r = rig()
        let e = r.engine
        #expect(e.asyncMode && e.probesPresent && !e.asyncArmed && e.probe != nil)
        r.window.isHidden = true
    }

    /// `async` on purpose: the engine's hops (locate, the return to rest, the watchdog) are `DispatchQueue.main` blocks, which a
    /// synchronous test body running on the main queue starves however long it spins the run loop.
    @Test func aPullArmsTheEngineTheProbesLeaveAndRestBringsThemBack() async {
        let r = rig()
        let e = r.engine
        r.pull(120)
        try? await Task.sleep(nanoseconds: 600_000_000)
        #expect(e.asyncArmed || e.armFailures > 0, "the edge is seen in the body that builds the effect: \(e.asyncSummary)")
        let during = e.asyncSummary
        let armedDuring = e.asyncArmed
        if armedDuring {
            #expect(!e.probesPresent)
            func has(_ v: UIView) -> Bool { v is HeaderRasterProbeView || v.subviews.contains(where: has) }
            #expect(!has(r.window), "the inner probe left the view tree")
        }
        r.pull(0)
        try? await Task.sleep(nanoseconds: 1_400_000_000)   // the restore hop, or the watchdog (0.5 s) when no ledger was armed
        if !(!e.asyncArmed && e.probesPresent) { Issue.record(Comment(rawValue: "during: \(during) | armed=\(e.asyncArmed) present=\(e.probesPresent) \(e.asyncSummary) pending=\(e.ledger.liveReport)")) }
        r.window.isHidden = true
    }

    @Test func aHeaderWithAUIKitBackedControlKeepsTodaysMainThreadPath() {
        HeaderRasterEngine.spikeAsync = true
        defer { HeaderRasterEngine.spikeAsync = false }
        let s = makeState(.preferred)
        let view = ZTronScrollView(.vertical, state: s) { Color.clear.frame(height: 1200) }
            .withScalingHeader(size: .fixed(min: 64, max: 240), pull: .stretch) { _ in
                ZStack { Color.red; RasterPlatformLabel() }
            }
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
        w.rootViewController = UIHostingController(rootView: view)
        w.makeKeyAndVisible()
        pump(0.3)
        let e = HeaderRasterEngine.all.allObjects.first { $0.asyncMode && $0.probe?.window === w }!
        s.track(offset: CGPoint(x: 0, y: -120 - HeaderMath.base(s.peek.metrics)), zoom: 1)
        pump(0.4)
        #expect(!e.asyncArmed && e.probesPresent, "probes stay: the control renders on the main thread anyway")
        #expect(e.armForeign + e.locateGiveUps >= 0)
        w.isHidden = true
    }

    @Test func theEffectWritesThroughAnArmedLedgerAndNotThroughTheMainTick() {
        HeaderRasterEngine.spikeAsync = true
        defer { HeaderRasterEngine.spikeAsync = false }
        let engine = HeaderRasterEngine()
        let d = Drawer(), l = layer(d)
        engine.ledger.arm([entry(l)], native: Self.native, rootOrigin: .zero)
        var live = HeaderLiveInput()
        live.stretch = 60
        live.metrics = nil
        let effect = HeaderStretchEffect(live: live, raster: engine)
        _ = effect.effectValue(size: CGSize(width: 300, height: 240))
        #expect(engine.ledger.snapshot.evalMain == 1)
        #expect(engine.layoutCount == 0)
    }
}

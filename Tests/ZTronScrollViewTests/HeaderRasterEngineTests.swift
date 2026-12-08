import SwiftUI
import Testing
import UIKit
@testable import ZTronScrollView

// D76 (the crisp magnified header): the raster engine hosted in real windows. Two rigs:
// - `Rig`: a `.stretch` scaling header in a hosting window, pulled by the state (the shipped chrome end to end);
// - `Bench`: a hand-built layer tree (clip > scaled stack > probe + drawn layers + platform views), so each decision of the
//   walk, the gate, the observer and the restore is driven directly.

/// A UIKit-backed label in a header (a platform subtree for the raster engine).
struct RasterPlatformLabel: UIViewRepresentable {
    func makeUIView(context: Context) -> UILabel {
        let l = UILabel()
        l.text = "Platform label"
        l.textColor = .white
        l.font = .systemFont(ofSize: 20)
        return l
    }
    func updateUIView(_ view: UILabel, context: Context) {}
}

/// Draws into a backing store (`draw(_:in:)`): what SwiftUI's text layers do.
final class RasterDrawDelegate: NSObject, CALayerDelegate {
    func draw(_ layer: CALayer, in ctx: CGContext) {
        ctx.setFillColor(UIColor.white.cgColor)
        ctx.fill(layer.bounds.insetBy(dx: 2, dy: 2))
    }
}

/// A platform view of this (foreign) bundle that draws a backing store.
final class RasterBenchView: UIView {
    override func draw(_ rect: CGRect) {
        UIColor.white.setFill()
        UIRectFill(rect.insetBy(dx: 2, dy: 2))
    }
}

/// A platform view whose layer is a `CAMetalLayer` (Metal views, maps): the walk stops there.
final class RasterMetalView: UIView {
    override class var layerClass: AnyClass { CAMetalLayer.self }
}

@MainActor
@Suite(.serialized)
struct HeaderRasterEngineTests {
    static let native: CGFloat = 3

    // MARK: Rigs

    @MainActor struct Rig {
        let state: ZTronScrollState
        let window: UIWindow
        var engine: HeaderRasterEngine { HeaderRasterEngine.all.allObjects.first { $0.probe?.window === window }! }
        var hasEngine: Bool { HeaderRasterEngine.all.allObjects.contains { $0.probe?.window === window } }
        func pull(_ points: CGFloat) {
            state.track(offset: CGPoint(x: 0, y: -points - HeaderMath.base(state.peek.metrics)), zoom: 1)
        }
        func rest() { pull(0) }
    }

    func rig<H: View>(behavior: ZTronHeaderScalingBehavior = .stretch, @ViewBuilder header: @escaping () -> H) -> Rig {
        let s = makeState(.preferred)
        let view = ZTronScrollView(.vertical, state: s) { Color.clear.frame(height: 1200) }
            .withScalingHeader(size: .fixed(min: 64, max: 240), pull: behavior) { _ in header() }
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
        w.rootViewController = UIHostingController(rootView: view)
        w.makeKeyAndVisible()
        pump(0.3)
        return Rig(state: s, window: w)
    }

    func text() -> some View {
        ZStack { Color.red; Text("Crisp header text").font(.title).foregroundColor(.white) }
    }

    /// clip (masksToBounds) > stack (drawn at 1.25: the stretch effect's transform) > host > probe, plus whatever the test adds.
    @MainActor final class Bench {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
        let clip = UIView(frame: CGRect(x: 10, y: 20, width: 300, height: 200))
        let stack = UIView(frame: CGRect(x: 0, y: 0, width: 300, height: 200))
        let host = UIView(frame: .zero)
        let engine = HeaderRasterEngine()
        lazy var probe = HeaderRasterProbeView(engine: engine)
        let delegate = RasterDrawDelegate()
        var layers: [CALayer] = []

        init(scale: CGFloat = 1.25, boundaryInside: Bool = false, clipped: Bool = true) {
            let root = UIViewController()
            window.rootViewController = root
            window.makeKeyAndVisible()
            clip.layer.masksToBounds = clipped
            stack.layer.anchorPoint = .zero
            stack.layer.position = .zero
            stack.layer.transform = CATransform3DMakeScale(scale, scale, 1)
            root.view.addSubview(clip)
            clip.addSubview(stack)
            stack.addSubview(host)
            host.addSubview(probe)
            if boundaryInside {
                let b = HeaderRasterBoundaryView(frame: .zero)
                b.engine = engine
                clip.addSubview(b)
            }
            window.layoutIfNeeded()
        }

        /// A layer drawn by a delegate into a backing store, at `y`, inside the scaled stack.
        @discardableResult func drawn(y: CGFloat = 10, into parent: CALayer? = nil, store: Bool = true) -> CALayer {
            let l = CALayer()
            l.delegate = delegate
            l.contentsScale = HeaderRasterEngineTests.native
            l.contentsGravity = .topLeft   // SwiftUI's drawn layers are not stretched to their bounds
            l.frame = CGRect(x: 10, y: y, width: 100, height: 40)
            (parent ?? stack.layer).addSublayer(l)
            l.setNeedsDisplay()
            if store { l.displayIfNeeded() }
            layers.append(l)
            return l
        }

        /// A platform view in the scaled stack with a drawn backing store.
        @discardableResult func platform<V: UIView>(_ v: V, frame: CGRect = CGRect(x: 10, y: 60, width: 100, height: 40)) -> V {
            v.frame = frame
            stack.addSubview(v)
            v.layer.setNeedsDisplay()
            v.layer.displayIfNeeded()
            return v
        }

        /// The model tree carries scale `s` (what the stretch effect's transform does in the same update).
        func carry(_ s: CGFloat) { stack.layer.transform = CATransform3DMakeScale(s, s, 1) }

        /// One in-cycle update at `s`: the transform, the tick (update phase), the layout pass (commit phase).
        func pass(_ s: CGFloat = 1.25) {
            carry(s)
            engine.tick(scale: s)
            engine.layoutPass()
        }

        var density: CGFloat { HeaderRasterEngineTests.native * 1.25 }
        /// The bench's own clip, stack and host are plain UIKit views: platform views to the walk (SwiftUI's are not).
        let baseViews = 3
        func tearDown() { window.isHidden = true; window.rootViewController = nil }
    }

    // MARK: The shipped chrome, hosted

    @Test func aPulledHeaderIsRaisedToItsOnScreenDensityAndRestoredAtRest() throws {
        let r = rig { text() }
        let e = r.engine
        #expect(e.factor == 1 && e.raisedCount == 0, "nothing raised at rest")
        r.pull(60)
        pump(0.3)
        let native = r.window.traitCollection.displayScale
        #expect(e.factor == 1.25 && abs(e.lastDensity - native * 1.25) < 1e-6, "s = (240 + 60) / 240")
        let raised = e.raisedLayers
        #expect(!raised.isEmpty)
        for l in raised {
            #expect(abs(l.contentsScale - native * 1.25) < 1e-6, "the store is drawn at the on-screen density")
            #expect(l.magnificationFilter == .nearest && l.minificationFilter == .nearest, "a 1:1 store is sampled nearest")
        }
        // a deeper pull moves every raised layer's density with it, in the same pass
        r.pull(120)
        pump(0.3)
        #expect(e.factor == 1.5)
        for l in e.raisedLayers { #expect(abs(l.contentsScale - native * 1.5) < 1e-6) }
        r.rest()
        pump(0.3)
        #expect(e.factor == 1 && e.raisedCount == 0 && e.raisedViewCount == 0, "restored: nothing held")
        for l in raised where l.superlayer != nil {
            #expect(l.contentsScale == native && l.magnificationFilter == .linear && l.minificationFilter == .linear)
            #expect(l.contentsRect == CGRect(x: 0, y: 0, width: 1, height: 1))
        }
        #expect(ZTronGapADebug.summaries("hosted").contains { $0.contains("GAPA summary hosted") && $0.contains("misses=0") })
        unhost(r.window)
    }

    @Test func aPlatformSubtreeGetsItsContentScaleFactorAndTheLabelIsPutBack() throws {
        let r = rig { ZStack { Color.red; VStack { Text("Crisp"); RasterPlatformLabel() } } }
        let e = r.engine
        func labels(_ v: UIView) -> [UILabel] { (v as? UILabel).map { [$0] } ?? v.subviews.flatMap(labels) }
        let label = try #require(labels(r.window).first)
        let original = label.contentScaleFactor
        r.pull(60)
        pump(0.3)
        #expect(e.raisedViewCount >= 1)
        #expect(abs(label.contentScaleFactor - original * 1.25) < 1e-6, "the platform view draws at the on-screen density")
        r.pull(90)
        pump(0.3)
        #expect(abs(label.contentScaleFactor - original * 1.375) < 1e-6)
        r.rest()
        pump(0.3)
        #expect(label.contentScaleFactor == original && e.raisedViewCount == 0)
        unhost(r.window)
    }

    @Test func aLayerUnderAnExtraUserTransformKeepsItsFiltersAndIsRedrawnFromNothingAtRest() throws {
        let r = rig { ZStack { Color.red; Text("Scaled").font(.title).scaleEffect(1.5) } }
        let e = r.engine
        r.pull(60)
        pump(0.3)
        let raised = e.raisedLayers
        #expect(!raised.isEmpty)
        for l in raised {
            #expect(l.magnificationFilter == .linear && l.minificationFilter == .linear, "not 1:1 on screen: the layer's own filters")
        }
        r.rest()
        pump(0.4)
        for l in raised where l.superlayer != nil {
            #expect(l.contentsScale == r.window.traitCollection.displayScale, "back at its own density")
        }
        unhost(r.window)
    }

    @Test func theDebugSwitchLeavesNoEngineInTheHeader() {
        ZTronAvailability.forceHeaderRasterDensityOff(true)
        defer { ZTronAvailability.forceHeaderRasterDensityOff(false) }
        let r = rig { text() }
        r.pull(60)
        pump(0.3)
        #expect(ZTronAvailability.isForcingSupported == !r.hasEngine, "no probe in the tree: D69's rendering")
        unhost(r.window)
    }

    @Test func aHeaderThatDoesNotStretchInstallsNoEngine() {
        let r = rig(behavior: .preserve) { text() }
        pump(0.2)
        #expect(!r.hasEngine)
        unhost(r.window)
    }

    // MARK: The walk, the observer and the restore, driven directly

    @Test func aDrawnLayerIsRaisedWithItsFiltersAndTheOriginalsComeBack() {
        let b = Bench()
        let l = b.drawn()
        b.pass()
        #expect(abs(b.engine.factor - 1.25) < 1e-9 && b.engine.raisedCount == 1)
        #expect(abs(l.contentsScale - b.density) < 1e-6)
        #expect(l.magnificationFilter == .nearest && l.minificationFilter == .nearest)
        let rect = HeaderRasterEngine.tieRect(l, density: b.density, native: Self.native, window: b.window.layer)
        #expect(l.contentsRect == rect)
        #expect(l.needsDisplay(), "the density write asks for a redraw")
        b.pass(1)
        #expect(b.engine.factor == 1 && b.engine.raisedCount == 0)
        #expect(l.contentsScale == Self.native && l.magnificationFilter == .linear && l.minificationFilter == .linear)
        #expect(l.contentsRect == CGRect(x: 0, y: 0, width: 1, height: 1))
        b.tearDown()
    }

    @Test func aTickOfAnEngineAtRestWritesNothingAndTheLayoutPassRaises() {
        let b = Bench()
        let l = b.drawn()
        b.engine.tick(scale: 1.25)
        #expect(l.contentsScale == Self.native && b.engine.raisedCount == 0, "the tick of an engine at rest does not raise")
        b.engine.layoutPass()
        #expect(abs(l.contentsScale - b.density) < 1e-6)
        b.engine.tick(scale: 1.25)
        b.engine.tick(scale: 1)   // a pulled engine's tick back to 1 restores at once
        #expect(l.contentsScale == Self.native && b.engine.factor == 1)
        b.tearDown()
    }

    @Test func aPulledEnginesTickWritesTheDensityOnWhatItRaisedWithoutAWalk() {
        let b = Bench()
        let l = b.drawn()
        b.pass()
        let late = b.drawn(y: 80)   // appears after the raise: only a walk (the layout pass) reaches it
        b.engine.tick(scale: 1.25 * 1.0)
        #expect(late.contentsScale == Self.native, "the cached tick does not walk")
        b.engine.layoutPass()
        #expect(abs(late.contentsScale - b.density) < 1e-6 && b.engine.raisedCount == 2)
        b.engine.tick(scale: 1.25)   // same density: the cache writes nothing
        #expect(abs(l.contentsScale - b.density) < 1e-6)
        b.tearDown()
    }

    @Test func theCacheFallsBackToAWalkWhenARaisedLayerLeftTheContainerOrNothingIsRecorded() {
        let b = Bench()
        let empty = Bench()
        empty.pass()   // no drawn layer at all: raised, nothing recorded
        #expect(empty.engine.factor == 1.25 && empty.engine.raisedCount == 0)
        empty.engine.tick(scale: 1.25)   // factor != 1 but no layerTarget: a walk
        let l = b.drawn()
        b.pass()
        l.removeFromSuperlayer()
        b.window.layer.addSublayer(l)   // SwiftUI moved it out of the clip container
        b.engine.tick(scale: 1.25)
        #expect(b.engine.raisedCount == 1)
        empty.tearDown()
        b.tearDown()
    }

    @Test func aResetBySomeoneElseIsPutBackInTheSameTransaction() {
        let b = Bench()
        let l = b.drawn()
        b.pass()
        l.contentsScale = Self.native    // SwiftUI's render at an animation's end
        #expect(abs(l.contentsScale - b.density) < 1e-6, "the observer re-applied the density synchronously")
        l.contentsScale = l.contentsScale   // the same value: nothing to fix
        #expect(abs(l.contentsScale - b.density) < 1e-6)
        b.engine.kvoChanged(l)   // a direct call with nothing to do
        b.pass(1)
        l.contentsScale = 2   // restored: no longer observed
        #expect(l.contentsScale == 2)
        b.engine.kvoChanged(l)
        #expect(l.contentsScale == 2, "an engine at rest ignores it")
        b.tearDown()
    }

    @Test func theObserverOwnsItsRegistrations() {
        let layer = CALayer()
        let o = HeaderRasterKVOObserver(engine: nil)
        o.add(layer)
        o.add(layer)   // a second add changes nothing
        #expect(o.observed.count == 1)
        layer.contentsScale = 2   // notifies an engine-less observer: nothing happens
        o.observeValue(forKeyPath: nil, of: nil, change: nil, context: nil)
        o.removeAll()
        #expect(o.observed.count == 0)
        weak var weakObserver: HeaderRasterKVOObserver?
        autoreleasepool {
            let dying = HeaderRasterKVOObserver(engine: nil)
            weakObserver = dying
            dying.add(layer)
        }
        #expect(weakObserver == nil)
        layer.contentsScale = 3   // the deinit removed the registration: no notification reaches a freed observer
    }

    @Test func aLayerThatIsNotOneToOneKeepsItsFiltersAndIsRedrawnFromNothing() {
        let b = Bench()
        let inner = CALayer()
        inner.frame = CGRect(x: 0, y: 0, width: 200, height: 100)
        inner.transform = CATransform3DMakeRotation(0.4, 0, 0, 1)   // an extra user rotation
        b.stack.layer.addSublayer(inner)
        let l = b.drawn(into: inner)
        l.magnificationFilter = .trilinear
        b.pass()
        #expect(abs(l.contentsScale - b.density) < 1e-6)
        #expect(l.magnificationFilter == .trilinear && l.minificationFilter == .linear && l.contentsRect == CGRect(x: 0, y: 0, width: 1, height: 1),
                "refused by the 1:1 test: the layer's own filters and rect")
        b.pass(1)
        #expect(l.contentsScale == Self.native && l.contents == nil && l.needsDisplay(), "redrawn from nothing, in the same commit")
        l.displayIfNeeded()
        #expect(l.contents != nil)
        b.tearDown()
    }

    @Test func theWalkSkipsImagesStretchedLayersAndLayersWithoutADelegate() {
        let b = Bench()
        let image = b.drawn(store: false)
        image.contents = UIGraphicsImageRenderer(size: CGSize(width: 4, height: 4)).image { _ in }.cgImage
        let stretched = b.drawn(y: 50)
        stretched.contentsGravity = .resize
        let bare = CALayer()
        bare.frame = CGRect(x: 0, y: 100, width: 50, height: 20)
        bare.contentsScale = Self.native
        b.stack.layer.addSublayer(bare)
        let idle = b.drawn(y: 120, store: false)   // a delegate, no contents, drawn already: nothing to display
        idle.displayIfNeeded()
        idle.contents = nil
        b.pass()
        #expect(image.contentsScale == Self.native && stretched.contentsScale == Self.native && bare.contentsScale == Self.native)
        #expect(idle.contentsScale == Self.native, "no store and nothing to draw")
        #expect(b.engine.raisedCount == 0)
        b.tearDown()
    }

    @Test func aDelegateLessChildHoldingTheStoreMakesItsParentDrawn() {
        let b = Bench()
        let parent = CALayer()
        parent.delegate = b.delegate
        parent.frame = CGRect(x: 0, y: 150, width: 100, height: 30)
        parent.contentsScale = Self.native
        parent.contentsGravity = .topLeft
        b.stack.layer.addSublayer(parent)
        let withImage = CALayer()
        withImage.contents = UIGraphicsImageRenderer(size: CGSize(width: 4, height: 4)).image { _ in }.cgImage
        parent.addSublayer(withImage)
        b.pass()
        #expect(b.engine.raisedCount == 0, "a child that holds an image is not a store")
        let store = CALayer()
        store.frame = CGRect(x: 0, y: 0, width: 10, height: 10)
        store.delegate = b.delegate   // `displayIfNeeded` gives it a backing store
        store.setNeedsDisplay()
        store.displayIfNeeded()
        store.delegate = nil
        parent.addSublayer(store)
        #expect(store.contents != nil)
        b.engine.layoutPass()
        #expect(b.engine.raisedCount == 1 && abs(parent.contentsScale - b.density) < 1e-6)
        b.tearDown()
    }

    @Test func aPlatformViewGetsItsContentScaleFactorAndATieBiasedStoreAndComesBack() {
        let b = Bench()
        let v = b.platform(RasterBenchView())
        let original = v.contentScaleFactor
        b.pass()
        #expect(abs(v.contentScaleFactor - b.density) < 1e-6)
        #expect(v.layer.magnificationFilter == .nearest && v.layer.minificationFilter == .nearest)
        #expect(b.engine.raisedViewCount == b.baseViews + 1 && b.engine.raisedCount == 1)
        b.engine.tick(scale: 1.25)
        b.pass(1.5)   // a deeper pull: the cache writes the view's factor too
        #expect(abs(v.contentScaleFactor - original * 1.5) < 1e-6)
        let before = b.engine.layoutCount
        v.layer.addSublayer(CALayer())   // UIKit inserted a layer: the probe is asked for a layout pass
        b.window.layoutIfNeeded()
        pump(0.05)
        #expect(b.engine.layoutCount > before)
        b.pass(1)
        #expect(v.contentScaleFactor == original && v.layer.magnificationFilter == .linear && b.engine.raisedViewCount == 0 && b.engine.raisedCount == 0)
        b.tearDown()
    }

    @Test func aPlatformViewHoldingAnImageKeepsItsScaleFactor() {
        let b = Bench()
        let v = UIImageView(image: UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8)).image { _ in })
        b.platform(v, frame: CGRect(x: 10, y: 60, width: 40, height: 40))
        let original = v.contentScaleFactor
        b.pass()
        #expect(v.contentScaleFactor == original, "a view whose layer holds a CGImage keeps its factor (it sets the image's size)")
        #expect(b.engine.raisedViewCount == b.baseViews)
        b.pass(1)
        b.tearDown()
    }

    @Test func aMetalLayerAndAnAsynchronousLayerStopTheWalk() {
        let b = Bench()
        let metal = b.platform(RasterMetalView())
        let metalFactor = metal.contentScaleFactor
        let async = b.drawn(y: 110)
        async.drawsAsynchronously = true
        let inside = b.drawn(into: async)
        b.pass()
        #expect(metal.contentScaleFactor == metalFactor && b.engine.raisedViewCount == b.baseViews, "the walk never reached the metal view")
        #expect(async.contentsScale == Self.native && inside.contentsScale == Self.native, "the subtree keeps D69's rendering")
        b.tearDown()
    }

    @Test func aLayerWithoutContentsWhoseChildrenAreNotStoresIsLeftAlone() {
        let b = Bench()
        let parent = CALayer()
        parent.delegate = b.delegate
        parent.frame = CGRect(x: 0, y: 150, width: 100, height: 30)
        parent.contentsGravity = .topLeft
        b.stack.layer.addSublayer(parent)
        let child = CALayer()
        child.delegate = b.delegate   // a delegate: not the delegate-less drawing child
        parent.addSublayer(child)
        b.pass()
        #expect(b.engine.raisedCount == 0)
        b.tearDown()
    }

    @Test func theGateRefusesAPassThatRunsBeforeTheTransformAndCorrectsTheTicksWrite() {
        let b = Bench()
        let l = b.drawn()
        b.pass()
        #expect(abs(l.contentsScale - b.density) < 1e-6)
        // an update outside the display cycle: the tick writes 1.5, the model tree still carries 1.25
        b.engine.tick(scale: 1.5)
        #expect(abs(l.contentsScale - Self.native * 1.5) < 1e-6)
        b.engine.layoutPass()   // finds the model tree without this update's transform: puts back the committed one
        #expect(abs(l.contentsScale - b.density) < 1e-6 && abs(b.engine.factor - 1.25) < 1e-9)
        b.engine.tick(scale: 1.5)   // within 0.5 s of that pass: the tick checks too, and writes nothing
        #expect(abs(l.contentsScale - b.density) < 1e-6 && abs(b.engine.lastDensity - b.density) < 1e-6)
        b.engine.layoutPass()   // the layout pass at 1.5 again: still not carried: corrected, nothing to put back
        #expect(abs(l.contentsScale - b.density) < 1e-6)
        b.tearDown()
    }

    @Test func aProbeWithoutAClippingAncestorOrWithoutAWindowWritesNothing() {
        let unclipped = Bench(clipped: false)
        let l = unclipped.drawn()
        unclipped.pass()
        #expect(unclipped.engine.misses == 1 && l.contentsScale == Self.native && unclipped.engine.factor == 1)
        unclipped.tearDown()
        let engine = HeaderRasterEngine()   // never attached
        engine.tick(scale: 1.25)
        engine.layoutPass()
        #expect(engine.noWindow == 1 && engine.factor == 1)
    }

    @Test func aContainerThatAlsoHoldsTheBoundaryProbeIsRefused() {
        let b = Bench(boundaryInside: true)
        let l = b.drawn()
        b.pass()
        #expect(b.engine.refusals == 1 && l.contentsScale == Self.native && b.engine.factor == 1)
        #expect(b.engine.summary("t").contains("refusals=1") && b.engine.summary("t").contains("boundary=1"))
        b.tearDown()
    }

    @Test func theProbeReachingAWindowAttachesAndTheWarmUpReadsWithoutWriting() {
        HeaderRasterEngine.warmed = false
        let b = Bench()
        let l = b.drawn()
        #expect(b.engine.probe === b.probe, "attached when it reached the window")
        pump(0.7)
        #expect(HeaderRasterEngine.warmed)
        #expect(l.contentsScale == Self.native && b.engine.raisedCount == 0, "the warm-up wrote nothing")
        #expect(HeaderRasterEngine.warm(from: b.probe), "the read-only walk finds the drawn layer and observes it once")
        #expect(l.contentsScale == Self.native && b.engine.raisedCount == 0)
        HeaderRasterEngine.warmOnce(from: b.probe)   // once per process
        // no drawn layer under the probe: the walk climbs four superlayers and gives up
        let bare = Bench()
        #expect(HeaderRasterEngine.warm(from: bare.probe) == false)
        #expect(HeaderRasterEngine.warm(from: nil) == false)
        b.tearDown()
        bare.tearDown()
    }

    @Test func theStretchEffectHandsTheEngineItsScaleOnTheMainThreadAndStaysTheSameEffect() {
        let engine = HeaderRasterEngine()
        let live = HeaderLiveInput()
        let plain = HeaderStretchEffect(live: live)
        let withEngine = HeaderStretchEffect(live: live, raster: engine)
        let size = CGSize(width: 300, height: 240)
        #expect(plain.effectValue(size: size).isIdentity && withEngine.effectValue(size: size).isIdentity)
        var effect = withEngine
        let data = effect.animatableData
        effect.animatableData = data
        #expect(effect.animatableData == data)
    }

    @Test func dismantlingTheProbePutsTheHeaderBackButOnlyForTheEnginesOwnProbe() {
        let b = Bench()
        let l = b.drawn()
        b.pass()
        let stranger = HeaderRasterProbeView(engine: b.engine)
        HeaderRasterProbe.dismantleUIView(stranger, coordinator: ())
        HeaderRasterProbe.dismantleUIView(UIView(), coordinator: ())
        #expect(abs(l.contentsScale - b.density) < 1e-6, "a discarded probe never restores")
        HeaderRasterProbe.dismantleUIView(b.probe, coordinator: ())
        #expect(l.contentsScale == Self.native && b.engine.factor == 1)
        b.tearDown()
    }

    @Test func theProbesAreZeroSizeNonInteractiveAndOutOfTheAccessibilityTree() {
        let r = rig { text() }
        func views(_ v: UIView) -> [UIView] { [v] + v.subviews.flatMap(views) }
        let probes = views(r.window).filter { $0 is HeaderRasterProbeView || $0 is HeaderRasterBoundaryView }
        #expect(probes.count == 2, "one inner, one outer")
        for v in probes {
            #expect(v.bounds.size == .zero && !v.isUserInteractionEnabled && !v.isAccessibilityElement && v.accessibilityElementsHidden)
        }
        unhost(r.window)
    }
}

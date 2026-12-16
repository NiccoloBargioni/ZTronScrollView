#if canImport(UIKit) && os(iOS)
import SwiftUI
import Testing
import UIKit
import ZTronScrollPhysics
@testable import ZTronScrollView

// S3 step 7 (design docs/design/SHEET-parity.md §5 item 9, §14.2 step 7): the occlusion mark. The gate's decision is the core's
// (`SheetTouchGate`), pinned here with the proxy view; the recognizer and its attachment are driven through a real hosted adapter in
// a fake sheet. Per OS: from 18 the pan needs a mark for its own touch; on ≤ 17 (and with the capability forced off) nothing is
// attached and the pan asks for none, exactly as before the step.

@MainActor
@Suite(.serialized, .claimHooks, .sheetGate)
struct SheetTouchMarkTests {
    init() {
        ScrollViewWindows.retireFinished()
        ControlClaimRoutePolicy.override = .sheetCheck
        ViewWindowFinder.sceneSource = { [] }
        ZTronRenderCounters.reset()
        ZTronAvailability.forceFallback(.sheetTouchMark, false)
    }

    // MARK: The gate's rule (core + proxy view)

    /// A proxy with the pan's gate wired as the placement does it, the mark source `source`.
    private func proxy(_ source: SheetMarkSource) -> SheetProxyView {
        let proxy = SheetProxyView(frame: CGRect(x: 0, y: 0, width: 200, height: 300))
        proxy.apply(SheetProxyWrite(geometry: SheetProxyViewTests.Rig.geometry(), offset: nil), supportsPerAxisBounce: true)
        proxy.markSource = source
        return proxy
    }

    private func begins(_ p: SheetProxyView) -> Bool { p.gestureRecognizerShouldBegin(p.panGestureRecognizer) }

    @Test func aMarkedTouchIsAcceptedAndAnUnmarkedOneRefused() {
        let p = proxy(.representable)
        _ = p.receive(touchDownAt: 5, location: CGPoint(x: 10, y: 10), isFirstTouch: true)
        #expect(!begins(p), "no mark: a drag that starts on an overlay above the viewport is left alone")
        _ = p.receive(touchDownAt: 5, location: CGPoint(x: 10, y: 10), isFirstTouch: true)
        p.mark(touchDownAt: 5)
        #expect(begins(p))
    }

    @Test func theToleranceIsZeroPointOneMillisecondsBothWays() {
        let tolerance = SheetTouchGate.timeTolerance
        #expect(tolerance == 1e-4)
        for (offset, accepted) in [(0.0, true), (tolerance * 0.9, true), (-tolerance * 0.9, true),
                                   (tolerance * 1.1, false), (-tolerance * 1.1, false), (0.001, false)] {
            let p = proxy(.representable)
            _ = p.receive(touchDownAt: 7, location: CGPoint(x: 10, y: 10), isFirstTouch: true)
            p.mark(touchDownAt: 7 + offset)
            #expect(begins(p) == accepted, "offset \(offset)")
        }
    }

    @Test func aStaleMarkFromAPreviousTouchIsRefused() {
        let p = proxy(.representable)
        _ = p.receive(touchDownAt: 3, location: CGPoint(x: 10, y: 10), isFirstTouch: true)
        p.mark(touchDownAt: 3)
        #expect(begins(p), "the first touch was marked")
        // The next touch lands on an overlay: the stamp sees it, the viewport's recognizer does not.
        _ = p.receive(touchDownAt: 9, location: CGPoint(x: 10, y: 10), isFirstTouch: true)
        #expect(!begins(p), "the old mark belongs to another touch")
        // A tap never ended the gate (no pan state): the stale mark is still refused at the next touch.
        _ = p.receive(touchDownAt: 12, location: CGPoint(x: 10, y: 10), isFirstTouch: true)
        p.mark(touchDownAt: 12)
        _ = p.receive(touchDownAt: 15, location: CGPoint(x: 10, y: 10), isFirstTouch: true)
        #expect(!begins(p))
    }

    @Test func aMarkIsOnlyForTheSequencesFirstTouch() {
        let p = proxy(.representable)
        _ = p.receive(touchDownAt: 2, location: CGPoint(x: 10, y: 10), isFirstTouch: true)
        p.mark(touchDownAt: 2)
        // A second finger follows the first one's answer and carries no mark of its own.
        #expect(p.receive(touchDownAt: 2.4, location: CGPoint(x: 50, y: 50), isFirstTouch: false))
        #expect(begins(p), "the first touch's mark still stands")
    }

    // M3a / M3b (SHEET-parity 14.3c): a touch is known by its time and its window place, and the pan begins when ANY accepted touch was marked.
    private let overlay = CGPoint(x: 60, y: 80), viewport = CGPoint(x: 150, y: 220)

    @Test func aSecondFingerOnTheViewportCarriesTheMarkWhileTheFirstHoldsAnOverlay() {      // M3a
        let p = proxy(.representable)
        _ = p.receive(touchDownAt: 1, location: CGPoint(x: 10, y: 10), isFirstTouch: true, windowPoint: overlay)
        #expect(!p.gate.shouldBegin(source: .representable), "the overlay finger alone: no mark (O1)")
        _ = p.receive(touchDownAt: 4, location: .zero, isFirstTouch: false, windowPoint: viewport)
        #expect(!p.gate.shouldBegin(source: .representable), "the second finger is not marked yet")
        p.mark(touchDownAt: 4, at: viewport)
        #expect(begins(p), "native tracks the finger that lands on the scroll view")
    }

    @Test func aSecondFingerOnTheOverlayDoesNotTakeTheFirstFingersMark() {
        let p = proxy(.representable)
        _ = p.receive(touchDownAt: 1, location: CGPoint(x: 10, y: 10), isFirstTouch: true, windowPoint: viewport)
        p.mark(touchDownAt: 1, at: viewport)
        _ = p.receive(touchDownAt: 4, location: .zero, isFirstTouch: false, windowPoint: overlay)
        #expect(begins(p), "the first finger's mark stands")
    }

    @Test func twoTouchesOfOneEventAreToldApartByTheirPlace() {                              // M3b
        let p = proxy(.representable)
        _ = p.receive(touchDownAt: 5, location: CGPoint(x: 10, y: 10), isFirstTouch: true, windowPoint: overlay)
        _ = p.receive(touchDownAt: 5, location: .zero, isFirstTouch: false, windowPoint: viewport)
        #expect(!p.gate.shouldBegin(source: .representable))
        p.mark(touchDownAt: 5, at: viewport)
        #expect(begins(p), "the viewport finger is marked, whichever the stamp took first")
        // A mark at the overlay's time and another place matches neither finger.
        let q = proxy(.representable)
        _ = q.receive(touchDownAt: 5, location: CGPoint(x: 10, y: 10), isFirstTouch: true, windowPoint: overlay)
        q.mark(touchDownAt: 5, at: CGPoint(x: 300, y: 300))
        #expect(!q.gate.shouldBegin(source: .representable), "equal times, other place: not the same touch")
        q.mark(touchDownAt: 5, at: CGPoint(x: overlay.x + 0.2, y: overlay.y - 0.2))
        #expect(begins(q), "the same place within half a point")
    }

    @Test func aLaterFingerOfARefusedSequenceIsIgnoredAndTheMarksAreBounded() {
        let p = proxy(.representable)
        #expect(!p.receive(touchDownAt: 1, location: CGPoint(x: 900, y: 900), isFirstTouch: true, windowPoint: overlay))
        #expect(!p.receive(touchDownAt: 2, location: CGPoint(x: 10, y: 10), isFirstTouch: false, windowPoint: viewport))
        p.mark(touchDownAt: 2, at: viewport)
        #expect(!begins(p), "the first touch was outside the frame: the sequence is not the proxy's")
        var g = SheetTouchGate()
        for i in 0..<(SheetTouchGate.markCapacity + 5) { g.mark(touchDownAt: Double(i)) }
        #expect(g.markedTouches.count == SheetTouchGate.markCapacity && g.markedTouches.first?.time == 5)
    }

    @Test func aGateWithoutAMarkSourceNeedsNoMark() {
        let p = proxy(.none)
        _ = p.receive(touchDownAt: 5, location: CGPoint(x: 10, y: 10), isFirstTouch: true)
        #expect(begins(p), "≤ 17 keeps the answer it had before the step")
    }

    @Test func theMarkSourceFollowsTheOSAndTheCapability() {
        #expect(SheetMarkSource.resolve(osMajor: 17, capabilityAvailable: true) == .none)
        #expect(SheetMarkSource.resolve(osMajor: 18, capabilityAvailable: true) == .representable)
        #expect(SheetMarkSource.resolve(osMajor: 27, capabilityAvailable: false) == .none, "a forced fallback is the ≤ 17 arm")
        let os = ZTronDragPathSelector.osMajor
        #expect(SheetMarkSource.current == (os >= 18 ? .representable : .none))
        ZTronAvailability.forceFallback(.sheetTouchMark, true)
        #expect(SheetMarkSource.current == .none)
        ZTronAvailability.forceFallback(.sheetTouchMark, false)
        #expect(ZTronAvailability.isAvailable(.sheetTouchMark) == (os >= 18))
    }

    // MARK: The recognizer

    @Test func theRecognizerMarksEveryTouchWithItsPlaceAndFailsAtOnce() {
        let g = SheetTouchMarkRecognizer()
        let view = UIView(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        view.addGestureRecognizer(g)
        #expect(!g.cancelsTouchesInView && !g.delaysTouchesBegan && !g.delaysTouchesEnded && g.delegate == nil)
        var marks: [TimeInterval] = []
        var places: [CGPoint] = []
        g.onMark = { marks.append($0); places.append($1) }
        let a = ProxyTouch(), b = ProxyTouch()
        a.time = 8.0002
        a.at = CGPoint(x: 3, y: 4)
        b.time = 8.0001
        b.at = CGPoint(x: 5, y: 6)
        g.touchesBegan([a, b], with: UIEvent())
        #expect(marks.sorted() == [8.0001, 8.0002] && places.contains(a.at) && places.contains(b.at) && places.count == 2,
                "one mark per touch (M3b: equal times are told apart by place); a real sequence ends in `.failed` at once (`state` only moves inside UIKit's own event loop; the UI rows run it)")
        // Without a listener it is inert (the binding went away).
        let h = SheetTouchMarkRecognizer()
        view.addGestureRecognizer(h)
        h.touchesBegan([a], with: UIEvent())
        #expect(h.onMark == nil)
    }

    // MARK: The attachment in a fake sheet

    @MainActor private struct Sheet {
        let scene = SceneRig.sheet()
        let coordinator: PanCoordinator
        let state = ZTronDragPathState()
        var hosting: UIHostingController<AnyView>!

        init() {
            ViewWindowFinder.sceneSource = scene.scene()
            coordinator = withOSPath(.preferred) { PanCoordinator(state: makeState(.preferred), axes: .vertical) }
        }

        var binding: SheetProxyBinding? { state.sheetProxy as? SheetProxyBinding }
        var shell: SheetProxyShell? { binding?.route.placement?.shell }
    }

    private func host(_ sheet: inout Sheet, content: AnyView = AnyView(Color.red), outer: (AnyView) -> AnyView = { $0 }) {
        let adapted = content.frame(width: 400, height: 200)
            .modifier(PanGestureAdapter(coordinator: sheet.coordinator, axes: .vertical, pathState: sheet.state))
        let hosting = UIHostingController(rootView: outer(AnyView(adapted)))
        let controller = sheet.scene.sheet
        controller.addChild(hosting)
        hosting.view.frame = CGRect(x: 0, y: 0, width: 400, height: 400)
        controller.view.addSubview(hosting.view)
        hosting.didMove(toParent: controller)
        sheet.scene.window.layoutIfNeeded()
        pump(0.4)
        sheet.hosting = hosting
        // The proxy is a UIScrollView: keep this fake sheet's window (and so the proxy's address) allocated, as every test that
        // hosts a scroll view does on 26+ (DBG-s9), or the process-wide invalidation count at a reused address passes 40.
        ScrollViewWindows.keepIfScrolling(sheet.scene.window)
    }

    /// SwiftUI vends a representable's recognizer only inside a real scene, so the rig never holds the recognizer and
    /// `uikit.sheet.mark.made` always reads 0 here: nothing in this suite claims the recognizer is (or is not) attached. Its
    /// creation, `isEnabled` and the occlusion are the UI rows' (`SheetRowsUITests` O1 / O5 read `mk.made` and
    /// `c.uikit.sheet.mark` from the readout with the gate on and off, on every OS, positive and negative). Here: the proxy asks for the
    /// mark exactly where the attachment is chosen (one latched source), and the binding's report reaches the pan's gate.
    @Test func inASheetTheProxyAsksForTheMarkTheOSHasAndTheBindingReportsIt() {
        var sheet = Sheet()
        host(&sheet)
        let binding = try! #require(sheet.binding)
        #expect(binding.route.placement?.isPlaced == true && sheet.state.sheetAttribution == .sheet)
        let shell = try! #require(sheet.shell)
        #expect(shell.view.markSource == SheetMarkSource.current && binding.markSource == shell.view.markSource)
        #expect(shell.view.markSource == (ZTronDragPathSelector.osMajor >= 18 ? .representable : .none))
        _ = shell.view.receive(touchDownAt: 11, location: CGPoint(x: 10, y: 10), isFirstTouch: true)
        binding.mark(touchDownAt: 30)                                       // another touch's mark
        #expect(shell.view.gate.shouldBegin(source: .none) && !shell.view.gate.shouldBegin(source: .representable))
        binding.mark(touchDownAt: 11)
        #expect(shell.view.gate.shouldBegin(source: .representable))
        #expect(ZTronRenderCounters.value("uikit.sheet.mark") == 2)
    }

    @Test func aForcedFallbackMakesTheProxyAskForNoMark() {
        ZTronAvailability.forceFallback(.sheetTouchMark, true)
        defer { ZTronAvailability.forceFallback(.sheetTouchMark, false) }
        var sheet = Sheet()
        host(&sheet)
        #expect(sheet.binding?.markSource == SheetMarkSource.none && sheet.shell?.view.markSource == SheetMarkSource.none)
        let pass = sheet.shell?.view.receive(touchDownAt: 1, location: CGPoint(x: 10, y: 10), isFirstTouch: true)
        #expect(pass == true && sheet.shell?.view.gate.shouldBegin(source: SheetMarkSource.current) == true, "no mark asked")
    }

    /// The source is latched once per view: toggling the capability later (DEBUG, tests) changes neither the pan's request nor the
    /// adapter's attachment, which read `binding.markSource` alike (the review's note: the two ends must not disagree).
    @Test func theMarkSourceIsLatchedForTheViewsLife() {
        let before = SheetMarkSource.current
        var sheet = Sheet()
        host(&sheet)
        let binding = try! #require(sheet.binding)
        let shell = try! #require(sheet.shell)
        #expect(binding.markSource == before && shell.view.markSource == before)
        ZTronAvailability.forceFallback(.sheetTouchMark, true)
        defer { ZTronAvailability.forceFallback(.sheetTouchMark, false) }
        #expect(SheetMarkSource.current == .none && binding.markSource == before && binding.route.placement?.markSource == before)
    }

    @Test func withTheGateOffOrOutsideTheProxysScopeNoBindingExists() {
        // Gate off: no binding, no placement, so the attachment has no source to attach with.
        var off = Sheet()
        SheetProxyGate.$testOverride.withValue(false) { host(&off) }
        #expect(off.binding == nil)
        // Gate on, the view opted out of sheets: the same.
        var out = Sheet()
        host(&out, outer: { AnyView($0.ztronScrollUIKitPan([])) })
        #expect(out.binding == nil)
        // A view that is not in a sheet at all: the route is built, the proxy is not, and no touch is ever marked.
        let plain = Sheet()
        let window = IdentityWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 800))
        let adapted = Color.red.frame(width: 400, height: 200)
            .modifier(PanGestureAdapter(coordinator: plain.coordinator, axes: .vertical, pathState: plain.state))
        window.rootViewController = UIHostingController(rootView: adapted)
        window.makeKeyAndVisible()
        pump(0.4)
        #expect(plain.shell == nil && plain.coordinator.dragPath != .sheetProxy(.hit))
        #expect(ZTronRenderCounters.value("uikit.sheet.made") == 0 && ZTronRenderCounters.value("uikit.sheet.mark") == 0)
        if let binding = plain.binding {
            binding.mark(touchDownAt: 1)                                    // a mark without a placed proxy changes nothing
            #expect(binding.route.placement?.shell == nil)
        }
        window.rootViewController = UIViewController()
        pump(0.1)
    }
}
#endif

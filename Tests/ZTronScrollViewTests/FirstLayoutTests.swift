import SwiftUI
import Testing
import ZTronScrollPhysics
@testable import ZTronScrollView

/// SPEC S7 "First layout" (D48, `docs/design/S7-first-layout.md`). A viewport SIZE change delivered in the run-loop turn of the first
/// layout is the first layout again, because nothing has been drawn: an iOS 18.x sheet lays its content out at the large detent first and at
/// the requested detent right after, in one turn (content size 402 x 2640, viewport 713.7 then 375.7). One `endOfTurn()` later the same change is
/// a resize and keeps the visible center. The turn boundary is explicit in these tests, as it is in `ResizeStateTests`.
@MainActor
@Suite(.serialized)
struct FirstLayoutTests {
    func vp(_ w: CGFloat, _ h: CGFloat, _ safe: EdgeInsets = EdgeInsets()) -> ViewportMetrics {
        ViewportMetrics(size: CGSize(width: w, height: h), safeArea: safe)
    }
    let home = EdgeInsets(top: 0, leading: 0, bottom: 34, trailing: 0)
    let content = CGSize(width: 402, height: 2640)

    // MARK: the rule

    @Test(arguments: OSPath.allCases) func aSizeChangeInTheFirstTurnIsTheFirstLayoutAgain(path: OSPath) {
        let s = makeState(path)
        let d = InsetDelegate(); s.delegate = d
        let redone = ZTronRenderCounters.value("resize.firstLayoutRedone"), resizes = ZTronRenderCounters.value("resize.viewport")
        s.setViewport(vp(402, 713.7, home))                 // the large detent
        s.setContentSize(content)
        #expect(s.isInFirstLayoutTurn)
        s.setViewport(vp(402, 375.7, home))                 // the requested detent, same turn
        #expect(s.contentOffset == .zero, "no half-delta: \(s.contentOffset)")
        #expect(s.peek.metrics.viewportSize == CGSize(width: 402, height: 375.7), "the committed viewport is the final one")
        #expect(!s.peek.metrics.resize.isOpen && s.resizeIntent == nil && s.phase == .idle && !s.isClockRunning)
        #expect(s.peek.metrics.resize.current.viewport == CGSize(width: 402, height: 375.7) && s.peek.metrics.resize.previous == s.peek.metrics.resize.current,
                "the commit is plain and describes the final geometry")
        #expect(!d.log.contains("didScroll"), "the offset never moved: \(d.log)")
        #expect(ZTronRenderCounters.value("resize.firstLayoutRedone") == redone + 1)
        #expect(ZTronRenderCounters.value("resize.viewport") == resizes, "the center rule never ran")
    }

    /// S7 pinned: the same two layouts one turn apart are a resize, and the visible center (content y 400 of an 800 pt viewport) stays centred.
    @Test(arguments: OSPath.allCases) func theSameChangeOneTurnLaterKeepsTheVisibleCentre(path: OSPath) {
        let s = makeState(path)
        s.setContentSize(content)
        s.setViewport(vp(402, 800))
        s.endOfTurn()
        #expect(!s.isInFirstLayoutTurn)
        s.setViewport(vp(402, 400))
        #expect(s.peek.metrics.resize.isOpen && s.resizeIntent != nil)
        s.closeResize()
        #expect(abs(s.contentOffset.y - 200) < 1e-6, "\(s.contentOffset)")
    }

    /// The hop that ends the turn is the production one (`DispatchQueue.main.async`), scheduled by the first layout itself.
    @Test(arguments: OSPath.allCases) func theHopEndsTheTurnByItself(path: OSPath) async {
        let s = makeState(path)
        s.setContentSize(content)
        s.setViewport(vp(402, 800))
        #expect(s.isInFirstLayoutTurn)
        try? await Task.sleep(nanoseconds: 150_000_000)
        #expect(!s.isInFirstLayoutTurn)
        s.setViewport(vp(402, 400))
        #expect(s.peek.metrics.resize.isOpen, "a later turn takes the center rule")
    }

    @Test(arguments: OSPath.allCases) func growingAndShrinkingKeepTheStartEdgeIncludingTheFinalInsets(path: OSPath) {
        let s = makeState(path)
        s.setContentSize(content)
        s.setViewport(vp(402, 400, EdgeInsets(top: 59, leading: 0, bottom: 34, trailing: 0)))
        #expect(s.contentOffset.y == -59)
        s.setViewport(vp(402, 800, EdgeInsets(top: 47, leading: 0, bottom: 34, trailing: 0)))   // grows, the bar settles
        #expect(s.contentOffset.y == -47 && s.adjustedContentInset.top == 47 && !s.peek.metrics.resize.isOpen)
        s.setViewport(vp(402, 300, EdgeInsets(top: 20, leading: 0, bottom: 0, trailing: 0)))    // shrinks
        #expect(s.contentOffset.y == -20 && s.adjustedContentInset.bottom == 0 && !s.peek.metrics.resize.isOpen)
    }

    @Test(arguments: OSPath.allCases) func threeLayoutsInOneTurnAreOneFirstLayout(path: OSPath) {
        let s = makeState(path)
        s.setContentSize(content)
        s.setViewport(vp(402, 800))
        s.setViewport(vp(402, 400))
        s.setViewport(vp(402, 600))
        #expect(s.contentOffset == .zero && !s.peek.metrics.resize.isOpen && s.peek.metrics.viewportSize.height == 600)
        s.endOfTurn()
        s.setViewport(vp(402, 500))
        #expect(s.peek.metrics.resize.isOpen)
    }

    /// A view created while its container rotates: the portrait size was never drawn, the landscape one wins, and the next rotation keeps the center.
    @Test(arguments: OSPath.allCases) func aViewCreatedMidRotationTakesTheFinalGeometry(path: OSPath) {
        let s = makeState(path)
        s.setContentSize(CGSize(width: 393, height: 3000))
        s.setViewport(vp(393, 852))
        s.setViewport(vp(852, 393))
        #expect(s.contentOffset == .zero && s.resizeIntent == nil && !s.peek.metrics.resize.isOpen)
        s.endOfTurn()
        s.setViewport(vp(393, 852))
        #expect(s.peek.metrics.resize.isOpen && s.resizeIntent != nil)
    }

    // MARK: what ends the window

    @Test(arguments: OSPath.allCases) func aFingerInTheFirstTurnEndsTheWindow(path: OSPath) {
        let s = makeState(path)
        s.setContentSize(content)
        s.setViewport(vp(402, 800))
        s.track(offset: CGPoint(x: 0, y: 100), zoom: 1)
        #expect(!s.isInFirstLayoutTurn)
        s.setViewport(vp(402, 400))
        #expect(s.peek.metrics.resize.isOpen)
        s.closeResize()
        #expect(abs(s.contentOffset.y - 300) < 1e-6, "a moved view keeps its visible center: \(s.contentOffset)")
    }

    @Test(arguments: OSPath.allCases) func aProgrammaticOffsetOrZoomInTheFirstTurnEndsTheWindow(path: OSPath) {
        for command in 0..<2 {
            let s = makeState(path)
            s.zoomLimits = ZoomLimits(min: .absolute(1), max: .absolute(4))
            s.setContentSize(content)
            s.setViewport(vp(402, 800))
            if command == 0 { s.setContentOffset(CGPoint(x: 0, y: 100), animated: false) } else { s.setZoomScale(2, animated: false) }
            #expect(!s.isInFirstLayoutTurn, "command \(command)")
            s.setViewport(vp(402, 400))
            #expect(s.peek.metrics.resize.isOpen, "command \(command): the center rule")
        }
    }

    @Test(arguments: OSPath.allCases) func aZeroViewportDoesNotOpenTheTurn(path: OSPath) {
        let s = makeState(path)
        s.setContentSize(CGSize(width: 28, height: 2640))
        s.setViewport(vp(28, 0))                            // the 17.5 sheet's first pane: ignored
        #expect(!s.isInFirstLayoutTurn)
        s.setViewport(vp(393, 365, home))                   // the first real layout opens it
        #expect(s.isInFirstLayoutTurn && s.contentOffset == .zero)
    }

    // MARK: what is evaluated again

    /// `defaultScrollAnchor(.bottom)` places the first layout in the final geometry, and the library's own write leaves the turn open for a third one.
    @Test(arguments: OSPath.allCases) func theInitialOffsetIsEvaluatedInTheFinalGeometry(path: OSPath) {
        let s = makeState(path)
        s.initialOffsetAnchor = .bottom
        s.setContentSize(content)
        s.setViewport(vp(402, 800))
        #expect(s.contentOffset.y == 1840 && s.isInFirstLayoutTurn)
        s.setViewport(vp(402, 400))
        #expect(s.contentOffset.y == 2240, "bottom of the medium geometry, not the large one shifted by the center rule")
        s.setViewport(vp(402, 600))
        #expect(s.contentOffset.y == 2040 && !s.peek.metrics.resize.isOpen)
        s.endOfTurn()
        s.setViewport(vp(402, 500))
        s.closeResize()
        #expect(abs(s.contentOffset.y - 2090) < 1e-6, "from the next turn the center rule keeps the center: 2040 + 300 - 250")
    }

    /// A developer `.sizeChanges` anchor keeps what was visible; inside the first turn nothing was.
    @Test(arguments: OSPath.allCases) func aSizeChangesOverrideAppliesFromTheNextTurnOnly(path: OSPath) {
        let s = makeState(path)
        s.sizeChangesAnchor = .bottom
        s.setContentSize(content)
        s.setViewport(vp(402, 800))
        s.setViewport(vp(402, 400))
        #expect(s.contentOffset.y == 0 && !s.peek.metrics.resize.isOpen)
        s.endOfTurn()
        s.setViewport(vp(402, 300))
        s.closeResize()
        #expect(abs(s.contentOffset.y - 100) < 1e-6, "the content point at the bottom (y 400) stays at the bottom of the shorter viewport")
    }

    /// Content sized from the viewport that arrives AFTER the final viewport (a layout of pages as tall as the viewport): the initial `.bottom` is placed
    /// against the geometry the turn ends with, not against the stale content of the first viewport.
    @Test(arguments: OSPath.allCases) func theInitialOffsetFollowsContentThatArrivesAfterTheFinalViewport(path: OSPath) {
        let s = makeState(path)
        s.initialOffsetAnchor = .bottom
        s.setViewport(vp(402, 376))
        s.setContentSize(CGSize(width: 402, height: 1880))           // five pages of the first viewport (5 x 376)
        #expect(s.contentOffset.y == 1504)
        s.setViewport(vp(402, 714))                                   // the final viewport; its content is not measured yet
        s.setContentSize(CGSize(width: 402, height: 3570))            // five pages of the final one (5 x 714)
        #expect(s.contentOffset.y == 2856, "the bottom of the final content: \(s.contentOffset.y)")
        #expect(s.isInFirstLayoutTurn && !s.peek.metrics.resize.isOpen)
        s.endOfTurn()
        s.setContentSize(CGSize(width: 402, height: 3670))            // a later turn, before any move: D55 (a) applies the anchor again on 27+
        let held = ZTronScrollState.reappliesInitialAnchor             // (SwiftUI 27.0), the idle rule keeps the offset below 27
        #expect(s.contentOffset.y == (held ? 2956 : 2856), "\(s.contentOffset.y)")
    }

    /// A callback delivered with the library's own placement that scrolls is a real intervention: the turn closes and the anchor is not applied over it.
    @MainActor final class ScrollingDelegate: ZTronScrollViewDelegate {
        var onScroll: ((ZTronScrollState) -> Void)?
        func scrollViewDidScroll(_ state: ZTronScrollState) { let f = onScroll; onScroll = nil; f?(state) }
    }

    @Test(arguments: OSPath.allCases) func aCallbackThatScrollsDuringThePlacementClosesTheTurn(path: OSPath) {
        let s = makeState(path)
        let d = ScrollingDelegate(); s.delegate = d
        s.initialOffsetAnchor = .bottom
        s.setContentSize(content)
        d.onScroll = { $0.setContentOffset(CGPoint(x: 0, y: 100), animated: false) }
        s.setViewport(vp(402, 800))                                   // the placement at 1840 delivers didScroll, the delegate moves the view to 100
        #expect(s.contentOffset.y == 100 && !s.isInFirstLayoutTurn, "the delegate's move wins and ends the turn")
        s.setViewport(vp(402, 400))                                   // a later size change in the same turn is a resize now
        #expect(s.peek.metrics.resize.isOpen)
        s.closeResize()
        #expect(abs(s.contentOffset.y - 300) < 1e-6, "the center of the moved view is kept (100 + 400 - 200), not the bottom anchor: \(s.contentOffset.y)")
    }

    /// S7 Zoom: a scale clamped up to the fit of the large viewport settles at the fit of the final one; a scale that was never clamped is kept.
    @Test(arguments: OSPath.allCases) func aZoomAtFitSettlesAtTheFitOfTheFinalViewport(path: OSPath) {
        let s = makeState(path)
        s.zoomLimits = ZoomLimits(min: .fit, max: .absolute(8))
        s.setContentSize(CGSize(width: 200, height: 200))             // smaller than any detent: the first layout clamps 1 up to the fit
        s.setViewport(vp(402, 714))
        #expect(abs(s.zoomScale - 402.0 / 200.0) < 1e-9, "fit of the large viewport (width bound): \(s.zoomScale)")
        s.setViewport(vp(402, 376))
        #expect(abs(s.zoomScale - 376.0 / 200.0) < 1e-9, "fit of the final viewport: \(s.zoomScale)")
        #expect(!s.peek.metrics.resize.isOpen && s.contentOffset == .zero)
        let kept = makeState(path)
        kept.zoomLimits = ZoomLimits(min: .fit, max: .absolute(8))
        kept.setContentSize(CGSize(width: 1000, height: 3000))        // fit < 1: the scale 1 was never clamped
        kept.setViewport(vp(402, 714))
        kept.setViewport(vp(402, 376))
        #expect(kept.zoomScale == 1 && abs(kept.minimumZoomScale - 376.0 / 3000.0) < 1e-9)
        // Any viewport-relative bound, not only fit: `.fill` clamps 1 up to 1.6 in the 400 x 800 viewport (1000 x 500 content), which never lasted;
        // a first layout in the final 400 x 376 viewport (fill 0.752) leaves 1 alone.
        let fill = makeState(path)
        fill.zoomLimits = ZoomLimits(min: .fill, max: .absolute(8))
        fill.setContentSize(CGSize(width: 1000, height: 500))
        fill.setViewport(vp(400, 800))
        #expect(abs(fill.zoomScale - 1.6) < 1e-9, "\(fill.zoomScale)")
        fill.setViewport(vp(400, 376))
        #expect(fill.zoomScale == 1 && abs(fill.minimumZoomScale - 0.752) < 1e-9, "\(fill.zoomScale)")
    }

    @Test(arguments: OSPath.allCases) func zoomLimitsAndObserversSeeTheFinalViewport(path: OSPath) {
        let s = makeState(path)
        let d = InsetDelegate(); s.delegate = d
        s.zoomLimits = ZoomLimits(min: .fit, max: .absolute(4))
        s.setContentSize(content)
        s.setViewport(vp(402, 800, home))
        s.setViewport(vp(402, 400, EdgeInsets()))
        #expect(abs(s.minimumZoomScale - 400.0 / 2640.0) < 1e-9, "the fit scale of the final viewport: \(s.minimumZoomScale)")
        #expect(d.log.filter { $0 == "inset" }.count == 2, "one adjusted-inset callback per inset change: \(d.log)")
        #expect(s.adjustedContentInset == EdgeInsets())
    }
}

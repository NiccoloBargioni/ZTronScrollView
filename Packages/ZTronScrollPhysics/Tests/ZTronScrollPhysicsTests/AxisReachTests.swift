import CoreGraphics
import Foundation
import Testing
@testable import ZTronScrollPhysics

/// D100: `AxisReach`, a minimum end bound on one axis (a scaling header's collapse travel over content that fits).
@Suite struct AxisReachTests {
    // Demo-like axis: viewport 844, insets top 240 (the header's rest) + 34, 3 rows of 50 pt.
    static func axis(content: CGFloat = 150, top: CGFloat = 240, bottom: CGFloat = 34, alignment: CGFloat = 0.5,
                     reach: AxisReach? = nil) -> AxisGeometry {
        AxisGeometry(viewportLength: 844, unscaledContentLength: content,
                     insets: AxisInsets(start: top, end: bottom), alignment: alignment, reach: reach)
    }

    @Test func nilReachIsTodaysBoundsBitForBit() {
        var rng = SplitMix64(seed: 100)
        for _ in 0..<200 {
            let v = CGFloat.random(in: 0...2000, using: &rng)
            let c = CGFloat.random(in: 0...4000, using: &rng)
            let s = CGFloat.random(in: 0.25...4, using: &rng)
            let ins = AxisInsets(start: .random(in: -50...400, using: &rng), end: .random(in: -50...400, using: &rng))
            let g = AxisGeometry(viewportLength: v, unscaledContentLength: c, insets: ins,
                                 alignment: .random(in: 0...1, using: &rng))
            let today = AxisBounds(contentLength: c * s, viewportLength: v, insets: ins)
            #expect(g.bounds(at: s) == today)
            #expect(g.contentBounds(at: s) == today)
        }
    }

    @Test func reachBelowAtAndAboveTheContentMax() {
        // Long content: contentMax = 2000 + 34 − 844 = 1190.
        let long = Self.axis(content: 2000)
        let cmax = long.contentBounds(at: 1).max
        #expect(cmax == 1190)
        for (end, expected) in [(CGFloat(500), cmax), (cmax, cmax), (CGFloat(1500), CGFloat(1500))] {
            var g = long
            g.reach = AxisReach(origin: end - 176, length: 176, freeShare: 0)
            #expect(g.bounds(at: 1).max == expected)
            #expect(g.bounds(at: 1).min == -240)
        }
    }

    @Test func fittingContentGetsTheTravel() {
        // Fitting: contentMax = min = −240. Reach origin = hold.bottom − base = −240, band 176 → max = −64.
        let g = Self.axis(reach: AxisReach(origin: -240, length: 176))
        #expect(g.contentBounds(at: 1) == AxisBounds(min: -240, max: -240))
        #expect(g.bounds(at: 1) == AxisBounds(min: -240, max: -64))
        #expect(g.bounds(at: 1).isScrollable)
        #expect(!g.contentBounds(at: 1).isScrollable)
        // The lift share: free = 844 − 274 − 150 = 420, L = 0.5 · 420 = 210 → max = −240 + 176 + 210.
        var f = g
        f.reach = AxisReach(origin: -240, length: 176, freeShare: 0.5)
        #expect(f.freeLength(at: 1) == 420)
        expectClose(f.bounds(at: 1).max, -240 + 176 + 210, 1e-9)
    }

    @Test func freeShareTimesFreeIsThePaddingOverAlignment() {
        var rng = SplitMix64(seed: 7)
        for _ in 0..<200 {
            let a = CGFloat.random(in: 0.05...1, using: &rng)
            let g = Self.axis(content: .random(in: 0...900, using: &rng), alignment: a,
                              reach: AxisReach(origin: 0, length: 0, freeShare: a))
            for s in [CGFloat(0.5), 1, 2] {
                expectClose(g.reach!.freeShare * g.freeLength(at: s), g.alignmentPadding(at: s), 1e-9)
            }
        }
    }

    @Test func paddingAndPlacementIgnoreTheReach() {
        let plain = Self.axis()
        let reached = Self.axis(reach: AxisReach(origin: -240, length: 176, freeShare: 0.5))
        for s in [CGFloat(0.5), 1, 3] {
            #expect(plain.alignmentPadding(at: s) == reached.alignmentPadding(at: s))
        }
        #expect(plain.visibleCenter == reached.visibleCenter)
        #expect(plain.adjustedViewportLength == reached.adjustedViewportLength)
    }

    @Test func continuousAcrossTheFitPartialAndOverflowKinks() {
        // Max as a function of the content length crosses three kinks: content fits (free > 0), the content max
        // passes the reach's end (partial fit), and long content. A 1e-6 step never moves max by more than the step.
        let reach = AxisReach(origin: -240, length: 176, freeShare: 0.5)
        let kinks: [CGFloat] = [570, 746]
        for k in kinks {
            for x in grid(k - 1e-3, k + 1e-3, count: 41) {
                let a = Self.axis(content: x, reach: reach).bounds(at: 1).max
                let b = Self.axis(content: x + 1e-6, reach: reach).bounds(at: 1).max
                #expect(abs(b - a) <= 1e-6 + 1e-9)
            }
        }
        // Across the whole range: max is non-decreasing in the content once past the fit, and equals the content's
        // max once N ≥ E.
        var previous = -CGFloat.infinity
        for x in grid(570, 3000, count: 500) {
            let m = Self.axis(content: x, reach: reach).bounds(at: 1).max
            #expect(m >= previous - 1e-9)
            previous = m
        }
        let long = Self.axis(content: 3000, reach: reach)
        #expect(long.bounds(at: 1) == long.contentBounds(at: 1))
    }

    @Test func zoomMovesTheLiftShareWithTheFreeLength() {
        let g = Self.axis(content: 100, reach: AxisReach(origin: -240, length: 176, freeShare: 0.5))
        for s in [CGFloat(0.5), 1, 2, 4] {
            let free = Swift.max(0, 844 - 274 - 100 * s)
            let expected = Swift.max(g.contentBounds(at: s).max, -240 + 176 + 0.5 * free)
            expectClose(g.bounds(at: s).max, expected, 1e-9)
        }
    }

    @Test func holdTermsMoveTheEnd() {
        // A bottom hold H: insets.end += H, origin += H (hold.bottom − base); the end moves by H.
        let h: CGFloat = 60
        let base = Self.axis(reach: AxisReach(origin: -240, length: 176)).bounds(at: 1)
        let held = Self.axis(bottom: 34 + h, reach: AxisReach(origin: -240 + h, length: 176)).bounds(at: 1)
        #expect(held.max - base.max == h)
        // A top hold H: insets.start += H moves min; origin = hold.bottom − base stays (base excludes the hold).
        let top = Self.axis(top: 240 + h, reach: AxisReach(origin: -240, length: 176)).bounds(at: 1)
        #expect(top.min == -300)
        #expect(top.max == base.max)
    }

    @Test func nonFiniteInputsAreSanitized() {
        let r = AxisReach(origin: .nan, length: -.infinity, freeShare: .infinity)
        #expect(r.origin == 0 && r.length == 0 && r.freeShare == 0)
        #expect(AxisReach(origin: 1, length: -5).length == 0)
        #expect(AxisReach(origin: 1, length: 2, freeShare: 3).end(free: .nan) == 3)
        #expect(AxisReach(origin: 1, length: 2, freeShare: 3).end(free: -10) == 3)
        let g = Self.axis(reach: r)
        #expect(g.bounds(at: .nan) == AxisBounds(min: -240, max: 0))   // the sanitized reach ends at 0
        #expect(g.bounds(at: .infinity).max.isFinite)
    }

    @Test func boundsHelpersUseTheGrownEnd() {
        let b = Self.axis(reach: AxisReach(origin: -240, length: 176)).bounds(at: 1)   // [−240, −64]
        #expect(b.clamped(0) == -64)
        #expect(b.clamped(-100) == -100)
        #expect(b.overscroll(of: -14) == 50)
        #expect(b.overscroll(of: -100) == 0)
        #expect(b.nearestEdge(to: -140) == -64)
        #expect(b.nearestEdge(to: -160) == -240)
        // A reach below min never lowers max below min.
        let low = Self.axis(reach: AxisReach(origin: -900, length: 0)).bounds(at: 1)
        #expect(low == AxisBounds(min: -240, max: -240))
    }

    @Test func rubberBandAndSettleAtTheNewEnd() {
        let bounds = Self.axis(reach: AxisReach(origin: -240, length: 176)).bounds(at: 1)
        // Held past the end: the rubber band applies to the overscroll past the grown end.
        let band = RubberBand(dimension: 844)
        let drawn = bounds.max + band.displacement(forOverscroll: 100)
        #expect(drawn > bounds.max && drawn < bounds.max + 100)
        // Released past the end: springs back to the grown end, counts as decelerating.
        let past = ReleaseSolver.resolve(ReleaseContext(origin: drawn, velocity: 0, bounds: bounds), at: 0)
        #expect(past.willDecelerate)
        #expect(past.endPosition == bounds.max)
        expectClose(past.sample(at: 3).position, bounds.max, 0.5)
        // A fling up from rest decays, crosses the grown end and hands over to the edge spring.
        let fling = ReleaseSolver.resolve(ReleaseContext(origin: -240, velocity: 3000, bounds: bounds), at: 0)
        guard case let .decay(_, _, handoff) = fling else { Issue.record("expected a decay"); return }
        #expect(handoff?.edge == bounds.max)
        expectClose(fling.sample(at: 4).position, bounds.max, 0.5)
        // Inside the travel, a slow release rests where it is (no clamp to the content's own end).
        let mid = ReleaseSolver.resolve(ReleaseContext(origin: -150, velocity: 0, bounds: bounds), at: 0)
        #expect(mid.endPosition == -150)
        // Without bounce a fling stops hard at the grown end.
        let hard = ReleaseSolver.resolve(ReleaseContext(origin: -240, velocity: 3000, bounds: bounds, bounces: false),
                                         at: 0)
        for t in grid(0, 3, count: 300) { #expect(hard.sample(at: t).position <= bounds.max + 1e-9) }
        expectClose(hard.sample(at: 3).position, bounds.max, 0.5)
        // A target past the end is clamped to it.
        let target = ReleaseSolver.resolve(ReleaseContext(origin: -200, velocity: 500, bounds: bounds, target: 400),
                                           at: 0)
        #expect(target.endPosition == bounds.max)
    }

    @Test func zoomGeometryCarriesTheReach() {
        var z = ZoomGeometry(viewportSize: CGSize(width: 390, height: 844), unscaledContentSize: CGSize(width: 390, height: 150),
                             insets: (.zero, AxisInsets(start: 240, end: 34)))
        let before = z.bounds(at: 1).y
        z.y.reach = AxisReach(origin: -240, length: 176)
        #expect(z.bounds(at: 1).y.max == -64)
        #expect(z.y.contentBounds(at: 1) == before)
        #expect(z.bounds(at: 1).x == ZoomGeometry(viewportSize: CGSize(width: 390, height: 844),
                                                  unscaledContentSize: CGSize(width: 390, height: 150)).bounds(at: 1).x)
    }
}

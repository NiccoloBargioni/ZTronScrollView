import SwiftUI
import Testing
import UIKit
import ZTronScrollPhysics
@testable import ZTronScrollView

/// D108 (`fittingScroll: .collapse(rest: .expanded)`), hosted: the drawn frames of `HeaderFittingScrollHostedTests`' rig.
/// The release springs back (no one-frame jump of the header or the content, the seam held), the S4 counters stay at 0
/// through drags, releases and switches, and an animated switch to and from `.expanded` while collapsed moves on the
/// change's curve.
@MainActor
@Suite(.serialized)
struct HeaderRestExpandedHostedTests {
    typealias F = HeaderFittingContentTests
    let f = F()
    let h = HeaderFittingScrollHostedTests()
    static let expanded = ZTronHeaderFittingScroll.collapse(rest: .expanded)

    func setup() -> F.Setup {
        var s = F.Setup()
        s.fittingScroll = Self.expanded
        return s
    }

    @Test(arguments: OSPath.allCases, [ZTronHeaderFittingContent.topAligned, .headerFollows])
    func aDragAndItsReleaseSpringBackWithoutAJumpOrABody(path: OSPath, fitting: ZTronHeaderFittingContent) async {
        let r = f.host(path, fitting, setup: setup())
        defer { r.sampler.stop(); unhost(r.window) }
        let s = r.state, tag = "\(path) \(fitting)"
        let e = h.end(s)
        #expect(e > 150, "\(tag): a travel (E \(e))")
        await f.drainMainQueue()
        ZTronRenderCounters.reset()
        let bodies = r.bodies.content
        for (name, x, frames) in [("0.7 E", 0.7 * e, 30), ("0.2 E", 0.2 * e, 20), ("E + 60", e + 60, 20)] {
            let t0 = CACurrentMediaTime()
            r.sampler.tick(nil)
            h.drag(r, path: path, to: x, frames: frames)
            let tLift = CACurrentMediaTime()
            pump(1.6)
            #expect(abs(h.oPrime(s)) < 0.5, "\(tag) \(name): rests expanded (o′ \(h.oPrime(s)))")
            let xs = Array(r.sampler.since(tLift))
            let c = F.motion(f.contentTops(xs))
            let both = r.sampler.since(t0).filter { $0.content != nil && $0.header != nil }
            print("D108 \(tag) \(name): release content \(c); \(f.seamText(f.seams(r.sampler.since(t0))))")
            #expect(c.maxStepFraction <= 0.5, "\(tag) \(name): no step of half the change at the lift: \(c)")
            if x > e { _ = both } else {
                #expect(h.seamsWithin(Array(r.sampler.since(t0).dropFirst(2))), "\(tag) \(name): \(f.seamText(f.seams(r.sampler.since(t0))))")
            }
        }
        #expect(r.bodies.content == bodies, "\(tag): the content body re-ran \(r.bodies.content - bodies) times (S4)")
        #expect(ZTronRenderCounters.value("header.builder") == 0, "\(tag): the header builder ran")
    }

    /// `.collapse → .expanded` (animated) while collapsed opens the header on the change's curve; `.expanded →
    /// .collapse` at rest moves nothing.
    @Test(arguments: OSPath.allCases, [ZTronHeaderFittingContent.topAligned, .headerFollows])
    func anAnimatedSwitchToExpandedWhileCollapsedOpensOnTheCurve(path: OSPath, fitting: ZTronHeaderFittingContent) async {
        var su = F.Setup()
        su.fittingScroll = .collapse
        let r = f.host(path, fitting, setup: su)
        defer { r.sampler.stop(); unhost(r.window) }
        let s = r.state, tag = "\(path) \(fitting)"
        s.snapHeader(to: .collapsed, animated: false)
        pump(0.4)
        let e = h.end(s)
        await f.drainMainQueue()
        var t0 = CACurrentMediaTime()
        r.sampler.tick(nil)
        withAnimation(.easeInOut(duration: 0.6)) { r.option.fittingScroll = Self.expanded }
        pump(1.1)
        var xs = r.sampler.since(t0)
        let c = F.motion(f.contentTops(xs))
        print("D108 option \(tag) collapse → expanded: content \(c); \(f.seamText(f.seams(xs)))")
        #expect(abs(h.oPrime(s)) < 0.5 && abs(h.progress(s)) < 1e-6, "\(tag): opened (o′ \(h.oPrime(s)))")
        #expect(abs(c.total - e) < 1 && c.movesIn500 >= 15 && c.maxStepFraction <= 0.25, "\(tag): content \(c)")
        #expect(h.seamsWithin(xs), "\(tag): \(f.seamText(f.seams(xs)))")
        await f.drainMainQueue()
        t0 = CACurrentMediaTime()
        r.sampler.tick(nil)
        withAnimation(.easeInOut(duration: 0.6)) { r.option.fittingScroll = .collapse }
        pump(0.8)
        xs = r.sampler.since(t0)
        let back = F.motion(f.contentTops(xs))
        #expect(back.range < 0.5 && abs(h.oPrime(s)) < 0.5, "\(tag) expanded → collapse at rest moves nothing: \(back)")
    }

    /// The default path is the one it was: `.bounce` and `.collapse` over the same drag release as before (a collapse rests
    /// where it is released, `.bounce` springs back), and neither takes the finger flag's travel away.
    @Test(arguments: OSPath.allCases)
    func theOtherOptionsRestAsBefore(path: OSPath) async {
        for (opt, rests) in [(ZTronHeaderFittingScroll.collapse, true), (.bounce, false)] {
            var su = F.Setup()
            su.fittingScroll = opt
            let r = f.host(path, .topAligned, setup: su)
            defer { r.sampler.stop(); unhost(r.window) }
            let s = r.state
            let e = h.end(s)
            h.drag(r, path: path, to: 0.7 * e)
            pump(1.6)
            if rests { #expect(h.collapsed(s), "\(path) collapse: rests collapsed (\(h.oPrime(s)))") }
            else { #expect(abs(h.oPrime(s)) < 0.5, "\(path) bounce: back at rest (\(h.oPrime(s)))") }
        }
    }

    /// S7: a viewport change (a width change, animated or not) during the release's spring-back keeps the drawn position
    /// (no step of the content or the header in one frame, the seam held) and the spring-back still ends expanded.
    @Test(arguments: OSPath.allCases, [false, true])
    func aViewportChangeDuringTheSpringBackKeepsTheSeamAndRestsExpanded(path: OSPath, animated: Bool) async {
        var su = setup()
        let width = F.WidthBox()
        su.width = width
        let r = f.host(path, .headerFollows, setup: su)
        defer { r.sampler.stop(); unhost(r.window) }
        let s = r.state, tag = "\(path) \(animated ? "animated" : "plain")"
        let e = h.end(s)
        await f.drainMainQueue()
        h.drag(r, path: path, to: 0.8 * e)
        pump(0.1)                                   // mid spring-back
        #expect(h.oPrime(s) > 5, "\(tag): still springing (o′ \(h.oPrime(s)))")
        let t0 = CACurrentMediaTime()
        r.sampler.tick(nil)
        if animated { withAnimation(.easeInOut(duration: 0.4)) { width.narrow = true } } else { width.narrow = true }
        pump(1.6)
        let xs = r.sampler.since(t0)
        let c = F.motion(f.contentTops(xs))
        print("D108 viewport \(tag): content \(c); \(f.seamText(f.seams(xs)))")
        #expect(abs(h.oPrime(s)) < 0.5, "\(tag): rests expanded (o′ \(h.oPrime(s)))")
        #expect(c.maxStepFraction <= 0.5, "\(tag): no step of half the change: \(c)")
        #expect(h.seamsWithin(Array(xs.dropFirst(1)), 1.0), "\(tag): \(f.seamText(f.seams(xs)))")
    }

    /// D113 (item 94, option B), hosted: over long content (30 rows) a release inside the collapse travel settles at the
    /// nearer end without a one-frame jump (|seam| <= 1 pt, no 60 Hz step of half the change), no body, no header builder
    /// (S4); `snap: .immediately(at:)` decides instead; `.bounce` and `.collapse` rest where released.
    @Test(arguments: OSPath.allCases, [ZTronHeaderFittingContent.topAligned, .headerFollows])
    func aReleaseInsideTheTravelOverLongContentSettlesAtTheNearerEnd(path: OSPath, fitting: ZTronHeaderFittingContent) async {
        let r = f.host(path, fitting, rows: 30, setup: setup())
        defer { r.sampler.stop(); unhost(r.window) }
        let s = r.state, tag = "\(path) \(fitting)"
        let band = s.peek.metrics.header?.band ?? 0
        #expect(band > 100 && HeaderMath.travel(s.peek.metrics, zoom: 1)?.binds == false, "\(tag): long content, band \(band)")
        await f.drainMainQueue()
        ZTronRenderCounters.reset()
        let bodies = r.bodies.content
        for x in [0.2 * band, 0.45 * band, 0.6 * band, 0.9 * band] {
            let end: CGFloat = x < band / 2 ? 0 : band
            let t0 = CACurrentMediaTime()
            r.sampler.tick(nil)
            h.drag(r, path: path, to: x, frames: 20)
            let tLift = CACurrentMediaTime()
            pump(1.6)
            #expect(abs(h.oPrime(s) - end) < 0.5, "\(tag) \(Int(x)): settles at \(end) (o′ \(h.oPrime(s)))")
            let c = F.motion(f.contentTops(Array(r.sampler.since(tLift))))
            print("D113 \(tag) \(Int(x)) of \(Int(band)): release content \(c); \(f.seamText(f.seams(r.sampler.since(t0))))")
            #expect(c.maxStepFraction <= 0.5, "\(tag) \(Int(x)): no step of half the change at the lift: \(c)")
            #expect(h.seamsWithin(Array(r.sampler.since(t0).dropFirst(2)), 1.0), "\(tag) \(Int(x)): \(f.seamText(f.seams(r.sampler.since(t0))))")
            h.drag(r, path: path, to: 0, frames: 10)    // back to rest for the next release
            pump(1.0)
        }
        #expect(r.bodies.content == bodies, "\(tag): the content body re-ran \(r.bodies.content - bodies) times (S4)")
        #expect(ZTronRenderCounters.value("header.builder") == 0, "\(tag): the header builder ran")
    }

    @Test(arguments: OSPath.allCases)
    func anExplicitSnapAndTheOtherOptionsDecideOverLongContent(path: OSPath) async {
        for (name, opt, snap, expect) in [("immediately(0.25)", Self.expanded, ZTronHeaderSnap.immediately(at: [0, 0.25, 1]), 0.25),
                                          ("collapse", ZTronHeaderFittingScroll.collapse, .disabled, -1),
                                          ("bounce", .bounce, .disabled, -1)] {
            var su = F.Setup()
            su.fittingScroll = opt
            su.snap = snap
            let r = f.host(path, .topAligned, rows: 30, setup: su)
            defer { r.sampler.stop(); unhost(r.window) }
            let s = r.state
            let band = s.peek.metrics.header?.band ?? 0
            h.drag(r, path: path, to: 0.6 * band, frames: 20)
            pump(1.6)
            if expect >= 0 { #expect(abs(h.oPrime(s) - expect * band) < 0.5, "\(path) \(name): the snap decides (\(h.oPrime(s)))") }
            else { #expect(abs(h.oPrime(s) - 0.6 * band) < 1.5, "\(path) \(name): rests where released (\(h.oPrime(s)))") }
        }
    }
}

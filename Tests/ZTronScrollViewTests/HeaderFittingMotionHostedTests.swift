import SwiftUI
import Testing
import UIKit
import ZTronScrollPhysics
@testable import ZTronScrollView

/// D100 (`fittingScroll: .collapse`), hosted: changes that move the vertical range or the header's travel WHILE a motion
/// runs (d100-review R2, R5, R8). The drawn frames on `HeaderFittingContentTests`' rig (5 rows of 60 pt that fit,
/// `.fixed(min: 64, max: 240)`, `.defaultScrollAnchor(.center, for: .alignment)`).
///
/// - R2: `.collapse → .bounce` during the release's deceleration or `snapHeader`'s clock animation: the motion is
///   retargeted into the new range and rests there (it rested collapsed over content that fits, outside the range).
/// - R5: `beginRefreshing()` during the clock's collapse under `.headerFollows` (`E` shrinks by `a · hold`), and its twin
///   `endRefreshing()` (`E` grows): the header keeps its place in the travel and ends collapsed at the new `E`, the seam
///   held on every frame (it rested 30 pt past the maximum with the content drawn under the header; the twin stopped in
///   the band).
@MainActor
@Suite(.serialized)
struct HeaderFittingMotionHostedTests {
    typealias F = HeaderFittingContentTests
    typealias H = HeaderFittingScrollHostedTests
    let f = F()
    let h = H()

    func bounds(_ s: ZTronScrollState) -> AxisBounds {
        s.makeZoomGeometry(s.peek.metrics).y.bounds(at: s.peek.presentationZoom)
    }

    enum How: String, CaseIterable, Sendable { case release, snap }
    enum OptionCase: String, CaseIterable, Sendable {
        case topRelease, topSnap, followsRelease, followsSnap
        var fitting: ZTronHeaderFittingContent { self == .topRelease || self == .topSnap ? .topAligned : .headerFollows }
        var how: How { self == .topRelease || self == .followsRelease ? .release : .snap }
    }

    /// R2: `.collapse → .bounce` (unanimated) while the release's deceleration or `snapHeader`'s clock animation runs
    /// toward `E`: rests inside the new range, expanded (`.bounce` over content that fits), the seam held. The release's
    /// frames are sampled from the lift: the drag's first frames on the preferred path are the pre-existing first-drag
    /// control (`HeaderFittingScrollHostedTests.controlTheFirstDragOnOverflowingBounceContentKeepsTheSeam`, item 70).
    @Test(arguments: OSPath.allCases, OptionCase.allCases)
    func anOptionChangeDuringAMotionEndsInTheNewRange(path: OSPath, kind: OptionCase) async {
        let fitting = kind.fitting, how = kind.how
        let r = f.host(path, fitting, setup: h.collapsing())
        defer { r.sampler.stop(); unhost(r.window) }
        let s = r.state, tag = "\(path) \(fitting) \(how)"
        let e = h.end(s)
        await f.drainMainQueue()
        var t0 = CACurrentMediaTime()
        switch how {
        case .release:
            h.drag(r, path: path, to: 0.7 * e)
            t0 = CACurrentMediaTime()
            r.sampler.tick(nil)
        case .snap: s.snapHeader(to: .collapsed); pump(4.0 / 60)
        }
        let phaseAt = s.phase, oAt = h.oPrime(s)
        r.option.fittingScroll = .bounce
        pump(2.0)
        let b = bounds(s), y = s.peek.presentationOffset.y
        let xs = r.sampler.since(t0)
        print(String(format: "D100 motion option %@: E %.1f; changed in phase %@ at o' %.1f; rest phase %@ y %.1f bounds %.1f...%.1f o' %.1f; ",
                     tag, e, "\(phaseAt)", oAt, "\(s.phase)", y, b.min, b.max, h.oPrime(s)) + f.seamText(f.seams(xs)))
        #expect(phaseAt != .idle && oAt > 1, "\(tag): the change came during a motion (phase \(phaseAt), o′ \(oAt))")
        #expect(s.phase == .idle, "\(tag): at rest")
        #expect(y <= b.max + 0.5 && y >= b.min - 0.5, "\(tag): rests in range (y \(y), bounds \(b.min)...\(b.max))")
        #expect(abs(h.oPrime(s)) < 0.5, "\(tag): `.bounce` over content that fits rests expanded (o′ \(h.oPrime(s)))")
        #expect(h.seamsWithin(xs), "\(tag): \(f.seamText(f.seams(xs)))")
    }

    enum HoldCase: String, CaseIterable, Sendable { case begin, end }

    /// R5: a refresh hold that opens (`beginRefreshing()`, `E` shrinks by `a · hold`) or closes (`endRefreshing()` with
    /// either reset, `E` grows) during the clock's collapse under `.headerFollows`: the header keeps its place in the
    /// travel, the collapse ends at the new `E` inside the range, and the seam holds on every frame. `.followContent`: the
    /// header rides on the content through the held rest (`.openGap` opens the hold's gap between them there, by design).
    @Test(arguments: OSPath.allCases, HoldCase.allCases)
    func aHoldChangeDuringTheCollapseEndsCollapsed(path: OSPath, kind: HoldCase) async {
        for reset in [H.Reset.swiftUI, .uikit] {
            var setup = h.collapsing()
            setup.pull = .followContent
            setup.refresh = ZTronRefreshConfiguration(resetAnimation: reset == .uikit ? .uikit : .swiftUI(.easeOut(duration: 0.3)))
            let r = f.host(path, .headerFollows, hold: true, setup: setup)
            defer { r.sampler.stop(); unhost(r.window) }
            let s = r.state, tag = "\(path) \(kind) \(reset)"
            if kind == .end {
                s.beginRefreshing()
                pump(1.2)
            }
            let e0 = h.end(s)
            await f.drainMainQueue()
            let t0 = CACurrentMediaTime()
            r.sampler.tick(nil)
            s.snapHeader(to: .collapsed)
            pump(6.0 / 60)
            let phaseAt = s.phase, oAt = h.oPrime(s)
            if kind == .begin { s.beginRefreshing() } else { s.endRefreshing() }
            pump(2.0)
            let b = bounds(s), y = s.peek.presentationOffset.y
            let xs = r.sampler.since(t0)
            print(String(format: "D100 motion hold %@: E %.1f -> %.1f; at phase %@ o' %.1f; rest y %.1f bounds %.1f...%.1f o' %.1f; ",
                         tag, e0, h.end(s), "\(phaseAt)", oAt, y, b.min, b.max, h.oPrime(s)) + f.seamText(f.seams(xs)))
            #expect(phaseAt != .idle && oAt > 1, "\(tag): the change came during the collapse (phase \(phaseAt), o′ \(oAt))")
            #expect(y <= b.max + 0.5, "\(tag): rests in range (y \(y), max \(b.max))")
            #expect(h.collapsed(s), "\(tag): collapsed (o′ \(h.oPrime(s)), E \(h.end(s)))")
            #expect(h.seamsWithin(xs), "\(tag): \(f.seamText(f.seams(xs)))")
        }
    }

    func headerTops(_ xs: [F.Sampler.S]) -> [(t: CFTimeInterval, v: CGFloat)] {
        xs.compactMap { x in x.headerTop.map { (x.t, $0) } }
    }

    /// R3: a viewport change (an app's width change; a keyboard and a rotation take the same `applyViewport` path) during
    /// an animated `.collapse → .bounce` switch: the header's chain keeps consuming the lift (the latch survives the
    /// header's re-resolution; its top edge stepped by `L`), the content is not clamped into the new range in one frame
    /// (the resize stops the switch where it is drawn, as it stops an animated `scroll(to:)`, and its close resumes the
    /// switch on the clock), and the view rests expanded with the seam held on every frame (it opened by up to 176 pt).
    @Test(arguments: OSPath.allCases, [ZTronHeaderFittingContent.topAligned, .headerFollows])
    func aViewportChangeDuringTheBounceSwitchKeepsTheSeam(path: OSPath, fitting: ZTronHeaderFittingContent) async {
        var setup = h.collapsing()
        let width = F.WidthBox()
        setup.width = width
        let r = f.host(path, fitting, setup: setup)
        defer { r.sampler.stop(); unhost(r.window) }
        let s = r.state, tag = "\(path) \(fitting)"
        s.snapHeader(to: .collapsed, animated: false)
        pump(0.4)
        let l = h.liftShare(s), e = h.end(s)
        await f.drainMainQueue()
        let t0 = CACurrentMediaTime()
        r.sampler.tick(nil)
        withAnimation(.easeInOut(duration: 0.6)) { r.option.fittingScroll = .bounce }
        pump(0.2)
        width.narrow = true
        pump(0.05)
        let latch = s.peek.metrics.header?.keepsLiftConsumed
        pump(1.6)
        let xs = r.sampler.since(t0)
        let c = F.motion(f.contentTops(xs)), ht = F.motion(headerTops(xs)), hb = F.motion(f.headerBottoms(xs))
        print(String(format: "D100 motion resize-switch %@: E %.1f L %.1f latch %@; rest o' %.1f; ", tag, e, l,
                     "\(String(describing: latch))", h.oPrime(s))
              + "content \(c); header top \(ht); header bottom \(hb); \(f.seamText(f.seams(xs)))")
        #expect(latch == true, "\(tag): the latch survives the re-resolution")
        #expect(abs(h.oPrime(s)) < 0.5, "\(tag): opened (o′ \(h.oPrime(s)))")
        #expect(c.maxStepFraction <= 0.25, "\(tag): content \(c)")
        if l > 0 { #expect(ht.maxStep < 0.25 * l, "\(tag): the header's top edge steps \(ht.maxStep) pt in one frame (L \(l))") }
        #expect(h.seamsWithin(xs), "\(tag): \(f.seamText(f.seams(xs)))")
    }

    enum Place: String, CaseIterable, Sendable { case deadZone, band }

    /// R8 (draft §4 "Rotation … mid-travel / in the dead zone"): an app-animated viewport inset (a bottom bar; the
    /// keyboard's report takes `applyViewport`'s same inset branch) that moves `L` under `.headerFollows` (the slack
    /// shrinks by 150 pt, `L` by 75) while the header is in the lift's dead zone or inside the band: the lift share or the
    /// band progress is kept, every frame on the change's curve, the seam held.
    @Test(arguments: OSPath.allCases, Place.allCases)
    func anInsetChangeMidTravelKeepsTheHeadersPlace(path: OSPath, place: Place) async {
        var setup = h.collapsing()
        let inset = F.InsetBox()
        setup.inset = inset
        let r = f.host(path, .headerFollows, setup: setup)
        defer { r.sampler.stop(); unhost(r.window) }
        let s = r.state, tag = "\(path) \(place)"
        let l0 = h.liftShare(s), band = s.peek.metrics.header?.band ?? 0
        let o0 = place == .deadZone ? 0.5 * l0 : l0 + 0.5 * band
        s.setContentOffset(CGPoint(x: s.contentOffset.x, y: h.offsetY(s, oPrime: o0)), animated: false)
        pump(0.4)
        await f.drainMainQueue()
        let t0 = CACurrentMediaTime()
        r.sampler.tick(nil)
        withAnimation(.easeInOut(duration: 0.6)) { inset.height = 150 }
        pump(1.2)
        let xs = r.sampler.since(t0)
        let l1 = h.liftShare(s), o1 = h.oPrime(s)
        let c = F.motion(f.contentTops(xs)), hb = F.motion(f.headerBottoms(xs))
        let share = place == .deadZone ? (l1 > 0 ? o1 / l1 : -1) : (band > 0 ? (o1 - l1) / band : -1)
        print(String(format: "D100 motion inset %@: L %.1f -> %.1f, o' %.1f -> %.1f, share %.4f; ", tag, l0, l1, o0, o1, share)
              + "content \(c); header \(hb); \(f.seamText(f.seams(xs)))")
        #expect(l1 < l0 - 1, "\(tag): L moved (\(l0) -> \(l1))")
        #expect(abs(share - 0.5) < 0.01, "\(tag): the header's place kept (share \(share))")
        #expect(c.maxStepFraction <= 0.25 && hb.maxStepFraction <= 0.25, "\(tag): content \(c); header \(hb)")
        #expect(h.seamsWithin(xs), "\(tag): \(f.seamText(f.seams(xs)))")
    }
}

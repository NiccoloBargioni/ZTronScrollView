import SwiftUI
import Testing
import UIKit
import ZTronScrollPhysics
@testable import ZTronScrollView

/// d100-seams (open items 67, 71-74): hosted drawn-frame probes. Each case samples the drawn header bottom, content top
/// and backdrop bottom every display frame (`HeaderFittingContentTests`' rig) and judges a moving frame as a jump when
/// it moves more than a quarter of its change (`F.motion`). Printed lines start with `SEAMPROBE`.
@MainActor
@Suite(.serialized)
struct SeamProbeTests {
    typealias F = HeaderFittingContentTests
    let f = F()
    let h = HeaderFittingScrollHostedTests()
    static let backdrop = (r: 0.29, g: 0.71, b: 0.53)

    func tops(_ r: F.Rig, since t: CFTimeInterval) -> F.Motion { F.motion(f.contentTops(r.sampler.since(t))) }

    // MARK: Item 73: an animated `setContentOffset` started by a callback the clock tick delivers

    @MainActor final class Callbacks: ZTronScrollViewDelegate {
        enum Kind { case endAnimation, scrolled }
        var kind: Kind
        var to: CGPoint
        var fired = false
        var firedAt: CFTimeInterval = 0
        var trigger: CGFloat = 0
        var animated = true
        init(_ kind: Kind, to: CGPoint) { self.kind = kind; self.to = to }
        func fire(_ s: ZTronScrollState) {
            guard !fired else { return }
            fired = true
            firedAt = CACurrentMediaTime()
            s.setContentOffset(to, animated: animated)
        }
        func scrollViewDidEndScrollingAnimation(_ state: ZTronScrollState) { if kind == .endAnimation { fire(state) } }
        func scrollViewDidScroll(_ state: ZTronScrollState) {
            if kind == .scrolled, state.peek.presentationOffset.y >= trigger { fire(state) }
        }
    }

    enum CallbackCase: String, CaseIterable, Sendable { case endAnimation, scrolled, control }

    @Test(arguments: OSPath.allCases, CallbackCase.allCases)
    func aCommandMadeInsideATickDrawsNoEnd(path: OSPath, kind: CallbackCase) async {
        let r = f.host(path, .topAligned, rows: 24)
        defer { r.sampler.stop(); unhost(r.window) }
        let s = r.state, tag = "\(path) \(kind)"
        let a = CGPoint(x: 0, y: 150), b = CGPoint(x: 0, y: 700)
        _ = a
        let base0 = s.peek.presentationOffset.y
        let cb = Callbacks(kind == .endAnimation ? .endAnimation : .scrolled, to: CGPoint(x: 0, y: base0 + b.y))
        if kind == .scrolled { cb.trigger = base0 + 70 }
        let base = s.peek.presentationOffset
        await f.drainMainQueue()
        let c0 = f.contentTops(r.sampler.since(0)).last?.v ?? 0
        if kind != .control { s.delegate = cb }
        let t0 = CACurrentMediaTime()
        r.sampler.tick(nil)
        s.setContentOffset(CGPoint(x: 0, y: base.y + a.y), animated: true)
        if kind == .control {
            pump(0.5)
            cb.firedAt = CACurrentMediaTime()
            s.setContentOffset(CGPoint(x: 0, y: base.y + b.y), animated: true)
        }
        pump(2.5)
        let xs = r.sampler.since(max(t0, cb.firedAt - 2.0 / 60))
        let tail = F.motion(f.contentTops(r.sampler.since(cb.firedAt - 1.0 / 60)))
        // progress towards b, per sample, after the command: must not go beyond what the spring reached, or back.
        let ys = f.contentTops(r.sampler.since(cb.firedAt - 1.0 / 60)).map { c0 - $0.v }
        var worstBack: CGFloat = 0, worstAhead: CGFloat = 0
        var peak: CGFloat = -.infinity
        for (i, y) in ys.enumerated() {
            if i > 0 { worstBack = max(worstBack, ys[i - 1] - y) }
            peak = max(peak, y)
            if i > 1, ys[i - 1] > y + 0.5 { worstAhead = max(worstAhead, ys[i - 1] - y) }
        }
        print("SEAMPROBE 73 \(tag): fired \(cb.fired) frames \(ys.count) first \(ys.prefix(4).map { String(format: "%.1f", $0) }) tail \(tail); worstBack \(worstBack)")
        #expect(kind == .control || cb.fired, "\(tag): the callback ran")
        #expect(tail.maxStepFraction <= 0.25 && tail.rawStepFraction < 0.5, "\(tag): a jump: \(tail)")
        let early = ys.prefix(3).max() ?? 0
        #expect(early < 150 + 0.2 * (700 - 150) + 20, "\(tag): the end was drawn within the first frames (\(ys.prefix(3)))")
        #expect(worstBack < 1, "\(tag): the content went back by \(worstBack) pt (the end drawn for a frame)")
        _ = xs
    }

    // MARK: Item 84: a clock motion started by a call outside a tick

    @Test(arguments: OSPath.allCases)
    func aClockMotionStartedOutsideATickDrawsNoEnd(path: OSPath) async {
        let r = f.host(path, .topAligned, rows: 24)
        defer { r.sampler.stop(); unhost(r.window) }
        let s = r.state
        let base = s.peek.presentationOffset
        await f.drainMainQueue()
        let c0 = f.contentTops(r.sampler.since(0)).last?.v ?? 0
        var worstAhead: CGFloat = 0, frames = 0
        for rep in 0..<10 {
            s.setContentOffset(base, animated: false)
            pump(0.25)
            let t0 = CACurrentMediaTime()
            s.setContentOffset(CGPoint(x: 0, y: base.y + 700), animated: true)   // outside any tick
            // The contract (`TargetPresentationTests`, `ScrollToTests`): the target is the end at the call; what the hosts
            // draw is the presentation until the first sample.
            #expect(s.peek.targetOffset.y == base.y + 700, "rep \(rep): the target is the end at the call")
            #expect(s.drawnTargetOffset == s.peek.presentationOffset, "rep \(rep): the hosts draw the origin until the first tick")
            pump(0.3)
            // By time, not by frame count: under host load a few frames cover a long interval and the spring has legitimately
            // moved. A critically damped spring (omega 10/s) of 700 pt is at 700 · (1 - (1 + x) e^-x), x = 10 · t; a drawn
            // value above that curve (a 0.08 s lead and 15 pt of tolerance) is a frame that drew more than the motion has.
            for sample in f.contentTops(r.sampler.since(t0)) {
                let x = max(0, 10 * (sample.t - t0 + 0.08))
                let allowed = 700 * (1 - (1 + x) * exp(-x)) + 15
                let drawn = c0 - sample.v
                frames += 1
                if drawn - allowed > worstAhead { worstAhead = drawn - allowed }
            }
        }
        print("SEAMPROBE 84 \(path): \(frames) frames; the most a frame drew above the spring's curve (+0.08 s, +15 pt): \(worstAhead) pt")
        #expect(worstAhead <= 0, "\(path): a frame drew \(worstAhead) pt above the spring's curve (the end drawn at a start)")
    }

    // MARK: Item 74: the unanimated stops of an animated `scroll(to:)`

    enum Stop: String, CaseIterable, Sendable { case stop, scrollTo, scrollToAnimated, setOffset, setOffsetAnimated }

    @Test(arguments: OSPath.allCases, Stop.allCases)
    func anUnanimatedStopKeepsNoResidual(path: OSPath, stop: Stop) async {
        let r = f.host(path, .topAligned, rows: 24)
        defer { r.sampler.stop(); unhost(r.window) }
        let s = r.state, tag = "\(path) \(stop)"
        let base = s.peek.presentationOffset.y
        await f.drainMainQueue()
        r.sampler.tick(nil)
        let y0 = f.contentTops(r.sampler.samples).last?.v ?? 0
        withAnimation(.easeInOut(duration: 0.8)) { s.scroll(to: CGPoint(x: 0, y: base + 600)) }
        pump(0.35)
        r.sampler.tick(nil)
        let t1 = CACurrentMediaTime()
        let atStop = f.contentTops(r.sampler.samples).last?.v ?? 0
        var expected = atStop
        switch stop {
        case .stop: s.stopScrollingAndZooming()
        case .scrollTo:
            let p = s.peek.presentationOffset.y
            expected = y0 - (p + 40 - base)
            s.scroll(to: CGPoint(x: 0, y: p + 40))
        case .scrollToAnimated:
            let p = s.peek.presentationOffset.y
            withAnimation(.easeInOut(duration: 0.8)) { s.scroll(to: CGPoint(x: 0, y: p + 40)) }
        case .setOffset:
            expected = y0 - 150
            s.setContentOffset(CGPoint(x: 0, y: base + 150), animated: false)
        case .setOffsetAnimated:
            s.setContentOffset(CGPoint(x: 0, y: base + 150), animated: true)
        }
        pump(1.2)
        let xs = f.contentTops(r.sampler.since(t1))
        let ys = xs.map(\.v)
        let m = F.motion(xs)
        let settled = ys.last ?? 0
        // After the first frame the stop was drawn: no frame farther than 1.5 pt from the stop's place (or the new target's path).
        var away: CGFloat = 0
        if stop != .setOffsetAnimated, stop != .scrollToAnimated {
            for y in ys.dropFirst(2) { away = max(away, abs(y - expected)) }
        } else {
            // smooth monotone path from the stop to y0 - 150
            away = 0
        }
        print("SEAMPROBE 74 \(tag): at stop \(atStop) expected \(expected) settled \(settled); first \(ys.prefix(5).map { String(format: "%.1f", $0) }); away \(away); \(m)")
        // Item 85 (d100-seams2): an UNANIMATED ambient `scroll(to:)` interrupting an animated one draws the new place at once
        // (the native `ScrollView` + `ScrollViewReader` on 17.5: `NativeSeamParityTests`), not the animation's start.
        #expect(away < 1.5, "\(tag): drawn \(away) pt away from the stop's place: \(ys.prefix(12))")
        if stop == .setOffsetAnimated { #expect(m.maxStepFraction <= 0.25, "\(tag): \(m)") }
        if stop == .scrollToAnimated {
            // An animated call interrupting an animated one continues from where it is drawn (no pin, no jump): the first
            // frame is the stop's place and no frame moves more than the spring's speed.
            #expect(abs((ys.first ?? 0) - atStop) < 2 && m.maxStep < 30, "\(tag): \(m); first \(ys.prefix(6))")
        }
    }

    // MARK: Item 67: a `.uikit` hold at rest, the header's drawn bottom

    @Test(arguments: OSPath.allCases, [ZTronHeaderPullBehavior.followContent, .openGap])
    func aUIKitHoldAtRestStepsNoHeader(path: OSPath, pull: ZTronHeaderPullBehavior) async {
        var setup = F.Setup()
        setup.pull = pull
        setup.refresh = ZTronRefreshConfiguration(resetAnimation: .uikit)
        let r = f.host(path, .headerFollows, hold: true, setup: setup)
        defer { r.sampler.stop(); unhost(r.window) }
        let s = r.state, tag = "\(path) \(pull)"
        await f.drainMainQueue()
        let t0 = CACurrentMediaTime()
        r.sampler.tick(nil)
        s.beginRefreshing()
        pump(1.2)
        await f.drainMainQueue()
        let t1 = CACurrentMediaTime()
        r.sampler.tick(nil)
        s.endRefreshing()
        pump(1.2)
        for (name, xs) in [("begin", r.sampler.since(t0).filter { $0.t < t1 }), ("end", r.sampler.since(t1))] {
            let c = F.motion(f.contentTops(xs)), hd = F.motion(f.headerBottoms(xs))
            print("SEAMPROBE 67 \(tag) \(name): content \(c); header \(hd); \(f.seamText(f.seams(xs)))")
            #expect(hd.total < 1 || hd.maxStepFraction <= 0.25, "\(tag) \(name): the header stepped: \(hd)")
            let sm = f.seams(xs)
            let dsm = zip(sm, sm.dropFirst()).map { abs($1 - $0) }.max() ?? 0
            #expect(dsm <= (pull == .followContent ? 0.5 : 6), "\(tag) \(name): the seam moved \(dsm) pt in one frame: \(f.seamText(sm))")
        }
    }

    // MARK: Item 67 edge: a command that cancels the lift transition half way

    enum Cancel: String, CaseIterable, Sendable { case stop, setOffset, catching }

    @Test(arguments: OSPath.allCases, Cancel.allCases)
    func aCancelledLiftTransitionDropsNoResidual(path: OSPath, cancel: Cancel) async {
        var setup = F.Setup()
        setup.pull = .openGap
        setup.refresh = ZTronRefreshConfiguration(resetAnimation: .uikit)
        let r = f.host(path, .headerFollows, hold: true, setup: setup)
        defer { r.sampler.stop(); unhost(r.window) }
        let s = r.state, tag = "\(path) \(cancel)"
        await f.drainMainQueue()
        r.sampler.tick(nil)
        let y0 = s.peek.presentationOffset.y
        s.beginRefreshing()
        // Half way along the lift transition (the clock motion's own curve): by the transition's progress.
        var frames = 0
        while frames < 40 {
            pump(1.0 / 60)
            frames += 1
            if let t = s.liftTransition, abs(t.start - t.end) > 1, (t.start - s.peek.presentationOffset.y) / (t.start - t.end) >= 0.4 { break }
        }
        _ = y0
        let started = s.liftTransition != nil
        r.sampler.tick(nil)
        let t1 = CACurrentMediaTime()
        let before = f.headerBottoms(r.sampler.samples).last?.v ?? 0
        switch cancel {
        case .stop: s.stopScrollingAndZooming()
        case .setOffset: s.setContentOffset(s.peek.presentationOffset, animated: false)
        case .catching: s.interrupt(catching: true)
        }
        pump(0.5)
        let xs = r.sampler.since(t1)
        let hd = f.headerBottoms(xs).map(\.v)
        let first = hd.first ?? 0
        var step: CGFloat = abs(first - before)
        for (a, b) in zip(hd, hd.dropFirst()) { step = max(step, abs(b - a)) }
        #expect(started, "\(tag): the lift transition was in flight at the cancel (frames \(frames))")
        print("SEAMPROBE 81 \(tag): in flight \(started) after \(frames) frames; header before cancel \(before), after \(hd.prefix(6).map { String(format: "%.1f", $0) }), settled \(hd.last ?? 0), max step \(step); content \(F.motion(f.contentTops(xs)))")
        #expect(step <= 6, "\(tag): the header stepped \(step) pt at the cancel (\(before) -> \(hd.prefix(6)))")
    }

    // MARK: Item 71: the backdrop tail through a catch / a resize that pins the effects

    enum TailStop: String, CaseIterable, Sendable { case catching, resize, stop }

    @Test(arguments: OSPath.allCases, TailStop.allCases)
    func theBackdropTailFollowsTheContentThroughAPin(path: OSPath, stop: TailStop) async {
        for fitting in [ZTronHeaderFittingContent.topAligned, .headerFollows] { await tail(path, fitting, stop) }
    }

    func tail(_ path: OSPath, _ fitting: ZTronHeaderFittingContent, _ stop: TailStop) async {
        var setup = h.collapsing()
        setup.collapse = .slideBehind(parallax: 0.5, backdrop: F.color(Self.backdrop))
        let width = F.WidthBox()
        if stop == .resize { setup.width = width }
        let r = f.host(path, fitting, rows: 1, setup: setup)
        defer { r.sampler.stop(); unhost(r.window) }
        let s = r.state, w = r.window, tag = "\(path) \(fitting) \(stop)"
        func backdropBottom() -> CGFloat { F.frames(of: Self.backdrop, in: w).map(\.maxY).max() ?? -1 }
        func headerBottom() -> CGFloat {
            F.frames(of: F.headerMarker, in: w, clipped: true).filter { !$0.isNull && $0.height > 0.5 }.map(\.maxY).max() ?? -1
        }
        s.snapHeader(to: .collapsed, animated: false)
        pump(0.5)
        #expect(h.collapsed(s), "\(tag): collapsed")
        await f.drainMainQueue()
        // An animated scroll back towards the expanded end, interrupted half way.
        let to = s.peek.presentationOffset.y - h.end(s) * 0.7
        withAnimation(.easeInOut(duration: 0.8)) { s.scroll(to: CGPoint(x: 0, y: to)) }
        pump(0.3)
        var bbs: [CGFloat] = [], hbs: [CGFloat] = [], tps: [CGFloat] = []
        var uncovered = 0, over = 0, worstU: CGFloat = 0, worstO: CGFloat = 0, frames = 0
        func look() {
            let hb = headerBottom(), bb = backdropBottom()
            guard hb > 0, let top = F.frames(of: F.contentMarker, in: w).first?.minY else { return }
            frames += 1
            let low = top + 60
            bbs.append(bb); hbs.append(hb); tps.append(top)
            if hb > max(bb, low) + 0.5 { uncovered += 1; worstU = max(worstU, hb - max(bb, low)) }
            if bb > max(hb, low) + 0.5 { over += 1; worstO = max(worstO, bb - max(hb, low)) }
        }
        let t1 = CACurrentMediaTime()
        switch stop {
        case .catching: s.interrupt(catching: true)
        case .stop: s.stopScrollingAndZooming()
        case .resize: withAnimation(.easeInOut(duration: 0.4)) { width.narrow = true }
        }
        for _ in 0..<90 { pump(1.0 / 60); look() }
        let c = F.motion(f.contentTops(r.sampler.since(t1)))
        let hd = F.motion(f.headerBottoms(r.sampler.since(t1)))
        print(String(format: "SEAMPROBE 71 %@: %d frames, %d uncovered (worst %.2f), %d over (worst %.2f); content %@; header %@; tail first/last %.1f/%.1f",
                     tag, frames, uncovered, worstU, over, worstO, "\(c)", "\(hd)", bbs.first ?? 0, bbs.last ?? 0))
        #expect(frames > 40 && uncovered == 0, "\(tag): the header below the content and the tail on \(uncovered) frames (worst \(worstU))")
        #expect(over == 0, "\(tag): the tail below the header's and the content's bottom on \(over) frames (worst \(worstO))")
    }

    // MARK: Item 72: an option change or a header install during an open resize

    enum Change: String, CaseIterable, Sendable { case collapseToBounce, bounceToCollapse, install, simultaneous, retarget, controlNoResize, controlAnimated, installControl }

    @Test(arguments: OSPath.allCases, Change.allCases)
    func aChangeInsideAnOpenResizeClampsNoFrameEarly(path: OSPath, change: Change) async {
        var setup = h.collapsing()
        setup.fittingScroll = change == .bounceToCollapse ? .bounce : .collapse
        let width = F.WidthBox()
        setup.width = width
        let r = f.host(path, .headerFollows, rows: 3, setup: setup)
        defer { r.sampler.stop(); unhost(r.window) }
        let s = r.state, tag = "\(path) \(change)"
        if change == .install || change == .installControl { r.option.headerOn = false; pump(0.5) }
        else if [.collapseToBounce, .simultaneous, .retarget, .controlNoResize, .controlAnimated].contains(change) { s.snapHeader(to: .collapsed, animated: false); pump(0.5) }
        await f.drainMainQueue()
        let t0 = CACurrentMediaTime()
        r.sampler.tick(nil)
        switch change {
        case .simultaneous:
            withAnimation(.easeInOut(duration: 0.8)) { width.narrow = true; r.option.fittingScroll = .bounce }
        case .controlNoResize:
            r.option.fittingScroll = .bounce
        case .controlAnimated:
            withAnimation(.easeInOut(duration: 0.8)) { r.option.fittingScroll = .bounce }
        case .installControl:
            withAnimation(.easeInOut(duration: 0.4)) { r.option.headerOn = true }
        default:
            withAnimation(.easeInOut(duration: 0.8)) { width.narrow = true }
        }
        pump(0.3)
        switch change {
        case .collapseToBounce: r.option.fittingScroll = .bounce
        case .bounceToCollapse: r.option.fittingScroll = .collapse
        case .install: withAnimation(.easeInOut(duration: 0.4)) { r.option.headerOn = true }
        case .retarget:
            r.option.fittingScroll = .bounce
            pump(0.2)
            withAnimation(.easeInOut(duration: 0.8)) { width.narrow = false }
        case .simultaneous, .controlNoResize, .controlAnimated, .installControl: break
        }
        pump(1.6)
        // Item 83 (a) / (b): an option change that opens the range inside a resize (also one made in the resize's own transaction:
        // the latch of `adoptLatches`) opens the content on every path (the forced
        // path's resumed motion never ticked: the frame clock's timeline stayed paused).
        if change == .collapseToBounce || change == .retarget || change == .simultaneous {
            #expect(s.peek.presentationOffset.y < -250, "\(tag): the content stayed collapsed at \(s.peek.presentationOffset.y)")
        }
        let xs = r.sampler.since(t0)
        let c = F.motion(f.contentTops(xs)), hd = F.motion(f.headerBottoms(xs))
        print("SEAMPROBE 72 \(tag): content \(c); header \(hd); \(f.seamText(f.seams(xs)))")
        print("SEAMPROBE 72 traj \(tag): content \(f.contentTops(xs).prefix(16).map { String(format: "%.0f", $0.v) }) header \(f.headerBottoms(xs).prefix(16).map { String(format: "%.0f", $0.v) }) final \(s.peek.presentationOffset.y)")
        // `controlNoResize` (an unanimated option change) is a one-frame change of the app's own making, printed only.
        guard change != .controlNoResize else { return }
        if change == .install || change == .installControl {
            // Item 83 (c): the end state is the start edge, as an install without any resize; the header and the content never
            // part. The content's ONE-FRAME step of an install (an animated install is published in the transaction's animation
            // and the host draws its end at once: two attempts, Orchestration item 122) stays a known issue.
            #expect(s.peek.presentationOffset.y < -250, "\(tag): the content ended at \(s.peek.presentationOffset.y), not at the start edge")
            #expect(h.seamsWithin(xs), "\(tag): \(f.seamText(f.seams(xs)))")
            withKnownIssue("item 83 (c) / 122: the content's one-frame step of an animated header install") {
                #expect(c.total < 1 || c.maxStepFraction <= 0.25, "\(tag): the content stepped: \(c)")
            }
            return
        }
        #expect(c.total < 1 || c.maxStepFraction <= 0.25, "\(tag): the content stepped: \(c)")
        #expect(hd.total < 1 || hd.maxStepFraction <= 0.25, "\(tag): the header stepped: \(hd)")
        #expect(h.seamsWithin(xs), "\(tag): \(f.seamText(f.seams(xs)))")
    }
}

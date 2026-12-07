import SwiftUI
import Testing
import UIKit
@testable import ZTronScrollView

/// SPIKE i15b (scratch worktree only, never committed): the 15-path cold slot reader (`HeaderSlotReader`).
@MainActor
@Suite(.serialized)
struct I15bSpikeTests {
    typealias Log = HeaderReviewD16Tests.Log
    typealias LogProbe = HeaderReviewD16Tests.LogProbe

    final class Model: ObservableObject {
        @Published var short = false
        @Published var narrow = false
    }

    /// The seam lab's resize, hosted: top-pinned height to 0.4 (`short`) or width to 0.6 (`narrow`), app-animated.
    struct Host: View {
        @ObservedObject var model: Model
        let state: ZTronScrollState
        let log: Log
        let size: ZTronHeaderSize
        let overflow: ZTronHeaderOverflow
        let counts: BodyCount
        var body: some View {
            GeometryReader { g in
                ZTronScrollView(.vertical, state: state) { StatefulContent(counts: counts) }
                    .withScalingHeader(size: size, overflow: overflow) { _ in LogProbe(log: log) }
                    .frame(width: model.narrow ? g.size.width * 0.6 : g.size.width,
                           height: model.short ? g.size.height * 0.4 : g.size.height)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
        }
    }

    func window<V: View>(_ view: V, size: CGSize = CGSize(width: 402, height: 874)) -> UIWindow {
        let w = UIWindow(frame: CGRect(origin: .zero, size: size))
        w.rootViewController = UIHostingController(rootView: view)
        w.makeKeyAndVisible()
        pump(0.4)
        return w
    }

    func host(_ path: OSPath, size: ZTronHeaderSize, overflow: ZTronHeaderOverflow, model: Model, log: Log,
              counts: BodyCount) -> (ZTronScrollState, UIWindow) {
        let s = makeState(path)
        let w = withOSPath(path) {
            window(Host(model: model, state: s, log: log, size: size, overflow: overflow, counts: counts))
        }
        var n = 0
        while s.peek.metrics.header == nil, n < 30 { pump(0.1); n += 1 }
        pump(0.3)
        s.endOfTurn()
        return (s, w)
    }

    /// F6 (open item 15 (b)): an app-animated top-pinned height change engages `.capped(0.5)`; every layout of the header
    /// after the change began has the final `R` (16+ by `HeaderSlotLayout`, 15 by the slot reader), none at the old one
    /// (re-set by the unanimated commit: the header lands in one frame).
    @Test(arguments: OSPath.allCases, [ZTronHeaderSize.aspectRatio(16.0 / 9.0, min: 64), .fixed(min: 64, max: 240)])
    func aCappedHeightChangeIsFinalInTheAnimatedPass(path: OSPath, size: ZTronHeaderSize) {
        let log = Log(), model = Model(), counts = BodyCount()
        let (s, w) = host(path, size: size, overflow: .capped(fraction: 0.5), model: model, log: log, counts: counts)
        defer { unhost(w) }
        let r0 = s.peek.metrics.header?.resting ?? -1
        log.sizes.removeAll()
        ZTronRenderCounters.reset()
        withAnimation(.linear(duration: 0.5)) { model.short.toggle() }
        for _ in 0..<40 { pump(1.0 / 60) }
        pump(0.4)
        let r1 = s.peek.metrics.header?.resting ?? -1
        #expect(abs(r1 - r0) > 10, "\(path) \(size): the limit engaged (R \(r0) -> \(r1))")
        let stale = log.sizes.filter { abs($0.height - r1) > 0.5 }
        #expect(stale.isEmpty, "\(path) \(size): laid out at a stale height \(stale) (all \(log.sizes))")
        // (the host's body re-runs for the model change: a parent rebuild, R7, runs the builder; S4 is the window test's)
        print("I15B height \(path) \(size): R \(r0) -> \(r1), slot runs \(ZTronRenderCounters.value("header.slot")), leaf \(ZTronRenderCounters.value("header.frame")), sizes \(log.sizes)")
    }

    /// S-RS-2: `.capped(0.25)` (engaged at 402, off at 241), half collapsed, width 402 -> 241 and back: no layout at a
    /// stale height for the width it is laid out at.
    @Test(arguments: OSPath.allCases)
    func aWidthChangeThatTurnsTheLimitOffIsFinalInTheAnimatedPass(path: OSPath) {
        let log = Log(), model = Model(), counts = BodyCount()
        let (s, w) = host(path, size: .aspectRatio(16.0 / 9.0, min: 64), overflow: .capped(fraction: 0.25), model: model,
                          log: log, counts: counts)
        defer { unhost(w) }
        s.snapHeader(to: .progress(0.5), animated: false)
        pump(0.3)
        s.endOfTurn()
        for narrow in [true, false] {
            log.sizes.removeAll()
            withAnimation(.linear(duration: 0.5)) { model.narrow = narrow }
            for _ in 0..<40 { pump(1.0 / 60) }
            pump(0.4)
            s.endOfTurn()
            let h = s.headerGeometry?.height ?? -1
            let W = s.peek.metrics.viewportSize.width
            let stale = log.sizes.filter { abs($0.width - W) < 0.5 && abs($0.height - h) > 0.5 }
            #expect(stale.isEmpty, "\(path) narrow \(narrow): laid out at \(W) with a stale height \(stale), final \(h) (all \(log.sizes))")
            print("I15B width \(path) narrow \(narrow): h \(h) at \(W), sizes \(log.sizes)")
        }
    }

    /// A header content that counts its body runs (S4: a resize re-lays it out, never re-evaluates it).
    struct HeaderBodyProbe: View {
        let counts: BodyCount
        var body: some View {
            counts.bodies += 1
            return Color.blue
        }
    }

    /// A `.fit` header content: ideal height `W · 9 / 16` at the proposed width, fills its live frame, logs it.
    struct FitProbe: View {
        let log: Log
        var body: some View {
            Color.clear.aspectRatio(16.0 / 9.0, contentMode: .fit)
                .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
                .overlay(LogProbe(log: log))
        }
    }

    struct FitHost: View {
        @ObservedObject var model: Model
        let state: ZTronScrollState
        let log: Log
        let overflow: ZTronHeaderOverflow
        let counts: BodyCount
        var body: some View {
            GeometryReader { g in
                ZTronScrollView(.vertical, state: state) { StatefulContent(counts: counts) }
                    .withScalingHeader(size: .fit(min: 64), overflow: overflow) { _ in FitProbe(log: log) }
                    .frame(width: model.narrow ? g.size.width * 0.6 : g.size.width,
                           height: model.short ? g.size.height * 0.4 : g.size.height)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
        }
    }

    /// 15 (b), `.fit` in the band: an app-animated width change lays the header out at the new width with its final
    /// height in the animated pass (16+ by `HeaderSlotLayout`'s ideal-size query, 15 by the ideal-ratio box), never at a
    /// stale height (the measuring pass's flip re-set it: the width landed / compounded, seam lab lateral 159 / 76 pt).
    @Test(arguments: OSPath.allCases, [(ZTronHeaderOverflow.uncapped, CGFloat(0.5)), (.capped(fraction: 0.25), 0.5),
                                       (.uncapped, 1), (.capped(fraction: 0.25), 1)])
    func aFitWidthChangeInTheBandIsFinalInTheAnimatedPass(path: OSPath, c: (ZTronHeaderOverflow, CGFloat)) {
        let (overflow, progress) = c
        let log = Log(), model = Model(), counts = BodyCount()
        let s = makeState(path)
        let w = withOSPath(path) { window(FitHost(model: model, state: s, log: log, overflow: overflow, counts: counts)) }
        defer { unhost(w) }
        var n = 0
        while s.peek.metrics.header == nil, n < 30 { pump(0.1); n += 1 }
        pump(0.3)
        s.endOfTurn()
        s.snapHeader(to: .progress(progress), animated: false)
        pump(0.3)
        s.endOfTurn()
        let r0 = s.peek.metrics.header?.resting ?? -1
        for narrow in [true, false] {
            log.sizes.removeAll()
            ZTronRenderCounters.reset()
            withAnimation(.linear(duration: 0.5)) { model.narrow = narrow }
            for _ in 0..<40 { pump(1.0 / 60) }
            pump(0.4)
            s.endOfTurn()
            let h = s.headerGeometry?.height ?? -1
            let W = s.peek.metrics.viewportSize.width
            let R = s.peek.metrics.header?.resting ?? -1
            let stale = log.sizes.filter { abs($0.width - W) < 0.5 && abs($0.height - h) > 0.5 }
            #expect(stale.isEmpty, "\(path) \(overflow) narrow \(narrow): laid out at \(W) with a stale height \(stale), final \(h) (all \(log.sizes))")
            // `.capped(0.25)` engages at 402 (L 195.25 < 226.125) and is off at 241 (L 195.25 > 135.75).
            let expected = min(W * 9 / 16, overflow == .uncapped ? .infinity : r0)
            #expect(abs(R - expected) < 0.5, "\(path) \(overflow) q \(progress): R \(R) at \(W), expected \(expected)")
            print("I15B fit \(path) \(overflow) q \(progress) narrow \(narrow): R0 \(r0) R \(R) h \(h) at \(W), sizes \(log.sizes), events \(ZTronRenderCounters.eventsJoined.suffix(900))")
        }
    }

    /// S4: the slot reader's closure never runs while the content scrolls, collapses the header or pulls it; it runs
    /// for a resize (15 / forced; there is none on 16+).
    @Test(arguments: OSPath.allCases)
    func theSlotReaderRunsOnResizesOnlyNeverPerFrame(path: OSPath) {
        let log = Log(), model = Model(), counts = BodyCount()
        let (s, w) = host(path, size: .fixed(min: 64, max: 240), overflow: .capped(fraction: 0.5), model: model, log: log,
                          counts: counts)
        defer { unhost(w) }
        let bodies = counts.bodies
        ZTronRenderCounters.reset()
        let steps = (1...60).map { CGFloat($0) * 3 } + (1...30).map { -CGFloat($0) * 2 }
        for x in steps {
            s.track(offset: CGPoint(x: 0, y: x - HeaderMath.base(s.peek.metrics)), zoom: 1)
            pump(0.02)
        }
        pump(0.1)
        #expect(ZTronRenderCounters.value("header.slot") == 0, "\(path): the slot reader ran \(ZTronRenderCounters.value("header.slot")) times during motion")
        #expect(ZTronRenderCounters.value("header.builder") == 0)
        #expect(counts.bodies == bodies, "\(path): content.body 0")
        print("I15B motion \(path): leaf bodies \(ZTronRenderCounters.value("header.frame")) for \(steps.count) steps")
    }

    /// S4, resize: the container is the window's root view (no parent body runs for a window resize): the slot reader
    /// runs (15 / forced) and the header's builder does not.
    @Test(arguments: OSPath.allCases)
    func aWindowResizeRunsTheSlotReaderNotTheBuilder(path: OSPath) {
        let counts = BodyCount(), hcounts = BodyCount()
        let s = makeState(path)
        let w = withOSPath(path) {
            window(ZTronScrollView(.vertical, state: s) { StatefulContent(counts: counts) }
                .withScalingHeader(size: .fixed(min: 64, max: 240), overflow: .capped(fraction: 0.5)) { _ in
                    HeaderBodyProbe(counts: hcounts)
                })
        }
        defer { unhost(w) }
        var n = 0
        while s.peek.metrics.header == nil, n < 30 { pump(0.1); n += 1 }
        pump(0.3)
        s.endOfTurn()
        let bodies = counts.bodies, hbodies = hcounts.bodies
        ZTronRenderCounters.reset()
        w.frame = CGRect(x: 0, y: 0, width: 402, height: 520)
        pump(0.8)
        let runs = ZTronRenderCounters.value("header.slot")
        #expect(path == .preferred ? runs == 0 : runs >= 1, "\(path): the slot reader ran \(runs) times for one resize")
        #expect(ZTronRenderCounters.value("header.builder") == 0, "\(path): no builder run for a resize")
        #expect(counts.bodies == bodies, "\(path): content.body 0 for a resize")
        #expect(hcounts.bodies == hbodies, "\(path): the header content's body ran \(hcounts.bodies - hbodies) times for a resize")
        print("I15B window resize \(path): R \(String(describing: s.peek.metrics.header?.resting)) at \(s.peek.metrics.viewportSize)")
        print("I15B resize \(path): slot runs \(runs), leaf bodies \(ZTronRenderCounters.value("header.frame")), events \(ZTronRenderCounters.eventsJoined.suffix(600))")
    }
}

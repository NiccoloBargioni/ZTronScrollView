import SwiftUI
import Testing
import UIKit
@testable import ZTronScrollView

/// `FirstUseWarm` (fold review F1): an app's animated change made in its own appear action lands in the same update as the
/// warm-up's zero-duration transaction. The warm-up must not draw it: an ambient `withAnimation` `scroll(to:)` from the
/// app's `onAppear` (the "scroll to the initial item" idiom) runs its whole duration on both paths. Before the fix the
/// warm-up re-ran the content's drawing leaf (`TransformHost`) in its own transaction: the content jumped to the target
/// and the phase was `.idle` at the first sample. Item 64 (header-first-use): under a scaling header, and with the safe area
/// (automatic insets), the same idiom was dropped (rows below).
@MainActor
@Suite(.serialized)
struct FirstUseWarmTests {
    /// The reviewer's probe: no header, 3000 pt of content, scrolled to 600 from the app's `onAppear` over 1.2 s.
    @Test(arguments: OSPath.allCases)
    func anAppearTimeAmbientScrollRunsItsDuration(path: OSPath) {
        let s = makeState(path)
        s.contentInsetAdjustmentBehavior = .never
        var samples: [String] = []
        let w = withOSPath(path) {
            host(ZTronScrollView(.vertical, state: s) { Color.yellow.frame(height: 3000) }
                .onAppear { withAnimation(.linear(duration: 1.2)) { s.scroll(to: CGPoint(x: 0, y: 600)) } })
        }
        defer { unhost(w) }
        pump(0.05); samples.append("0.05 \(s.phase) y=\(s.contentOffset.y)")
        pump(0.25); samples.append("0.30 \(s.phase) y=\(s.contentOffset.y)")
        pump(0.30); samples.append("0.60 \(s.phase) y=\(s.contentOffset.y)")
        let mid = s.contentOffset.y
        #expect(s.phase == .animating && mid > 50 && mid < 550, "\(path): mid-animation at 0.6 s of 1.2 s: \(samples)")
        pump(1.2)
        #expect(s.phase == .idle && s.contentOffset.y == 600, "\(path): end \(s.phase) \(s.contentOffset.y)")
    }

    // MARK: Item 64: the first layout's re-base

    typealias F = HeaderFittingContentTests

    final class Bodies { var content = 0 }

    /// 3060 pt of content with a content marker (`HeaderFittingContentTests.Sampler` reads its drawn top) at `markerAt`:
    /// the drawn content top is that top less `markerAt`. Under a header, 1000 pt on top (its top edge is the seam). Without
    /// one, 100 pt at 700, on screen from the resting top to the target: the forced path draws a fill under the viewport's
    /// clip pre-clipped (a 1000 pt marker on top was one 778 pt layer at the visible top until its bottom entered the
    /// viewport, a 230 pt "step" of the reading, not of the content) and no layer for a view off the window.
    struct Content: View {
        let bodies: Bodies
        let markerAt: CGFloat
        var body: some View {
            bodies.content += 1
            let marker: CGFloat = markerAt > 0 ? 100 : 1000
            return VStack(spacing: 0) {
                Color.yellow.frame(height: markerAt)
                F.color(F.contentMarker).frame(height: marker)
                Color.yellow.frame(height: 3060 - markerAt - marker)
            }
        }
    }

    /// Where the content marker is (`Content.markerAt`).
    static func markerAt(header: Bool) -> CGFloat { header ? 0 : 700 }

    func view(_ s: ZTronScrollState, header: Bool, bodies: Bodies, appear: @escaping () -> Void) -> AnyView {
        let base = ZTronScrollView(.vertical, state: s) { Content(bodies: bodies, markerAt: Self.markerAt(header: header)) }
        guard header else { return AnyView(base.onAppear(perform: appear)) }
        return AnyView(base.withScalingHeader(size: .fixed(min: 64, max: 240)) { _ in F.color(F.headerMarker) }
            .onAppear(perform: appear))
    }

    /// A 402 x 874 pt window (the safe area applies: automatic insets) beside the app's frame driver, sampled from its
    /// first display frame on (`hostDriven` pumps first). A warm-up host of the same view comes first, so the measured
    /// host's first frame is not the process's first use of these types (the sampler then sees it).
    func hostSampled(_ path: OSPath, header: Bool, _ make: (Bodies) -> AnyView) -> (window: UIWindow, sampler: F.Sampler, bodies: Bodies) {
        let warm = withOSPath(path) { hostDriven(view(makeState(path), header: header, bodies: Bodies()) {}) }
        unhost(warm)
        ScrollViewWindows.retireFinished()
        let bodies = Bodies()
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
        w.rootViewController = UIHostingController(rootView: AnyView(AppFrameDriver(content: withOSPath(path) { make(bodies) })))
        let sampler = F.Sampler()
        w.makeKeyAndVisible()
        sampler.start(w)
        return (w, sampler, bodies)
    }

    /// Item 64: the app's appear-time command.
    enum Command: String, Sendable, CaseIterable {
        /// `scroll(to:)`, in `withAnimation(.linear(duration: 1.2))` when animated.
        case scrollTo
        /// `setContentOffset(_:animated:)`: animated, the clock's critically damped spring.
        case setContentOffset
    }

    struct Case: Sendable, CustomTestStringConvertible {
        let header: Bool
        let command: Command
        var testDescription: String { "header \(header) \(command)" }
    }

    nonisolated static let cases: [Case] = [true, false].flatMap { h in Command.allCases.map { Case(header: h, command: $0) } }

    /// Item 64 (header-first-use): the idiom with the safe area, under a scaling header and without one. `onAppear` runs
    /// before the viewport's first report; the first layout re-based the presentation to the start edge (the start edge
    /// stays the start edge, D90) and wrote it into the target too, unanimated: a `scroll(to:)` was dropped (27.0, both
    /// paths: the content at rest, top 302 under the header and 62 without, at every frame; idle at 0.6 s), and an
    /// animated `setContentOffset`'s spring jumped at its first tick from the resting top to its pre-layout origin (302 pt
    /// under the header, which jumped to collapsed). Now the first layout starts it: drawn from the resting top at the first
    /// frame (no jump), on the app's curve to 600 (the linear 1.2 s, the clock's spring), the header collapsing on the
    /// content's top (the seam held), and no content body or header builder run while it moves.
    @Test(arguments: OSPath.allCases, cases)
    func anAppearTimeAnimatedScrollWithTheSafeAreaRunsFromTheRestingTop(path: OSPath, appear: Case) {
        let s = makeState(path)
        let header = appear.header, duration: TimeInterval = 1.2, end: CGFloat = 600
        let spring = appear.command == .setContentOffset
        let tag = "\(path) \(appear.testDescription)"
        let r = hostSampled(path, header: header) { bodies in
            view(s, header: header, bodies: bodies) {
                if spring {
                    s.setContentOffset(CGPoint(x: 0, y: end), animated: true)
                } else {
                    withAnimation(.linear(duration: duration)) { s.scroll(to: CGPoint(x: 0, y: end)) }
                }
            }
        }
        defer { r.sampler.stop(); unhost(r.window) }
        let t0 = CACurrentMediaTime()
        let midTime = spring ? 0.15 : duration / 2   // the spring (omega 10.9 /s) is about half way at 0.15 s
        var mid: (phase: ZTronScrollPhase, y: CGFloat)?
        var moving: (bodies: Int, builds: Int)?
        while CACurrentMediaTime() - t0 < duration + 0.5 {
            pump(1.0 / 60)
            let t = CACurrentMediaTime() - t0
            if moving == nil, t >= min(0.15, midTime - 0.05) { moving = (r.bodies.content, ZTronRenderCounters.value("header.builder")) }
            if mid == nil, t >= midTime { mid = (s.phase, s.contentOffset.y) }
        }
        let m = s.peek.metrics
        let top = m.adjustedContentInset.top
        #expect(abs(top - m.safeAreaInsets.top - (header ? 240 : 0)) < 0.5, "\(tag): the resting inset \(top)")
        let at = Self.markerAt(header: header)
        let xs = r.sampler.samples.compactMap { x in x.content.map { (t: x.t, v: $0 - at) } }
        let change = end + top
        let text = xs.prefix(8).map { String(format: "%.1f", $0.v) }.joined(separator: " ")
        // The first drawn frame: the resting top (a few frames of the motion at most, 10 % of it: the sampler's first
        // frame may come late under host load), never past it; the target would be 100 %.
        #expect(xs.count > 40, "\(tag): \(xs.count) samples")
        if let first = xs.first {
            #expect(first.v <= top + 0.5 && first.v >= top - 0.1 * change, "\(tag): first drawn top \(first.v) vs rest \(top): \(text)")
        }
        // On the curve: every step per display frame of its interval (`HeaderFittingContentTests.motion`, item 65: host
        // load's dropped frames counted) within 5 % of the change on the line (1.4 % per frame) and 10 % on the spring
        // (6.7 % at its fastest); a jump to the target is 100 %. Moving on 20 frames or more in 0.5 s, never back.
        let curve = F.motion(xs)
        let bound: CGFloat = spring ? 0.1 : 0.05
        let around = curve.worst.map { w in
            xs.filter { abs($0.t - xs[0].t - w.t) <= 0.1 }.map { String(format: "%.3f:%.1f", $0.t - xs[0].t, $0.v) }.joined(separator: " ")
        } ?? ""
        #expect(curve.maxStepFraction <= bound && curve.movesIn500 >= 20 && zip(xs, xs.dropFirst()).allSatisfy { $1.v - $0.v <= 0.5 },
                "\(tag): \(curve): \(text); around the worst step: \(around)")
        #expect(abs((xs.last?.v ?? 0) + end) < 0.5, "\(tag): lands at \(xs.last?.v ?? .nan) vs \(-end)")
        #expect(mid?.phase == .animating && (mid?.y ?? 0) > -top + 50 && (mid?.y ?? end) < end - 50,
                "\(tag): mid-animation at \(midTime) s: \(String(describing: mid))")
        #expect(s.phase == .idle && s.contentOffset.y == end, "\(tag): end \(s.phase) \(s.contentOffset.y)")
        // S4: nothing re-ran while it moved.
        #expect(r.bodies.content == moving?.bodies, "\(tag): content bodies \(r.bodies.content) vs \(String(describing: moving))")
        #expect(ZTronRenderCounters.value("header.builder") == moving?.builds,
                "\(tag): header builds \(ZTronRenderCounters.value("header.builder")) vs \(String(describing: moving))")
        if header, let band = m.header?.band {
            // The header collapses on the content's top: its bottom edge is the content's top until it is collapsed.
            let seams = r.sampler.samples.compactMap { x -> CGFloat? in
                guard let c = x.content.map({ $0 - at }), let h = x.header, c > top - band + 0.5 else { return nil }
                return c - h
            }
            #expect(seams.count > (spring ? 2 : 10) && seams.allSatisfy { abs($0) <= 0.5 },
                    "\(tag): \(F().seamText(seams))")
        }
    }

    /// Item 64: an unanimated appear-time command is drawn at its target from the first frame (before: the first layout's
    /// re-base dropped it, the content at rest; a `scroll(to:)` held for the layout was first drawn one frame at rest,
    /// the warm-up's zero-duration transaction taken for the app's).
    @Test(arguments: OSPath.allCases, cases)
    func anAppearTimeUnanimatedScrollWithTheSafeAreaIsDrawnAtItsTarget(path: OSPath, appear: Case) {
        let s = makeState(path)
        let end: CGFloat = 600
        let tag = "\(path) \(appear.testDescription)"
        let r = hostSampled(path, header: appear.header) { bodies in
            view(s, header: appear.header, bodies: bodies) {
                if appear.command == .setContentOffset {
                    s.setContentOffset(CGPoint(x: 0, y: end), animated: false)
                } else {
                    s.scroll(to: CGPoint(x: 0, y: end))
                }
            }
        }
        defer { r.sampler.stop(); unhost(r.window) }
        pump(0.5)
        let at = Self.markerAt(header: appear.header)
        let xs = r.sampler.samples.compactMap { $0.content.map { $0 - at } }
        #expect(!xs.isEmpty && xs.allSatisfy { abs($0 + end) < 0.5 }, "\(tag): drawn tops \(xs.prefix(8))")
        #expect(s.phase == .idle && s.contentOffset.y == end, "\(tag): \(s.phase) \(s.contentOffset.y)")
    }
    // MARK: Item 88 (d100-first-use): a newer appear-time command

    /// One appear-time command, to `y`.
    enum Step: String, Sendable, CaseIterable {
        case linearScroll, plainScroll, springOffset, plainOffset
        var animated: Bool { self == .linearScroll || self == .springOffset }
        @MainActor func run(_ s: ZTronScrollState, to y: CGFloat) {
            switch self {
            case .linearScroll: withAnimation(.linear(duration: 1.2)) { s.scroll(to: CGPoint(x: 0, y: y)) }
            case .plainScroll: s.scroll(to: CGPoint(x: 0, y: y))
            case .springOffset: s.setContentOffset(CGPoint(x: 0, y: y), animated: true)
            case .plainOffset: s.setContentOffset(CGPoint(x: 0, y: y), animated: false)
            }
        }
    }

    struct Pair: Sendable, CustomTestStringConvertible {
        let header: Bool
        let first: Step
        let second: Step
        var testDescription: String { "header \(header) \(first) then \(second)" }
    }

    nonisolated static let pairs: [Pair] = [true, false].flatMap { h in
        Step.allCases.flatMap { a in Step.allCases.filter { $0 != a }.map { Pair(header: h, first: a, second: $0) } }
    }

    /// Item 88: two appear-time commands before the first layout: the newer one wins (`beginIntervention` drops the held
    /// one), whatever the transactions the older one left for the container's hook: the final offset is the newer's, an
    /// unanimated one is drawn at its target from the first frame, an animated one starts at the resting top and never
    /// jumps (and never draws the older command's target).
    @Test(arguments: OSPath.allCases, pairs)
    func aNewerAppearTimeCommandWins(path: OSPath, pair: Pair) {
        let s = makeState(path)
        let (a, b): (CGFloat, CGFloat) = (400, 650)   // the 100 pt marker (at 700) stays on screen at both
        let tag = "\(path) \(pair.testDescription)"
        let r = hostSampled(path, header: pair.header) { bodies in
            view(s, header: pair.header, bodies: bodies) { pair.first.run(s, to: a); pair.second.run(s, to: b) }
        }
        defer { r.sampler.stop(); unhost(r.window) }
        pump(2.0)
        let top = s.peek.metrics.adjustedContentInset.top
        let at = Self.markerAt(header: pair.header)
        let xs = r.sampler.samples.compactMap { x in x.content.map { (t: x.t, v: $0 - at) } }
        #expect(s.phase == .idle && s.contentOffset.y == b, "\(tag): end \(s.phase) \(s.contentOffset.y)")
        #expect(abs((xs.last?.v ?? 0) + b) < 0.5, "\(tag): lands at \(xs.last?.v ?? .nan) vs \(-b)")
        if !pair.second.animated {
            #expect(xs.allSatisfy { abs($0.v + b) < 0.5 }, "\(tag): drawn tops \(xs.prefix(8).map(\.v))")
        } else if let first = xs.first {
            let change = b + top
            #expect(first.v <= top + 0.5 && first.v >= top - 0.1 * change, "\(tag): first drawn top \(first.v) vs rest \(top)")
            let curve = F.motion(xs)
            #expect(curve.maxStepFraction <= (pair.second == .springOffset ? 0.12 : 0.05), "\(tag): \(curve)")
            #expect(xs.allSatisfy { $0.v >= -b - 0.5 && $0.v <= top + 0.5 }, "\(tag): within the rest and the end")
        }
    }

    // MARK: Item 89 (d100-first-use): the first layout comes late

    /// Like `hostSampled`, in a window with no height until `layoutAfter` (an app whose container is laid out after its
    /// `onAppear` by more than one frame: the viewport's first report is late): the commands are made, the stall guard
    /// of the drawn feed (0.1 s) and the clock have time to run, then the window gets its size.
    /// The container proposed no height until `gate.open` (the first viewport report is 402 x 0, as a sheet's on 17.5).
    final class Gate: ObservableObject { @Published var open = false }
    struct Gated: View {
        @ObservedObject var gate: Gate
        let content: AnyView
        var body: some View { content.frame(height: gate.open ? nil : 0, alignment: .top) }
    }

    func hostLate(_ path: OSPath, header: Bool, gate: Gate, _ make: (Bodies) -> AnyView) -> (window: UIWindow, sampler: F.Sampler, bodies: Bodies) {
        let warm = withOSPath(path) { hostDriven(view(makeState(path), header: header, bodies: Bodies()) {}) }
        unhost(warm)
        ScrollViewWindows.retireFinished()
        let bodies = Bodies()
        let w = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
        w.rootViewController = UIHostingController(rootView: AnyView(AppFrameDriver(content: withOSPath(path) {
            AnyView(Gated(gate: gate, content: make(bodies))) })))
        let sampler = F.Sampler()
        w.makeKeyAndVisible()
        sampler.start(w)
        return (w, sampler, bodies)
    }

    /// Opens the gate, waits for the first layout and returns the time from which what is drawn is judged.
    func openLate(_ gate: Gate, _ s: ZTronScrollState) -> CFTimeInterval {
        pump(0.45)   // the stall guard (0.1 s) and the clock get their turns before the layout
        gate.open = true
        var t = CACurrentMediaTime()
        while s.peek.metrics.viewportSize.height <= 0, CACurrentMediaTime() - t < 2 { pump(1.0 / 120) }
        t = CACurrentMediaTime()
        return t
    }

    struct Late: Sendable, CustomTestStringConvertible {
        let step: Step
        let header: Bool
        var testDescription: String { "header \(header) \(step)" }
    }

    nonisolated static let lates: [Late] = [true, false].flatMap { h in Step.allCases.map { Late(step: $0, header: h) } }

    @Test(arguments: OSPath.allCases, lates)
    func aCommandSurvivesAFirstLayoutThatComesLate(path: OSPath, late: Late) {
        let (step, header) = (late.step, late.header)
        let s = makeState(path)
        let end: CGFloat = 600
        let tag = "\(path) header \(header) \(step)"
        ZTronRenderCounters.events.removeAll()
        let gate = Gate()
        let r = hostLate(path, header: header, gate: gate) { bodies in
            view(s, header: header, bodies: bodies) { step.run(s, to: end) }
        }
        defer { r.sampler.stop(); unhost(r.window) }
        let tLaidOut = openLate(gate, s)   // the first layout has run: what is drawn from here on is judged
        pump(2.0)
        let top = s.peek.metrics.adjustedContentInset.top
        let at = Self.markerAt(header: header)
        // The first frame after the metrics show the layout is still the one before it on 17.5 (the content drawn in the
        // gated container, 450 pt down): not judged.
        let xs = Array(r.sampler.samples.compactMap { x in x.t >= tLaidOut ? x.content.map { (t: x.t, v: $0 - at) } : nil }.dropFirst())
        #expect(s.phase == .idle && s.contentOffset.y == end, "\(tag): end \(s.phase) \(s.contentOffset.y)")
        #expect(abs((xs.last?.v ?? 0) + end) < 0.5, "\(tag): lands at \(xs.last?.v ?? .nan) vs \(-end)")
        if !step.animated {
            #expect(xs.allSatisfy { abs($0.v + end) < 0.5 }, "\(tag): drawn tops \(xs.prefix(8).map(\.v))")
        } else if let first = xs.first {
            let change = end + top
            #expect(first.v <= top + 0.5 && first.v >= top - 0.1 * change, "\(tag): first drawn top \(first.v) vs rest \(top): \(xs.prefix(8).map { String(format: "%.1f", $0.v) }); events \(ZTronRenderCounters.eventsJoined.suffix(1200))")
            let curve = F.motion(xs)
            #expect(curve.maxStepFraction <= (step == .springOffset ? 0.12 : 0.05), "\(tag): \(curve)")
        }
    }

    /// Item 90 (d100-first-use): no command at all: a first layout that comes after a zero-height pass (the header's inset
    /// recorded at the zero viewport) draws the content at the start edge, below the header, as an on-time layout does.
    @Test(arguments: OSPath.allCases, [true, false])
    func aLateFirstLayoutDrawsTheContentAtTheStartEdge(path: OSPath, header: Bool) {
        let s = makeState(path)
        ZTronRenderCounters.events.removeAll()
        let gate = Gate()
        let r = hostLate(path, header: header, gate: gate) { bodies in view(s, header: header, bodies: bodies) {} }
        defer { r.sampler.stop(); unhost(r.window) }
        let tLaidOut = openLate(gate, s)
        pump(0.6)
        let top = s.peek.metrics.adjustedContentInset.top
        let at = Self.markerAt(header: header)
        // The first frame after the metrics show the layout is still the one before it on 17.5 (the content drawn in the
        // gated container, 450 pt down): not judged.
        let xs = Array(r.sampler.samples.compactMap { x in x.t >= tLaidOut ? x.content.map { (t: x.t, v: $0 - at) } : nil }.dropFirst())
        #expect(!xs.isEmpty && xs.allSatisfy { abs($0.v - top) < 0.5 },
                "\(path) header \(header): drawn tops \(xs.prefix(6).map { String(format: "%.1f", $0.v) }) vs the start edge \(top) (offset \(s.contentOffset.y)); events \(ZTronRenderCounters.eventsJoined.suffix(900))")
    }
}

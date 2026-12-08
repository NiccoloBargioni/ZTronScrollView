import SwiftUI
import Testing
import UIKit
@testable import ZTronScrollView

/// T10 (d100-ui2, ShortCollapseUITests on 27.0 forced): a rotation while collapsed ran the header's builder once in 2 of 8
/// runs at 9035d46 (both configurations). A rotation is an environment change (the size classes) and can re-evaluate the
/// container; while SwiftUI has only just met a type it compares the type's values byte for byte (D43). Handed the spec
/// inline (a closure, enums with payloads, inner padding), the header slots compared unequal there: `HeaderOverlay` ran
/// again and the new `HeaderHost` compared unequal in some processes, so the builder ran (a scratch `_printChanges()`
/// build of the demo: each early environment change re-ran the container, both slots and, in some processes, the host).
/// The slots now hold one pointer to the spec (`HeaderSpecBox`), the same until the next `withScalingHeader` call.
@MainActor
@Suite(.serialized)
struct HeaderSlotInputTests {
    /// The slots' values are pointers, then the slot flag: nothing a byte compare reads can differ while unchanged (at
    /// 9035d46, with the spec inline: HeaderHost and HeaderOverlay were larger and both checks failed).
    @Test func theSlotsHoldPointersOnly() {
        let word = MemoryLayout<Int>.size
        #expect(MemoryLayout<HeaderSpecBox?>.size == word)
        #expect(MemoryLayout<HeaderHost>.size == 2 * word, "HeaderHost: the box and the state")
        #expect(MemoryLayout.offset(of: \HeaderOverlay.behind) == 2 * word)
        #expect(MemoryLayout<HeaderOverlay>.size == 2 * word + 1, "HeaderOverlay: the box, the state, the slot flag")
    }

    /// A copy of the view value (what a container evaluation hands on) and a member applied after `withScalingHeader` keep
    /// the box; a `withScalingHeader` call makes a new one (the parent's body ran: its new builder is applied, R7).
    @Test func theBoxLivesUntilTheNextWithScalingHeaderCall() throws {
        let v = ZTronScrollView { Color.clear }.withScalingHeader(size: .fixed(max: 200)) { _ in Color.red }
        let box = try #require(v.config.headerBox)
        let copy = v
        #expect(copy.config.headerBox === box)
        #expect(v.zoomRange(min: .absolute(1), max: .absolute(3)).config.headerBox === box, "a member after it keeps it")
        #expect(v.config.header?.size == .fixed(max: 200), "the spec reads through the box")
        let again = v.withScalingHeader(size: .fixed(max: 200)) { _ in Color.red }
        #expect(again.config.headerBox !== box, "a new withScalingHeader call is a new spec")
        #expect(ZTronScrollView { Color.clear }.config.headerBox == nil)
    }

    final class Flip: ObservableObject {
        @Published var on = false
    }

    /// The container below an environment change it reads: the pull behavior twin (`ScrollViewConfig.headerPull`, a cold
    /// configuration change that runs no content or header body). The view value is built once, so the parent's body never
    /// rebuilds it. (Not the double-tap twin: its presence changes the gesture chain's structure, so a toggle gives the
    /// content a new identity.)
    struct Host<Content: View>: View {
        @ObservedObject var flip: Flip
        let content: Content
        var body: some View {
            content.ztronScalingHeaderPullBehavior(flip.on ? .followContent : .openGap)
        }
    }

    /// One content type per case (D43's method): while SwiftUI has only just met a view type it re-runs the view on its
    /// parent's updates, whatever the library hands it, for some seconds into the process (a 2-suite process at c9ae40a:
    /// once per flip in every case; the next one: at the first flip only, `_printChanges()` "@self changed"). Warmed first,
    /// then measured on the settled type.
    struct FirstUseContent<Tag>: View {
        let counts: BodyCount
        @State private var id = UUID()
        var body: some View {
            counts.bodies += 1
            counts.ids.insert(id)
            return Color.red.frame(height: 1000)
        }
    }
    enum PreferredCompress {}
    enum PreferredSlide {}
    enum FallbackCompress {}
    enum FallbackSlide {}

    /// The builder's own runs (the global counters also count the suites running beside this one).
    final class Builds { var count = 0 }

    struct HeaderBodyProbe: View {
        let counts: BodyCount
        var body: some View {
            counts.bodies += 1
            return Color.blue
        }
    }

    func window<V: View>(_ view: V, size: CGSize = CGSize(width: 402, height: 874)) -> UIWindow {
        let w = UIWindow(frame: CGRect(origin: .zero, size: size))
        w.rootViewController = UIHostingController(rootView: view)
        w.makeKeyAndVisible()
        pump(0.4)
        return w
    }

    /// Container evaluations that are not a parent rebuild (environment changes, both slots): each change reaches the
    /// container (the committed pull behavior follows it) and the header's builder never runs, from the first change, while
    /// SwiftUI may still compare the slot types byte for byte (D43: at 9035d46, in a fresh 2-suite process, the builder ran
    /// at 4 of 4 changes on the preferred path, both collapse modes; in a process that had met the types: 0, so
    /// `theSlotsHoldPointersOnly` is the guard that fails without the box in any process). Once the content type is warmed
    /// (SwiftUI's own first-use re-runs of a user view, 4 of 4 changes there at 9035d46 too), neither content body runs.
    @Test(arguments: OSPath.allCases, [ZTronHeaderCollapseBehavior.compress, .slideBehind(parallax: 1)])
    func anEnvironmentChangeRunsTheContainerNotTheBuilder(path: OSPath, collapse: ZTronHeaderCollapseBehavior) {
        switch (path, collapse.kind.isSlideBehind) {
        case (.preferred, false): environmentChanges(path, collapse, PreferredCompress.self)
        case (.preferred, true): environmentChanges(path, collapse, PreferredSlide.self)
        case (.forcedFallback, false): environmentChanges(path, collapse, FallbackCompress.self)
        case (.forcedFallback, true): environmentChanges(path, collapse, FallbackSlide.self)
        }
    }

    private func environmentChanges<Tag>(_ path: OSPath, _ collapse: ZTronHeaderCollapseBehavior, _: Tag.Type) {
        let counts = BodyCount(), hcounts = BodyCount(), builds = Builds(), flip = Flip()
        let s = makeState(path)
        let w = withOSPath(path) {
            window(Host(flip: flip, content: ZTronScrollView(.vertical, state: s) { FirstUseContent<Tag>(counts: counts) }
                .withScalingHeader(size: .fixed(min: 64, max: 240), collapse: collapse) { _ in
                    builds.count += 1
                    return HeaderBodyProbe(counts: hcounts)
                }))
        }
        defer { unhost(w) }
        var n = 0
        while s.peek.metrics.header == nil, n < 30 { pump(0.1); n += 1 }
        pump(0.3)
        s.endOfTurn()
        let tag = "\(path) \(collapse.kind)"
        guard s.peek.metrics.header != nil else { Issue.record("\(tag): unresolved"); return }
        // A round: four changes of the twin; `applied` counts the changes the committed metrics followed.
        func round() -> (applied: Int, builds: Int, content: Int, header: Int) {
            let b = counts.bodies, h = hcounts.bodies, k = builds.count
            var applied = 0
            for _ in 0..<4 {
                flip.on.toggle()
                pump(0.15)
                if s.peek.metrics.header?.pull == (flip.on ? .followContent : .openGap) { applied += 1 }
            }
            return (applied, builds.count - k, counts.bodies - b, hcounts.bodies - h)
        }
        // The first round cold, then rounds until one costs the content nothing (at most 20, about 12 s), then the
        // measured round. The builder is counted over all of them.
        let cold = round()
        var warm = 0, allBuilds = cold.builds
        while warm < 20 {
            let r = round()
            allBuilds += r.builds
            if r.content == 0 && r.header == 0 { break }
            warm += 1
        }
        let r = round()
        allBuilds += r.builds
        print("D100 slot env \(tag): cold applied \(cold.applied) builder \(cold.builds) content \(cold.content); warm-up rounds "
              + "\(warm); applied \(r.applied) builder \(r.builds) content \(r.content) header content \(r.header); "
              + "builder over all rounds \(allBuilds), ids \(counts.ids.count)")
        #expect(cold.applied == 4 && r.applied == 4, "\(tag): every change reached the container (\(cold.applied), \(r.applied) of 4)")
        #expect(allBuilds == 0, "\(tag): no builder run (\(cold.builds) in the cold round, \(allBuilds) in all)")
        #expect(r.content == 0, "\(tag): content.body 0 once warmed (\(r.content), warm-up rounds \(warm))")
        #expect(r.header == 0, "\(tag): the header content's body 0 (\(r.header))")
        #expect(counts.ids.count == 1, "\(tag): the content keeps its identity")
    }
}

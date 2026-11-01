import SwiftUI
import Testing
import ZTronScrollPhysics
@testable import ZTronScrollView

/// D67 (DBG-s11, measured against SwiftUI's `ScrollView` + `.refreshable` on 27.0 and 17.5): with a refresh control native
/// pulls the control's 60 pt 1:1 and rubber-bands the rest, `x ≤ 60 ? x : 60 + f(x − 60)` (x = finger travel − 10), and
/// triggers at a shown pull of `max(75, 0.2 × viewport)`. Without one, the plain band (`PanSessionTests`). The end edges
/// mirror the top one (user, D67), their run being the whole hold (`loadMorePadding` included).
@MainActor
@Suite(.serialized)
struct RefreshBandTests {
    /// The pull shown for `x` points of finger travel past the hysteresis, one recognition sample from rest.
    private func shown(_ r: RefreshRig, travel x: CGFloat, edge: Edge = .top) -> CGFloat {
        r.touchDown()
        let t = (edge == .top || edge == .leading ? 1 : -1) * (10 + x)
        r.drag(edge == .leading || edge == .trailing ? CGSize(width: t, height: 0) : CGSize(width: 0, height: t))
        let p = r.pull(edge)
        r.pan.handle(.cancelled)
        r.settle()
        return p
    }

    @Test(arguments: OSPath.allCases) func theTopRefresherPullsItsHoldOneToOneThenBands(path: OSPath) {
        let band = RubberBand(dimension: 800)
        for x: CGFloat in [20, 45, 60, 61, 100, 190, 400] {
            let r = RefreshRig(path)
            let expected = x <= 60 ? x : 60 + band.displacement(forOverscroll: x - 60)
            #expect(abs(shown(r, travel: x) - expected) < 0.01, "travel \(x)")
        }
        // The free run is the edge's hold: holdOffset wins over the indicator height.
        let r = RefreshRig(path, configs: [.top: ZTronRefreshConfiguration(indicatorHeight: 44, holdOffset: 80)])
        #expect(abs(shown(r, travel: 80) - 80) < 0.01)
        #expect(abs(shown(r, travel: 120) - (80 + band.displacement(forOverscroll: 40))) < 0.01)
    }

    /// A bottom (load-more) refresher mirrors the top one over its whole hold, 60 + 44 pt; an overlay never pushes the
    /// content and keeps the plain band, and so does an edge without a refresher.
    @Test(arguments: OSPath.allCases) func theBottomEdgeMirrorsTheTopOneAndOverlaysKeepThePlainBand(path: OSPath) {
        let band = RubberBand(dimension: 800)
        var loadMore = ZTronRefreshConfiguration.loadMore
        loadMore.triggerDistance = 1000                                         // no read fires and holds the edge
        for content: CGFloat in [500, 3000] {                                   // fits, and scrolled to its end
            let bottom = RefreshRig(path, configs: [.bottom: loadMore], content: CGSize(width: 390, height: content))
            if content > 800 { bottom.state.setContentOffset(CGPoint(x: 0, y: content - 800), animated: false) }
            #expect(bottom.refresh.bandFree(.bottom) == 104 && bottom.refresh.bandFree(.top) == 0)
            #expect(abs(shown(bottom, travel: 100, edge: .bottom) - 100) < 0.01, "content \(content)")
            #expect(abs(shown(bottom, travel: 150, edge: .bottom) - (104 + band.displacement(forOverscroll: 46))) < 0.01,
                    "content \(content)")
            #expect(abs(shown(bottom, travel: 100) - band.displacement(forOverscroll: 100)) < 0.01 || content > 800,
                    "no refresher at the top: plain band")
        }
        let overlay = RefreshRig(path, overlay: true)
        #expect(abs(shown(overlay, travel: 100) - band.displacement(forOverscroll: 100)) < 0.01)
        #expect(overlay.refresh.bandFree(.top) == 0)
    }

    @Test(arguments: OSPath.allCases) func horizontalRefreshersPullTheirHoldOneToOne(path: OSPath) {
        let unfired = ZTronRefreshConfiguration(triggerDistance: 1000)          // no read fires and holds its edge
        let r = RefreshRig(path, configs: [.leading: unfired, .trailing: unfired],
                           axes: .horizontal, content: CGSize(width: 300, height: 800))
        #expect(abs(shown(r, travel: 50, edge: .leading) - 50) < 0.01)
        #expect(abs(shown(r, travel: 160, edge: .leading)
                    - (60 + RubberBand(dimension: 390).displacement(forOverscroll: 100))) < 0.01)
        #expect(abs(shown(r, travel: 50, edge: .trailing) - 50) < 0.01)
        #expect(abs(shown(r, travel: 160, edge: .trailing)
                    - (60 + RubberBand(dimension: 390).displacement(forOverscroll: 100))) < 0.01)
    }

    /// While the edge holds, its bounds already include the hold: a pull past the held edge is the plain band from there.
    @Test(arguments: OSPath.allCases) func aHeldEdgeBandsFromTheHold(path: OSPath) async {
        let r = RefreshRig(path)
        r.pullAndRelease(to: 200)
        r.settle()
        await r.pumpTasks()
        #expect(r.hold.top == 60 && r.engine().holdApplied)
        #expect(r.refresh.bandFree(.top) == 0 && r.pan.peekEnvironment().bandFreeY.start == 0)
        await r.completeAction()
        r.wait(1.0); r.fireWakes(); await r.pumpTasks(); r.settle()
        #expect(r.hold.top == 0 && r.refresh.bandFree(.top) == 60, "the free run is back once the hold cleared")
    }

    /// Catching content that returns from a pull inside the free run rebuilds the baseline with the same band: the content
    /// does not jump under the touch.
    @Test(arguments: OSPath.allCases, [Edge.top, .bottom])
    func aCatchDuringTheReturnKeepsThePosition(path: OSPath, edge: Edge) {
        for target: CGFloat in [40, 100] {
            let r = RefreshRig(path, configs: [edge: ZTronRefreshConfiguration(triggerDistance: 1000)],
                               content: CGSize(width: 390, height: 500))
            r.pullAndRelease(to: target, edge: edge)
            r.tick(5)
            let before = r.offset.y
            #expect(abs(before) > 1, "\(edge) still returning (\(before))")
            r.touchDown()
            r.drag(CGSize(width: 0, height: edge == .top ? 0.0001 : -0.0001))
            #expect(abs(r.offset.y - before) < 0.05, "\(edge) target \(target): \(before) → \(r.offset.y)")
        }
    }

    // MARK: automatic trigger distance

    @Test func theAutomaticTriggerIsAFifthOfTheViewportFrom75() {
        let auto = ZTronRefreshConfiguration()
        #expect(auto.triggerDistance == nil)
        #expect(auto.resolvedTriggerDistance(viewportLength: 240) == 75)
        #expect(auto.resolvedTriggerDistance(viewportLength: 360) == 75)
        #expect(auto.resolvedTriggerDistance(viewportLength: 600) == 120)
        #expect(auto.resolvedTriggerDistance(viewportLength: 680) == 136)
        #expect(auto.resolvedTriggerDistance(viewportLength: .nan) == 75)
        #expect(ZTronRefreshConfiguration(triggerDistance: 100).resolvedTriggerDistance(viewportLength: 600) == 100)
    }

    /// The engine reads the viewport on its edge's axis: `dragPosition = pull ÷ resolved trigger`, and the action fires at it.
    @Test(arguments: OSPath.allCases) func theAutomaticTriggerFollowsTheViewport(path: OSPath) async {
        for (viewport, trigger): (CGSize, CGFloat) in [(CGSize(width: 390, height: 800), 160), (CGSize(width: 390, height: 360), 75)] {
            let r = RefreshRig(path, configs: [.top: ZTronRefreshConfiguration()], viewport: viewport, automaticTrigger: true)
            r.touchDown()
            r.finger(toPull: trigger / 2)
            #expect(abs(r.refreshState().dragPosition - 0.5) < 0.01, "viewport \(viewport.height)")
            r.finger(toPull: trigger - 1)
            await r.pumpTasks()
            #expect(r.gate.started == 0, "viewport \(viewport.height): not yet at \(trigger - 1)")
            r.finger(toPull: trigger + 0.5)
            await r.pumpTasks()
            #expect(r.gate.started == 1, "viewport \(viewport.height): fires at \(trigger)")
        }
        let wide = RefreshRig(path, configs: [.leading: ZTronRefreshConfiguration()], axes: .horizontal,
                              viewport: CGSize(width: 800, height: 300), content: CGSize(width: 3000, height: 300),
                              automaticTrigger: true)
        wide.touchDown()
        wide.finger(toPull: 80, edge: .leading)
        #expect(abs(wide.refreshState(.leading).dragPosition - 0.5) < 0.01, "a leading edge reads the width (160)")
    }
}

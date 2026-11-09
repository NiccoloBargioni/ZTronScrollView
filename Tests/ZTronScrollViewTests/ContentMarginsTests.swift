import SwiftUI
import Testing
import UIKit
@testable import ZTronScrollView

@MainActor final class MarginModel: ObservableObject { @Published var top: CGFloat = 10 }

struct MarginHost: View {
    @ObservedObject var model: MarginModel
    let state: ZTronScrollState
    let counter: Counter
    var body: some View {
        ZTronScrollView(state: state) { MarginCountedContent(counter: counter) }.contentMargins(.top, model.top, for: .scrollContent)
    }
}

struct MarginCountedContent: View {
    let counter: Counter
    var body: some View {
        counter.runs += 1
        return Color.red.frame(height: 1000)
    }
}

/// M8-2 (design M8 §3): margins, the container-relative frame and the viewport clip — the pure parts, then the hosted flow.
@MainActor
@Suite(.serialized)
struct ContentMarginsTests {
    // MARK: EdgeValues

    @Test func setKeepsOrOverwritesPerEdgeAndOverFallsBackPerEdge() {
        var v = EdgeValues()
        v.set(.top, EdgeInsets(all: 30), overwrite: false)
        v.set([.top, .leading], EdgeInsets(all: 10), overwrite: false)
        #expect(v == EdgeValues(top: 30, leading: 10))
        v.set(.top, EdgeInsets(all: 5), overwrite: true)
        #expect(v.top == 5)
        let outer = EdgeValues(top: 1, leading: 2, bottom: 3, trailing: 4)
        #expect(v.over(outer) == EdgeValues(top: 5, leading: 10, bottom: 3, trailing: 4))
        #expect(EdgeValues().insets == EdgeInsets())
    }

    @Test func placementSplitsBetweenContentAndIndicators() {
        var c = ChromeConfig()
        EdgeValues.apply(.all, EdgeInsets(all: 7), for: .scrollContent, to: &c, overwrite: true)
        #expect(c.contentMargins.insets == EdgeInsets(all: 7) && c.indicatorMargins == EdgeValues())
        c = ChromeConfig()
        EdgeValues.apply(.bottom, EdgeInsets(all: 7), for: .scrollIndicators, to: &c, overwrite: true)
        #expect(c.contentMargins == EdgeValues() && c.indicatorMargins == EdgeValues(bottom: 7))
        c = ChromeConfig()
        EdgeValues.apply(.top, EdgeInsets(all: 7), for: .automatic, to: &c, overwrite: true)
        #expect(c.contentMargins == EdgeValues(top: 7) && c.indicatorMargins == EdgeValues(top: 7))
    }

    @Test func membersStoreTheFirstCallPerEdge() {
        let v: ZTronScrollView<Color> = ZTronScrollView { Color.red }
            .contentMargins(.top, 30)
            .contentMargins(.all, EdgeInsets(top: 1, leading: 2, bottom: 3, trailing: 4), for: .scrollContent)
            .contentMargins(9, for: .scrollIndicators)
        #expect(v.chrome.contentMargins == EdgeValues(top: 30, leading: 2, bottom: 3, trailing: 4))
        #expect(v.chrome.indicatorMargins == EdgeValues(top: 30, leading: 9, bottom: 9, trailing: 9))
    }

    @Test func twinsWriteTheEnvironmentAndTheInnerOneWins() {
        let box = ConfigBox()
        let w = host(EnvironmentProbe(box: box).ztronContentMargins(.top, 30).ztronContentMargins(.all, 5, for: .scrollContent))
        #expect(box.config.contentMargins == EdgeValues(top: 30, leading: 5, bottom: 5, trailing: 5))
        #expect(box.config.indicatorMargins == EdgeValues(top: 30))
        unhost(w)
    }

    @Test func crossInsetsAreTheEdgesAcrossTheAxesTheViewDoesNotScroll() {
        let m = EdgeInsets(top: 1, leading: 2, bottom: 3, trailing: 4)
        #expect(ContentMarginsLayout.crossInsets(m, axes: .vertical) == EdgeInsets(top: 0, leading: 2, bottom: 0, trailing: 4))
        #expect(ContentMarginsLayout.crossInsets(m, axes: .horizontal) == EdgeInsets(top: 1, leading: 0, bottom: 3, trailing: 0))
        #expect(ContentMarginsLayout.crossInsets(m, axes: [.horizontal, .vertical]) == EdgeInsets())
    }

    // MARK: container-relative frame

    @Test func gridLengthFollowsTheNativeFormula() {
        #expect(ContainerRelativeLength.grid(count: 3, span: 2, spacing: 10).resolve(200, axis: .horizontal) == 130)
        #expect(ContainerRelativeLength.grid(count: 1, span: 1, spacing: 10).resolve(200, axis: .horizontal) == 200)
        #expect(ContainerRelativeLength.grid(count: 0, span: 0, spacing: 0).resolve(200, axis: .horizontal) == 200)
        #expect(ContainerRelativeLength.grid(count: 3, span: 2, spacing: 10).resolve(0, axis: .horizontal) == 10, "measured: the cell clamps at 0")
        #expect(ContainerRelativeLength.full.resolve(-5, axis: .vertical) == 0)
        #expect(ContainerRelativeLength.custom { l, a in a == .vertical ? l / 4 : l }.resolve(200, axis: .vertical) == 50)
    }

    @Test func theContainerIsTheViewportMinusTheAdjustedInsetAndNilBeforeLayout() {
        var m = ScrollMetrics()
        #expect(ContainerRelativeMath.container(m) == nil)
        #expect(ContainerRelativeMath.frame(m, axes: .horizontal, length: .full) == (nil, nil))
        m.viewportSize = CGSize(width: 200, height: 200)
        m.adjustedContentInset = EdgeInsets(top: 92, leading: 20, bottom: 20, trailing: 20)
        #expect(ContainerRelativeMath.container(m) == CGSize(width: 160, height: 88))
        let f = ContainerRelativeMath.frame(m, axes: .horizontal, length: .full)
        #expect(f.width == 160 && f.height == nil)
    }

    // MARK: clip

    @Test func theViewportClipIsTheRectOrAVeryLargeRect() {
        let r = CGRect(x: 0, y: 0, width: 100, height: 50)
        #expect(ViewportClip(disabled: false).path(in: r).boundingRect == r)
        #expect(ViewportClip(disabled: true).path(in: r).boundingRect.contains(CGRect(x: -5000, y: -5000, width: 10000, height: 10000)))
    }

    @Test func clipAndBackgroundMembersAndTwin() {
        let v: ZTronScrollView<Color> = ZTronScrollView { Color.red }.scrollClipDisabled().scrollContentBackground(.hidden)
        #expect(v.chrome.clipDisabled == true && v.chrome.contentBackground == .hidden)
        let box = ConfigBox()
        let w = host(EnvironmentProbe(box: box).ztronScrollClipDisabled())
        #expect(box.config.clipDisabled == true)
        unhost(w)
    }

    // MARK: hosted

    @Test(arguments: OSPath.allCases) func aMarginChangeAfterTheFirstLayoutReachesTheAdjustedInsetWithoutAContentBody(path: OSPath) {
        withOSPath(path) {
            let state = makeState(path)
            let model = MarginModel()
            let counter = Counter()
            let w = host(MarginHost(model: model, state: state, counter: counter))
            pump(0.3)
            let base = state.adjustedContentInset.top
            let runs = counter.runs
            model.top = 40
            pump(0.3)
            #expect(state.adjustedContentInset.top == base + 30)
            #expect(counter.runs == runs, "a margin change re-runs no content body")
            state.setContentOffset(CGPoint(x: 0, y: 200), animated: false)
            pump(0.2)
            #expect(counter.runs == runs, "scrolling with margins re-runs no content body")
            unhost(w)
        }
    }

    @Test(arguments: OSPath.allCases) func aContainerRelativeFrameFollowsAResizeAndNeverReRunsTheContent(path: OSPath) {
        withOSPath(path) {
            let state = makeState(path)
            let counter = Counter(), box = FrameBox()
            let w = host(ZTronScrollView(state: state) {
                MarginCountedContent(counter: counter).ztronContainerRelativeFrame(.vertical).background(FrameProbe(box: box, key: "c"))
            })
            pump(0.3)
            let h = box.frames["c"]?.height
            let runs = counter.runs
            #expect(h == 200 - state.adjustedContentInset.top - state.adjustedContentInset.bottom)
            state.setContentOffset(CGPoint(x: 0, y: 50), animated: false)
            pump(0.2)
            #expect(counter.runs == runs)
            w.frame = CGRect(x: 0, y: 0, width: 200, height: 300)
            pump(0.5)
            #expect(box.frames["c"]?.height == 300 - state.adjustedContentInset.top - state.adjustedContentInset.bottom)
            #expect(counter.runs == runs, "only the modifier re-runs on a resize")
            unhost(w)
        }
    }
}

import SwiftUI
import Testing
import UIKit
@testable import ZTronScrollView

struct StickyCountedRow: View {
    let counter: Counter
    var body: some View {
        counter.runs += 1
        return Color.red.frame(height: 40)
    }
}

struct LODCounted: View {
    let counter: Counter
    let level: Int
    var body: some View {
        counter.runs += 1
        counter.values.append("\(level)")
        return Color.red.frame(width: 100, height: 100)
    }
}

/// M8-4 (design M8 §6): sticky / parallax items and the zoom level of detail.
@MainActor
@Suite(.serialized)
struct HelperChromeTests {
    // MARK: math

    @Test func stickyParallaxMath() {
        #expect(StickyParallaxMath.visibleMin(offset: 100, inset: 20, zoom: 2) == 60)
        #expect(StickyParallaxMath.sticky(visibleMin: 50, frameMin: 100, frameMax: 140, inset: 0, contentEnd: 1000) == 0)
        #expect(StickyParallaxMath.sticky(visibleMin: 300, frameMin: 100, frameMax: 140, inset: 8, contentEnd: 1000) == 208)
        #expect(StickyParallaxMath.sticky(visibleMin: 2000, frameMin: 100, frameMax: 140, inset: 0, contentEnd: 1000) == 860,
                "never past the content's end")
        #expect(StickyParallaxMath.stickyEnd(visibleMax: 500, frameMin: 900, frameMax: 940, inset: 0) == -440)
        #expect(StickyParallaxMath.stickyEnd(visibleMax: 1000, frameMin: 900, frameMax: 940, inset: 0) == 0)
        #expect(StickyParallaxMath.parallax(visibleMin: 300, frameMin: 100, rate: 0.5) == 100)
        #expect(StickyParallaxMath.parallax(visibleMin: 300, frameMin: 100, rate: 1) == 0)
        #expect(StickyParallaxMath.parallax(visibleMin: 300, frameMin: 100, rate: 0) == 200, "rate 0 stays fixed on screen")
    }

    @Test func lodLevelsWithHysteresis() {
        let s: [CGFloat] = [1, 2, 4]
        #expect(ZoomLODMath.level(zoom: 0.5, steps: s, current: nil) == 0)
        #expect(ZoomLODMath.level(zoom: 2, steps: s, current: nil) == 1)
        #expect(ZoomLODMath.level(zoom: 5, steps: s, current: nil) == 2)
        #expect(ZoomLODMath.level(zoom: 2.05, steps: s, current: 0) == 0, "up needs the 5 % margin")
        #expect(ZoomLODMath.level(zoom: 2.11, steps: s, current: 0) == 1)
        #expect(ZoomLODMath.level(zoom: 1.95, steps: s, current: 1) == 1, "down needs the 5 % margin")
        #expect(ZoomLODMath.level(zoom: 1.89, steps: s, current: 1) == 0)
        #expect(ZoomLODMath.level(zoom: 8, steps: s, current: 0) == 2)
        #expect(ZoomLODMath.level(zoom: 3, steps: [], current: nil) == 0)
    }

    // MARK: sticky beside a native pinned section header

    /// A native `LazyVStack` pinned header and our sticky item rest at the same global y after the same scroll.
    @Test(arguments: OSPath.allCases) func stickyPinsWhereANativePinnedHeaderPins(path: OSPath) {
        let box = FrameBox()
        let nw = host(ScrollView {
            LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) {
                Color.blue.frame(height: 100)
                Section { Color.green.frame(height: 2000) } header: { Color.red.frame(height: 40).background(FrameProbe(box: box, key: "n")) }
            }
        })
        pump(0.3)
        guard let sv = nw.rootViewController.flatMap({ firstScrollView(in: $0.view) }) else { Issue.record("no native sv"); return }
        var native: [CGFloat] = []
        for y in [0, 60, 300] as [CGFloat] {
            sv.setContentOffset(CGPoint(x: 0, y: y - sv.adjustedContentInset.top), animated: false)
            pump(0.2)
            native.append(box.frames["n"]?.minY ?? -1)
        }
        unhost(nw)
        withOSPath(path) {
            let state = makeState(path)
            let counter = Counter()
            let w = host(ZTronScrollView(state: state) {
                VStack(spacing: 0) {
                    Color.blue.frame(height: 100)
                    StickyCountedRow(counter: counter).background(FrameProbe(box: box, key: "o")).ztronScrollSticky()
                    Color.green.frame(height: 2000)
                }
            })
            pump(0.3)
            let runs = counter.runs
            var ours: [CGFloat] = []
            for y in [0, 60, 300] as [CGFloat] {
                state.setContentOffset(CGPoint(x: 0, y: y - state.adjustedContentInset.top), animated: false)
                pump(0.2)
                ours.append(box.frames["o"]?.minY ?? -1)
            }
            #expect(ours == native, "native \(native) · ours \(ours)")
            #expect(counter.runs == runs, "scrolling re-runs no item body")
            unhost(w)
        }
    }

    @Test(arguments: OSPath.allCases) func parallaxMovesAtItsRateAndOutsideAScrollViewNothingMoves(path: OSPath) {
        withOSPath(path) {
            let state = makeState(path)
            let box = FrameBox()
            let w = host(ZTronScrollView(state: state) {
                VStack(spacing: 0) {
                    Color.red.frame(height: 100).background(FrameProbe(box: box, key: "p")).ztronScrollParallax(0.5)
                    Color.green.frame(height: 2000)
                }
            })
            pump(0.3)
            let y0 = box.frames["p"]?.minY ?? -1
            state.setContentOffset(CGPoint(x: 0, y: 100 - state.adjustedContentInset.top), animated: false)
            pump(0.2)
            let drawn = box.frames["p"]?.minY ?? -1
            #expect(abs(drawn - (y0 - 50)) < 0.5, "half speed: 100 pt of scrolling moves it 50 (drawn \(drawn), start \(y0))")
            unhost(w)
        }
        let box = FrameBox()
        let w = host(VStack { Color.red.frame(height: 50).ztronScrollParallax(0).ztronScrollSticky().background(FrameProbe(box: box, key: "x")) })
        pump(0.2)
        #expect(box.frames["x"] != nil)
        unhost(w)
    }

    // MARK: LOD

    @Test(arguments: OSPath.allCases) func lodContentReEvaluatesOnALevelChangeOnly(path: OSPath) {
        withOSPath(path) {
            let state = makeState(path)
            let counter = Counter()
            let w = host(ZTronScrollView(state: state) {
                ZTronZoomLODReader(steps: [1, 2, 4]) { level, _ in LODCounted(counter: counter, level: level) }
                    .frame(width: 400, height: 400)
            }.zoomRange(min: .absolute(1), max: .absolute(8)))
            pump(0.3)
            let runs = counter.runs
            #expect(counter.values.last == "0")
            state.setZoomScale(1.5, animated: false)
            pump(0.2)
            state.setZoomScale(1.8, animated: false)
            pump(0.2)
            #expect(counter.runs == runs, "zooming within a level re-runs no content")
            state.setZoomScale(2.5, animated: false)
            pump(0.3)
            #expect(counter.values.last == "1")
            let afterUp = counter.runs
            state.setZoomScale(1.97, animated: false)
            pump(0.2)
            #expect(counter.runs == afterUp && counter.values.last == "1", "hysteresis keeps the level near the step")
            state.setContentOffset(CGPoint(x: 50, y: 50), animated: false)
            pump(0.2)
            #expect(counter.runs == afterUp, "scrolling re-runs no content")
            unhost(w)
        }
    }
}

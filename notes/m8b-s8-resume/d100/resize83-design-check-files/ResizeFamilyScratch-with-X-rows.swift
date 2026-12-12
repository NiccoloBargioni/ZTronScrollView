import SwiftUI
import Testing
import UIKit
import ZTronScrollPhysics
@testable import ZTronScrollView

// SCRATCH (d100-resize83-design): never committed.
@MainActor
@Suite(.serialized)
struct ResizeFamilyScratch {
    typealias F = HeaderFittingContentTests
    let f = F()

    @Test(arguments: OSPath.allCases, [SeamProbeTests.Change.simultaneous, .install, .installControl, .controlAnimated])
    func trace(path: OSPath, change: SeamProbeTests.Change) async {
        RZ83.on = true; RZ83.t0 = CACurrentMediaTime()
        defer { RZ83.on = false }
        await SeamProbeTests().aChangeInsideAnOpenResizeClampsNoFrameEarly(path: path, change: change)
    }

    enum Start: String, Sendable { case rest, mid, collapsed, scrolling, refreshing }
    enum Resize: String, Sendable { case none, width, inset }
    enum How: String, Sendable { case animatedWith, unanimatedWith, animatedAlone, unanimatedAlone, animatedLater, secondResize, backAgain, undoLater, refreshLater, tail, thenFinger }
    enum Chg: Sendable {
        case fs(ZTronHeaderFittingScroll), fit(ZTronHeaderFittingContent), behavior(ZTronHeaderScalingBehavior)
        case stretchContent(ZTronHeaderStretchContent), pull(ZTronHeaderPullBehavior), install, remove, swap, none
    }
    struct FC: Sendable {
        var name: String
        var start: Start = .collapsed
        var resize: Resize = .width
        var how: How = .animatedWith
        var change: Chg
        var fs: ZTronHeaderFittingScroll = .collapse
        var fit: ZTronHeaderFittingContent = .headerFollows
        var behavior: ZTronHeaderScalingBehavior = .preserve
        var rows = 3
        var collapse: ZTronHeaderCollapseBehavior = .compress
    }

    nonisolated static let cases: [FC] = {
        var c: [FC] = []
        // option changes inside an animated width resize, from collapsed
        for (n, ch, fs) in [("fs-collapse-to-bounce", Chg.fs(.bounce), ZTronHeaderFittingScroll.collapse),
                            ("fs-expanded-to-bounce", .fs(.bounce), .collapse(rest: .expanded)),
                            ("fs-nearest-to-anywhere", .fs(.collapse(rest: .anywhere)), .collapse),
                            ("fs-bounce-to-collapse", .fs(.collapse), .bounce)] {
            for st in [Start.rest, .mid, .collapsed] {
                if fs == .bounce && st != .rest { continue }
                for how in [How.animatedWith, .unanimatedWith, .animatedLater] {
                    c.append(FC(name: "\(n)/\(st)/\(how)", start: st, how: how, change: ch, fs: fs))
                }
            }
        }
        for how in [How.animatedWith, .unanimatedWith] {
            for st in [Start.rest, .collapsed] {
                c.append(FC(name: "fit-follows-to-top/\(st)/\(how)", start: st, how: how, change: .fit(.topAligned)))
                c.append(FC(name: "fit-top-to-follows/\(st)/\(how)", start: st, how: how, change: .fit(.headerFollows), fit: .topAligned))
                c.append(FC(name: "behavior-preserve-to-stretch/\(st)/\(how)", start: st, how: how, change: .behavior(.stretch)))
                c.append(FC(name: "behavior-stretch-to-preserve/\(st)/\(how)", start: st, how: how, change: .behavior(.preserve), behavior: .stretch))
                c.append(FC(name: "stretchContent-magnified-to-size/\(st)/\(how)", start: st, how: how, change: .stretchContent(.keepTextSize), behavior: .stretch))
                c.append(FC(name: "pull-opengap-to-follow/\(st)/\(how)", start: st, how: how, change: .pull(.followContent)))
            }
        }
        // install / remove / swap
        for how in [How.animatedWith, .unanimatedWith, .animatedAlone, .unanimatedAlone, .animatedLater] {
            let r: Resize = (how == .animatedAlone || how == .unanimatedAlone) ? .none : .width
            c.append(FC(name: "install/rest/\(how)", start: .rest, resize: r, how: how, change: .install))
            c.append(FC(name: "remove/rest/\(how)", start: .rest, resize: r, how: how, change: .remove))
            c.append(FC(name: "remove/collapsed/\(how)", start: .collapsed, resize: r, how: how, change: .remove))
            c.append(FC(name: "swap/rest/\(how)", start: .rest, resize: r, how: how, change: .swap))
            c.append(FC(name: "swap/collapsed/\(how)", start: .collapsed, resize: r, how: how, change: .swap))
        }
        // install / remove in bounce mode and with overflowing content
        for how in [How.animatedWith, .animatedAlone] {
            let r: Resize = how == .animatedAlone ? .none : .width
            c.append(FC(name: "bounce-install/rest/\(how)", start: .rest, resize: r, how: how, change: .install, fs: .bounce))
            c.append(FC(name: "bounce-remove/rest/\(how)", start: .rest, resize: r, how: how, change: .remove, fs: .bounce))
            c.append(FC(name: "long-install/rest/\(how)", start: .rest, resize: r, how: how, change: .install, rows: 12))
            c.append(FC(name: "long-remove/rest/\(how)", start: .rest, resize: r, how: how, change: .remove, rows: 12))
            c.append(FC(name: "topaligned-install/rest/\(how)", start: .rest, resize: r, how: how, change: .install, fit: .topAligned))
        }
        // the inset (safe-area) resize
        for how in [How.animatedWith, .animatedAlone] {
            c.append(FC(name: "inset-fs-collapse-to-bounce/collapsed/\(how)", start: .collapsed, resize: how == .animatedAlone ? .none : .inset, how: how, change: .fs(.bounce)))
            c.append(FC(name: "inset-install/rest/\(how)", start: .rest, resize: how == .animatedAlone ? .none : .inset, how: how, change: .install))
        }
        // other starts
        c.append(FC(name: "fs-collapse-to-bounce/scrolling/animatedLater", start: .scrolling, how: .animatedLater, change: .fs(.bounce), rows: 8))
        c.append(FC(name: "fs-collapse-to-bounce/refreshing/animatedWith", start: .refreshing, how: .animatedWith, change: .fs(.bounce)))
        c.append(FC(name: "install/refreshing/animatedWith", start: .refreshing, how: .animatedWith, change: .install))
        c.append(FC(name: "slideBehind-fs-collapse-to-bounce/collapsed/animatedWith", start: .collapsed, how: .animatedWith, change: .fs(.bounce), collapse: .slideBehind))
        c.append(FC(name: "slideBehind-install/rest/animatedWith", start: .rest, how: .animatedWith, change: .install, collapse: .slideBehind))
        // CHECK (d100-resize83-design-check): interleavings the design does not probe
        c.append(FC(name: "X-fs-secondResize/collapsed", start: .collapsed, how: .secondResize, change: .fs(.bounce)))
        c.append(FC(name: "X-fs-backAgain/collapsed", start: .collapsed, how: .backAgain, change: .fs(.bounce)))
        c.append(FC(name: "X-install-undoLater/rest", start: .rest, resize: .none, how: .undoLater, change: .install))
        c.append(FC(name: "X-install-undoLater-withResize/rest", start: .rest, how: .undoLater, change: .install))
        c.append(FC(name: "X-fs-refreshLater/collapsed", start: .collapsed, how: .refreshLater, change: .fs(.bounce)))
        c.append(FC(name: "X-fs-tail/collapsed", start: .collapsed, how: .tail, change: .fs(.bounce)))
        c.append(FC(name: "X-install-tail/rest", start: .rest, how: .tail, change: .install))
        c.append(FC(name: "X-install-secondResize/rest", start: .rest, how: .secondResize, change: .install))
        c.append(FC(name: "X-fs-thenFinger/collapsed", start: .collapsed, how: .thenFinger, change: .fs(.bounce)))
        c.append(FC(name: "X-fs-collapse-to-bounce/collapsed/animatedWith-long", start: .collapsed, how: .animatedWith, change: .fs(.bounce), rows: 12))
        // controls: the resize alone
        c.append(FC(name: "control-resize-only/collapsed", start: .collapsed, how: .animatedWith, change: .none))
        c.append(FC(name: "control-resize-only/rest", start: .rest, how: .animatedWith, change: .none))
        return c
    }()

    nonisolated static let names: [String] = cases.map(\.name)

    @Test(arguments: OSPath.allCases, ResizeFamilyScratch.names)
    func family(path: OSPath, name: String) async {
        guard let k = Self.cases.first(where: { $0.name == name }) else { return }
        var setup = F.Setup()
        setup.fittingScroll = k.fs
        setup.behavior = k.behavior
        setup.collapse = k.collapse
        let width = F.WidthBox(), inset = F.InsetBox()
        if k.resize == .width { setup.width = width }
        if k.resize == .inset { setup.inset = inset }
        let hold = k.start == .refreshing
        let r = f.host(path, k.fit, rows: k.rows, hold: hold, setup: setup)
        defer { r.sampler.stop(); unhost(r.window) }
        let s = r.state, tag = "\(path) \(k.name)"
        if k.change.isInstall { r.option.headerOn = false; pump(0.5) }
        switch k.start {
        case .rest: break
        case .collapsed: s.snapHeader(to: .collapsed, animated: false); pump(0.5)
        case .mid: s.snapHeader(to: .progress(0.5), animated: false); pump(0.5)
        case .scrolling:
            withAnimation(.easeInOut(duration: 1.2)) { s.scroll(to: CGPoint(x: 0, y: s.peek.presentationOffset.y + 120)) }
            pump(0.2)
        case .refreshing: s.beginRefreshing(); pump(0.8)
        }
        await f.drainMainQueue()
        let t0 = CACurrentMediaTime()
        r.sampler.tick(nil)
        func resize() {
            switch k.resize {
            case .width: width.narrow = true
            case .inset: inset.height = 200
            case .none: break
            }
        }
        func apply() {
            let o = r.option
            switch k.change {
            case let .fs(v): o.fittingScroll = v
            case let .fit(v): o.fitting = v
            case let .behavior(v): o.behavior = v
            case let .stretchContent(v): o.stretchContent = v
            case let .pull(v): o.pull = v
            case .install: o.headerOn = true
            case .remove: o.headerOn = false
            case .swap: o.headerMax = 160
            case .none: break
            }
        }
        let anim = Animation.easeInOut(duration: 0.8)
        switch k.how {
        case .animatedWith: withAnimation(anim) { resize(); apply() }
        case .unanimatedWith: withAnimation(anim) { resize() }; apply()
        case .animatedAlone: withAnimation(anim) { apply() }
        case .unanimatedAlone: apply()
        case .animatedLater: withAnimation(anim) { resize() }; pump(0.3); withAnimation(anim) { apply() }
        case .secondResize: withAnimation(anim) { resize(); apply() }; pump(0.3); withAnimation(anim) { width.narrow = false }
        case .backAgain:
            withAnimation(anim) { resize(); apply() }; pump(0.3)
            withAnimation(anim) { r.option.fittingScroll = k.fs }
        case .undoLater: withAnimation(anim) { resize(); apply() }; pump(0.15); withAnimation(anim) { r.option.headerOn = false }
        case .refreshLater: withAnimation(anim) { resize(); apply() }; pump(0.3); s.beginRefreshing()
        case .tail: withAnimation(anim) { resize() }; pump(0.7); withAnimation(anim) { apply() }
        case .thenFinger: withAnimation(anim) { resize(); apply() }; pump(0.3); s.scroll(to: CGPoint(x: 0, y: s.peek.presentationOffset.y))
        }
        pump(1.8)
        let xs = r.sampler.since(t0)
        let c = F.motion(f.contentTops(xs)), hd = F.motion(f.headerBottoms(xs))
        let sm = f.seams(xs)
        let cs = c.total > 1 && c.maxStepFraction >= 0.5 ? "STEP" : "ok", hs = hd.total > 1 && hd.maxStepFraction >= 0.5 ? "STEP" : "ok"
        let sk = (sm.min() ?? 0) < -1 || (sm.max() ?? 0) > 1 ? "SEAM" : "ok"
        print(String(format: "RZ83F %@: content %@ %.1f->%.1f frac %.2f | header %@ %.1f->%.1f frac %.2f | %@ %@ [%.1f..%.1f] | traj c %@ h %@",
                     tag, cs, c.start, c.end, c.maxStepFraction, hs, hd.start, hd.end, hd.maxStepFraction, "seam", sk, sm.min() ?? 0, sm.max() ?? 0,
                     f.contentTops(xs).prefix(12).map { String(format: "%.0f", $0.v) }.joined(separator: ","),
                     f.headerBottoms(xs).prefix(12).map { String(format: "%.0f", $0.v) }.joined(separator: ",")))
    }
}

extension ResizeFamilyScratch.Chg {
    var isInstall: Bool { if case .install = self { return true } else { return false } }
}

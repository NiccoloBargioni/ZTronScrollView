import SwiftUI
import Testing
import UIKit
@testable import ZTronScrollView

// Layout parity with SwiftUI's `ScrollView` on the running OS (D44 implicit stack, D45 sizing and small-content placement):
// the same content is hosted in a `ScrollView` and in a `ZTronScrollView` in the same rig, and the scroll view's size and
// every tagged view's frame relative to it must agree, on both OS paths. Relational on purpose: on an OS whose native layout
// differs (iOS 15/16 run on an older macOS), the same test checks parity there.

private final class Frames { var rects: [String: CGRect] = [:] }

private struct FrameTag: View {
    let key: String
    let frames: Frames
    var body: some View { GeometryReader { p -> Color in frames.rects[key] = p.frame(in: .global); return .clear } }
}

private extension View {
    func tagged(_ key: String, _ frames: Frames) -> some View { background(FrameTag(key: key, frames: frames)) }
}

/// Content kinds, built by one `@ViewBuilder` switch (no `AnyView`, which could make a list unary and hide the multi-view path).
private enum Kind { case single(CGFloat, CGFloat), flexible, empty, pair, forEach, texts, mixed }

private struct LayoutCase: CustomStringConvertible {
    let name: String
    let axes: Axis.Set
    let kind: Kind
    var description: String { name }
}

private struct CaseContent: View {
    let kind: Kind
    let f: Frames
    var body: some View {
        switch kind {
        case let .single(w, h):
            Color.red.frame(width: w, height: h).tagged("A", f)
        case .flexible:
            Color.red.tagged("A", f)
        case .empty:
            if f.rects["never"] != nil { Color.red }
        case .pair:
            Color.red.frame(width: 120, height: 300).tagged("A", f)
            Color.blue.frame(width: 80, height: 500).tagged("B", f)
        case .forEach:
            ForEach(0..<3) { i in Color.green.frame(width: 50, height: 40).tagged("F\(i)", f) }
        case .texts:
            Text("Hello").tagged("A", f)
            Text("World, a second line").tagged("B", f)
        case .mixed:
            Text("Title").tagged("A", f)
            Color.red.frame(width: 300, height: 60).tagged("B", f)
        }
    }
}

private let layoutCases: [LayoutCase] = [
    // single content: sizing on the axis that does not scroll, placement of content smaller than the viewport
    LayoutCase(name: "v.narrowTall", axes: .vertical, kind: .single(120, 300)),
    LayoutCase(name: "v.wide", axes: .vertical, kind: .single(600, 300)),
    LayoutCase(name: "v.narrowShort", axes: .vertical, kind: .single(120, 50)),
    LayoutCase(name: "v.flexible", axes: .vertical, kind: .flexible),
    LayoutCase(name: "h.shortCross", axes: .horizontal, kind: .single(300, 80)),
    LayoutCase(name: "h.tallCross", axes: .horizontal, kind: .single(300, 500)),
    LayoutCase(name: "h.narrow", axes: .horizontal, kind: .single(120, 80)),
    LayoutCase(name: "v.empty", axes: .vertical, kind: .empty),
    LayoutCase(name: "h.empty", axes: .horizontal, kind: .empty),
    LayoutCase(name: "vh.small", axes: [.horizontal, .vertical], kind: .single(120, 50)),
    LayoutCase(name: "vh.narrowTall", axes: [.horizontal, .vertical], kind: .single(120, 900)),
    LayoutCase(name: "vh.wideShort", axes: [.horizontal, .vertical], kind: .single(600, 50)),
    // several views: the implicit stack
    LayoutCase(name: "pair.v", axes: .vertical, kind: .pair),
    LayoutCase(name: "pair.h", axes: .horizontal, kind: .pair),
    LayoutCase(name: "pair.vh", axes: [.horizontal, .vertical], kind: .pair),
    LayoutCase(name: "forEach.v", axes: .vertical, kind: .forEach),
    LayoutCase(name: "texts.v", axes: .vertical, kind: .texts),
    LayoutCase(name: "mixed.h", axes: .horizontal, kind: .mixed),
]

@MainActor
private func hosted(_ view: some View, inStack: Bool) -> UIWindow {
    let w = inStack ? host(VStack(spacing: 0) { view; Color.gray }) : host(view)
    pump(0.1)
    return w
}

private func close(_ a: CGFloat, _ b: CGFloat) -> Bool { abs(a - b) <= 0.5 }

@MainActor
@Suite(.serialized)
struct ScrollLayoutParityTests {
    @Test(arguments: OSPath.allCases) func layoutMatchesSwiftUIScrollView(path: OSPath) {
        for c in layoutCases {
            for inStack in [false, true] {
                let native = Frames(), ztron = Frames()
                let wn = hosted(ScrollView(c.axes) { CaseContent(kind: c.kind, f: native) }.tagged("view", native), inStack: inStack)
                let s = makeState(path)
                let wz = withOSPath(path) {
                    hosted(ZTronScrollView(c.axes, state: s) { CaseContent(kind: c.kind, f: ztron) }.tagged("view", ztron), inStack: inStack)
                }
                pump(0.1)
                let label = "\(c.name) stack=\(inStack) \(path)"
                guard let nv = native.rects["view"], let zv = ztron.rects["view"] else {
                    Issue.record("\(label): no scroll view frame"); continue
                }
                #expect(close(nv.width, zv.width) && close(nv.height, zv.height), "\(label): size native \(nv.size) ztron \(zv.size)")
                for key in native.rects.keys.sorted() where key != "view" {
                    guard let n = native.rects[key], let z = ztron.rects[key] else {
                        Issue.record("\(label): \(key) missing in ZTron"); continue
                    }
                    let nOrigin = CGPoint(x: n.minX - nv.minX, y: n.minY - nv.minY)
                    let zOrigin = CGPoint(x: z.minX - zv.minX, y: z.minY - zv.minY)
                    #expect(close(nOrigin.x, zOrigin.x) && close(nOrigin.y, zOrigin.y) && close(n.width, z.width)
                            && close(n.height, z.height),
                            "\(label): \(key) native \(nOrigin) \(n.size) ztron \(zOrigin) \(z.size)")
                }
                #expect(Set(native.rects.keys) == Set(ztron.rects.keys), "\(label): tags \(native.rects.keys) vs \(ztron.rects.keys)")
                _ = (wn, wz)
            }
        }
    }
}

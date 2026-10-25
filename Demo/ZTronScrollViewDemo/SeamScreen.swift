import SwiftUI
import UIKit
import ZTronScrollView

// TEMPORARY seam-mechanics probe screen (probe branch only). `-ZTronScreen seam -ZTronHeaderSize aspect|fixed|fit
// -ZTronSeamMode <mode> -SeamTag <tag>`: a full-screen vertical ZTronScrollView with a scaling header (top0 = the safe-area
// top), a 1.2 s app-driven width change ("Resize"), cell leaves that record the transaction of the library's measurement
// callbacks, and a display-link recorder; "Dump" writes the event log to Documents/seam-<tag>.tsv.

#if DEBUG
struct SeamScreen: View {
    @State private var state = ZTronScrollState()
    @State private var narrow = false
    @State private var bar = false
    @State private var dumped = "none"
    private let forced = ProcessInfo.processInfo.arguments.contains("-ZTronForceAllFallbacks")

    private var size: ZTronHeaderSize {
        switch HeaderDemo.argument("-ZTronHeaderSize", "aspect") {
        case "fixed": return .fixed(min: 0, max: 200)
        case "fit": return .fit()
        default: return .aspectRatio(3)
        }
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            ZTronScrollView(.vertical, state: state) {
                VStack(spacing: 0) { ForEach(0..<40, id: \.self) { SeamRow(index: $0) } }
            }
            .withScalingHeader(size: size, scalingBehavior: .preserve) { _ in SeamHeader() }
            .padding(.trailing, narrow ? 150 : 0)
            .safeAreaInset(edge: .top, spacing: 0) {
                if bar { Color.blue.frame(height: 60).transition(.move(edge: .top)) }
            }
            HStack(spacing: 10) {
                Button("Mark") { SeamRecorder.mark("tap") }.accessibilityIdentifier("seam.mark")
                Button("Resize") {
                    SeamRecorder.mark(narrow ? "resize-wide" : "resize-narrow")
                    SeamRecorder.run(for: 2.5)
                    withAnimation(.easeInOut(duration: 1.2)) {
                        narrow.toggle()
                        ZTronSeamProbe.ctl.write(ZTronSeamProbe.ctl.peek + 1)
                    }
                }.accessibilityIdentifier("seam.resize")
                Button("Inset") {
                    SeamRecorder.mark(bar ? "inset-off" : "inset-on")
                    SeamRecorder.run(for: 2.5)
                    withAnimation(.easeInOut(duration: 1.2)) {
                        bar.toggle()
                        ZTronSeamProbe.ctl.write(ZTronSeamProbe.ctl.peek + 1)
                    }
                }.accessibilityIdentifier("seam.inset")
                Button("Dump") { dumped = SeamRecorder.dump() }.accessibilityIdentifier("seam.dump")
                Text(dumped).font(.caption2).accessibilityIdentifier("seam.done")
            }
            .padding(6)
            .background(Color.white.opacity(0.85))
            SeamLeaves(forced: forced).frame(width: 1, height: 1).allowsHitTesting(false)
        }
        .onAppear { SeamRecorder.install() }
    }
}

struct SeamHeader: View {
    var body: some View {
        // `.fit` measures W / 3 (the same as `.aspectRatio(3)`).
        Rectangle().fill(Color(red: 1, green: 0, blue: 1))
            .aspectRatio(3, contentMode: .fit)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct SeamRow: View {
    let index: Int
    var body: some View {
        Rectangle().fill(index == 0 ? Color(red: 0, green: 1, blue: 0) : (index % 2 == 0 ? Color(white: 0.85) : Color(white: 0.65)))
            .frame(maxWidth: .infinity, minHeight: 50, maxHeight: 50)
    }
}

/// Q1: one leaf per measurement callback; each is invalidated ONLY by its cell (written in the callback's transaction).
struct SeamLeaves: View {
    let forced: Bool
    var body: some View {
        ZStack {
            if forced {
                SeamCellLeafOO(tag: "vp", cell: ZTronSeamProbe.vp.oo)
                SeamCellLeafOO(tag: "cs", cell: ZTronSeamProbe.cs.oo)
                SeamCellLeafOO(tag: "fit", cell: ZTronSeamProbe.fit.oo)
                SeamCellLeafOO(tag: "ctl", cell: ZTronSeamProbe.ctl.oo)
            } else {
                SeamCellLeafObs(tag: "vp", cell: ZTronSeamProbe.vp)
                SeamCellLeafObs(tag: "cs", cell: ZTronSeamProbe.cs)
                SeamCellLeafObs(tag: "fit", cell: ZTronSeamProbe.fit)
                SeamCellLeafObs(tag: "ctl", cell: ZTronSeamProbe.ctl)
            }
        }
    }
}

struct SeamCellLeafObs: View {
    let tag: String
    let cell: ZTronSeamCell<Double>
    var body: some View {
        let v: Double
        if #available(iOS 17, *) { v = cell.obs.value } else { v = cell.peek }
        ZTronSeamProbe.log("b.\(tag)", String(format: "v=%.4f", v))
        return Color.clear.frame(width: 1, height: 1)
            .modifier(SeamAnimProbe(tag: tag, animatableData: v))
            .transaction { t in ZTronSeamProbe.log("tx.\(tag)", ZTronSeamProbe.describe(t)) }
    }
}

struct SeamCellLeafOO: View {
    let tag: String
    @ObservedObject var cell: ZTronSeamOOCell<Double>
    var body: some View {
        let v = cell.value
        ZTronSeamProbe.log("b.\(tag)", String(format: "v=%.4f", v))
        return Color.clear.frame(width: 1, height: 1)
            .modifier(SeamAnimProbe(tag: tag, animatableData: v))
            .transaction { t in ZTronSeamProbe.log("tx.\(tag)", ZTronSeamProbe.describe(t)) }
    }
}

/// Interpolated (frame by frame) iff the cell write was animated.
nonisolated struct SeamAnimProbe: ViewModifier, Animatable {
    let tag: String
    var animatableData: Double
    @MainActor func body(content: Content) -> some View {
        ZTronSeamProbe.log("a.\(tag)", String(format: "v=%.4f", animatableData))
        // A body returning bare `content` is never evaluated (memory note): give it an output.
        return content.background(Color.clear.frame(width: 0, height: 0))
    }
}

@MainActor
final class SeamTicker: NSObject {
    static let shared = SeamTicker()
    var link: CADisplayLink?
    var stopAt: CFTimeInterval = 0
    @objc func tick(_ l: CADisplayLink) {
        ZTronSeamProbe.log("dl", String(format: "ts=%.6f tts=%.6f ca=%.6f", l.timestamp, l.targetTimestamp, CACurrentMediaTime()))
        if CACurrentMediaTime() > stopAt {
            l.invalidate()
            link = nil
        }
    }
}

@MainActor
enum SeamRecorder {
    private static var installed = false

    static func install() {
        guard !installed else { return }
        installed = true
        ZTronSeamProbe.onViewport = { SeamRecorder.run(for: 2.0) }
        let obs = CFRunLoopObserverCreateWithHandler(nil, CFRunLoopActivity.beforeWaiting.rawValue, true, CFIndex.max) { _, _ in
            ZTronSeamProbe.log("rl")
        }
        CFRunLoopAddObserver(CFRunLoopGetMain(), obs, .commonModes)
        ZTronSeamProbe.log("install", String(format: "ca=%.6f up=%.6f", CACurrentMediaTime(), ZTronSeamProbe.now()))
    }

    static func run(for seconds: Double) {
        let t = SeamTicker.shared
        t.stopAt = max(t.stopAt, CACurrentMediaTime() + seconds)
        guard t.link == nil else { return }
        let l = CADisplayLink(target: t, selector: #selector(SeamTicker.tick(_:)))
        l.add(to: .main, forMode: .common)
        t.link = l
    }

    static func mark(_ name: String) {
        ZTronSeamProbe.log("mark", name)
    }

    static func dump() -> String {
        let lines = ZTronSeamProbe.drain()
        let a = ProcessInfo.processInfo.arguments
        var tag = "untagged"
        if let i = a.firstIndex(of: "-SeamTag"), i + 1 < a.count { tag = a[i + 1] }
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let url = dir.appendingPathComponent("seam-\(tag).tsv")
        let text = lines.joined(separator: "\n") + "\n"
        do { try text.write(to: url, atomically: true, encoding: .utf8) } catch { return "error \(error)" }
        return "n=\(lines.count)"
    }
}
#else
struct SeamScreen: View {
    var body: some View { Text("DEBUG only") }
}
#endif

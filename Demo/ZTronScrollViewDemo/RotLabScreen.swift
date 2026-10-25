import SwiftUI

// Spike C (M8b-3 R5): the rotation lab (`-ZTronScreen seamlab -ZTronSeamLab rot`). Which SwiftUI constructs does Core
// Animation interpolate in a SYSTEM rotation (inherited from UIKit's rotation animation) and which land at once?
// No library view: pure SwiftUI probes drawn in pure green on a dark grey window, classified per frame by
// scripts/seam/rotlab.py. Every probe sits in a fixed 12 x 56 pt slot (fixed padding from the window's top-leading
// corner, so the slot's own layer never moves relative to the window) and changes ONE construct between portrait (v =
// false: a 20 pt bar at the slot's top) and landscape (v = true: the bar 56 pt long, or moved down by 36 pt).
// Four white reference squares of distinct sizes (6, 9, 12, 15 pt) at fixed window points give the window's rotation
// and translation per frame. Rows = where the change is made:
//   row 0 (a)  in the layout pass of the new size (the GeometryReader closure's `size`)
//   row 1 (bK) in the geometry callback (onGeometryChange; preference with -RotLabPref) under
//              withTransaction(\.disablesAnimations, true)  (17+; the library's `unanimated` on 17+)
//   row 2 (bR) the same under withTransaction(Transaction(disablesAnimations: true))  (the 15-16 / forced `unanimated`)
//   row 3 (c)  the same with a plain write (the ambient transaction)
// Columns 0-9 = constructs (see `RotProbe.construct`); 10-11 = per-row extras (see `RotLabRow`).

enum RotLab {
    static let green = Color(red: 0, green: 1, blue: 0)
    static let window = Color(red: 0.25, green: 0.25, blue: 0.25)
    static let x0: CGFloat = 172, pitch: CGFloat = 18, width: CGFloat = 12
    static let y0: CGFloat = 100, rowPitch: CGFloat = 62, base: CGFloat = 20, delta: CGFloat = 36
    static var slot: CGFloat { base + delta }
    static let refs: [(x: CGFloat, y: CGFloat, s: CGFloat)] = [(158, 90, 6), (380, 88, 9), (156, 348, 12), (376, 346, 15)]
    /// `-RotLabSet 2`: scrolled content (two bars in a clipped slot moved by a transform), culling, double writes.
    static var set: Int { Int(HeaderDemo.argument("-RotLabSet", "1")) ?? 1 }
    static var usesPreference: Bool { ProcessInfo.processInfo.arguments.contains("-RotLabPref") }
    static func x(_ col: Int) -> CGFloat { x0 + CGFloat(col) * pitch }
    static func y(_ row: Int) -> CGFloat { y0 + CGFloat(row) * rowPitch }
}

@MainActor
final class RotModel: ObservableObject {
    @Published var land = false
}

/// The four written models and the geometry callback's writes.
@MainActor
final class RotModels: ObservableObject {
    let k = RotModel(), r = RotModel(), c = RotModel(), d = RotModel()
    /// Set 2 row 3: values written twice (in the callback, then in a run-loop block).
    let e = RotModel2()

    func apply(_ size: CGSize) {
        guard size.width > 0, size.height > 0 else { return }
        let land = size.width > size.height
        if #available(iOS 17, *) {
            withTransaction(\.disablesAnimations, true) { k.land = land }
        } else {
            var t = Transaction(); t.disablesAnimations = true
            withTransaction(t) { k.land = land }
        }
        var t = Transaction(); t.disablesAnimations = true
        withTransaction(t) { r.land = land }
        c.land = land
        // Set 2 double writes: in the callback an intermediate (t5) / the final (t6y) value, then in the run-loop block
        // the final (t5) / a 0.01 pt x nudge of the same transform (t6x).
        let e = self.e
        if #available(iOS 17, *) {
            withTransaction(\.disablesAnimations, true) { e.t5 = land ? -14 : -14; e.t6y = land ? -28 : 0 }
        } else {
            withTransaction(t) { e.t5 = land ? -14 : -14; e.t6y = land ? -28 : 0 }
        }
        // The `.fit` report's path (HeaderNaturalReporter): the next run-loop turn.
        let d = self.d
        RunLoop.main.perform(inModes: [.common]) {
            MainActor.assumeIsolated {
                d.land = land
                e.t5 = land ? -28 : 0
                e.t6x = land ? 0.01 : 0
            }
        }
        print("ROTLAB apply \(size) land=\(land)")
    }
}

@MainActor
final class RotModel2: ObservableObject {
    @Published var t5: CGFloat = 0
    @Published var t6y: CGFloat = 0
    @Published var t6x: CGFloat = 0
}

struct RotLabSizeKey: PreferenceKey {
    static let defaultValue: CGSize = .zero
    static func reduce(value: inout CGSize, nextValue: () -> CGSize) {
        let n = nextValue()
        if n != .zero { value = n }
    }
}

struct RotLabScreen: View {
    @StateObject private var models = RotModels()

    var body: some View {
        GeometryReader { g in
            let land = g.size.width > g.size.height
            ZStack(alignment: .topLeading) {
                RotLab.window
                ForEach(0..<4, id: \.self) { i in
                    let r = RotLab.refs[i]
                    Color.white.frame(width: r.s, height: r.s).padding(.leading, r.x).padding(.top, r.y)
                }
                if RotLab.set == 3 {
                    RotLab3Crisp()
                } else if RotLab.set == 2 {
                    RotLab2Row(row: 0, v: land)
                    RotLab2ObservedRow(row: 1, model: models.k)
                    RotLab2ObservedRow(row: 2, model: models.c)
                    RotLab2DoubleRow(model: models.e)
                } else {
                    RotLabRow(row: 0, v: land, d: false)
                    RotLabObservedRow(row: 1, model: models.k, d: models.d)
                    RotLabObservedRow(row: 2, model: models.r, d: models.d)
                    RotLabObservedRow(row: 3, model: models.c, d: models.d)
                    // Row 0 extras that need the whole window: a custom Layout placing the bar from the root proposal
                    // (16+), and a size-dependent GeometryEffect on a window-sized view (the ContentTransform pattern).
                    if #available(iOS 16, *) {
                        RotRootLayout(col: 10, row: 0) { RotLab.green }
                    }
                    ZStack(alignment: .topLeading) {
                        Color.clear
                        RotLab.green.frame(width: RotLab.width, height: RotLab.base)
                            .padding(.leading, RotLab.x(11)).padding(.top, RotLab.y(0))
                    }
                    .modifier(RotSizeShift())
                }
                // SeamLabUITests waits for this element before it rotates.
                Button {} label: { Color.black.frame(width: 10, height: 10) }
                    .accessibilityIdentifier("seam.width")
                    .padding(.leading, 20).padding(.top, 30)
            }
            .frame(width: g.size.width, height: g.size.height, alignment: .topLeading)
        }
        .modifier(RotLabObserver(models: models))
        .ignoresSafeArea()
        .statusBarHidden(true)
    }
}

/// The geometry callback, as the library's ViewportObserver: onGeometryChange (16+) or a GeometryReader preference.
struct RotLabObserver: ViewModifier {
    let models: RotModels

    @ViewBuilder
    func body(content: Content) -> some View {
        if !RotLab.usesPreference, #available(iOS 16, *) {
            content.onGeometryChange(for: CGSize.self, of: { $0.size }, action: { models.apply($0) })
        } else {
            content
                .background(GeometryReader { Color.clear.preference(key: RotLabSizeKey.self, value: $0.size) })
                .onPreferenceChange(RotLabSizeKey.self) { s in MainActor.assumeIsolated { models.apply(s) } }
        }
    }
}

struct RotLabObservedRow: View {
    let row: Int
    @ObservedObject var model: RotModel
    @ObservedObject var d: RotModel

    var body: some View {
        RotLabRow(row: row, v: model.land, d: d.land)
    }
}

/// One row: columns 0-9 the constructs, 10-11 the row's extras.
struct RotLabRow: View {
    let row: Int
    let v: Bool
    /// The next-turn value (row 3 extras).
    let d: Bool

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(0..<10, id: \.self) { col in
                RotProbe.slot(RotProbe.construct(col, v: v), col: col, row: row)
            }
            switch row {
            case 1:
                // Explicitly unanimated at the view, and geometry-isolated (17+).
                RotProbe.slot(RotProbe.construct(0, v: v).transaction { $0.disablesAnimations = true; $0.animation = nil },
                              col: 10, row: row)
                if #available(iOS 17, *) {
                    RotProbe.slot(RotProbe.construct(0, v: v).geometryGroup(), col: 11, row: row)
                }
            case 2:
                // A new identity per value, and a flattened layer.
                RotProbe.slot(RotProbe.construct(0, v: v).id(v), col: 10, row: row)
                RotProbe.slot(RotProbe.construct(0, v: v).drawingGroup(), col: 11, row: row)
            case 3:
                // The next run-loop turn (the `.fit` report's path): frame height and offset.
                RotProbe.slot(RotProbe.construct(0, v: d), col: 10, row: row)
                RotProbe.slot(RotProbe.construct(3, v: d), col: 11, row: row)
            default:
                EmptyView()
            }
        }
    }
}

enum RotProbe {
    /// The slot: a fixed 12 x 56 frame at a fixed window point (top-leading), never moving relative to the window.
    static func slot<V: View>(_ v: V, col: Int, row: Int) -> some View {
        v.frame(width: RotLab.width, height: RotLab.slot, alignment: .top)
            .padding(.leading, RotLab.x(col))
            .padding(.top, RotLab.y(row))
    }

    @ViewBuilder
    static func construct(_ col: Int, v: Bool) -> some View {
        let w = RotLab.width, b = RotLab.base, dl = RotLab.delta
        let h = v ? b + dl : b
        let g = RotLab.green
        switch col {
        case 0: g.frame(width: w, height: h)                                                         // frame size
        case 1: VStack(spacing: 0) { Color.clear.frame(width: w, height: v ? dl : 0); g.frame(width: w, height: b) }   // sibling-driven position
        case 2: g.frame(width: w, height: b).padding(.top, v ? dl : 0)                               // padding
        case 3: g.frame(width: w, height: b).offset(y: v ? dl : 0)                                   // offset
        case 4: g.frame(width: w, height: b).modifier(RotShift(dy: v ? dl : 0))                      // GeometryEffect
        case 5: g.frame(width: w, height: b).scaleEffect(x: 1, y: v ? (b + dl) / b : 1, anchor: .top)   // scaleEffect
        case 6: g.frame(width: w, height: b + dl).frame(width: w, height: h, alignment: .top).clipShape(Rectangle())   // clip, rect-driven
        case 7: g.frame(width: w, height: b + dl).clipShape(RotTopBar(h: h))                         // clip, animatable data
        case 8: g.frame(width: w, height: b + dl).mask(alignment: .top) { Color.black.frame(width: w, height: h) }   // mask
        default: Color.clear.frame(width: w, height: h).overlay(alignment: .bottom) { g.frame(width: w, height: b) }   // overlay alignment
        }
    }
}

struct RotShift: GeometryEffect {
    var dy: CGFloat
    var animatableData: CGFloat {
        get { dy }
        set { dy = newValue }
    }
    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: 0, y: dy))
    }
}

/// A window-sized view's effect reading its own (window) size: the content transform's pattern.
struct RotSizeShift: GeometryEffect {
    var animatableData: CGFloat {
        get { 0 }
        set { _ = newValue }
    }
    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: 0, y: size.width > size.height ? RotLab.delta : 0))
    }
}

struct RotTopBar: Shape {
    var h: CGFloat
    var animatableData: CGFloat {
        get { h }
        set { h = newValue }
    }
    func path(in rect: CGRect) -> Path {
        Path(CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: min(h, rect.height)))
    }
}

/// Places its one subview from the ROOT proposal: a bar at (col, row) whose height is a pure layout consequence of the
/// window's aspect.
@available(iOS 16, *)
struct RotRootLayout: Layout {
    let col: Int
    let row: Int

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        proposal.replacingUnspecifiedDimensions()
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let land = bounds.width > bounds.height
        let h = land ? RotLab.slot : RotLab.base
        for s in subviews {
            s.place(at: CGPoint(x: bounds.minX + RotLab.x(col), y: bounds.minY + RotLab.y(row)), anchor: .topLeading,
                    proposal: ProposedViewSize(width: RotLab.width, height: h))
        }
    }
}

// MARK: Set 2: scrolled content in a clipped slot

/// Content of a set-2 probe: bar A at 30-40 and bar B at 64-74 (10 pt green bars) in a 274 pt column; moved up by 28 pt in
/// landscape, so in the 56 pt slot A is visible in both orientations (30 -> 2) and B only in landscape (64 -> 36).
/// `drawn` fills the gaps with dark grey rows instead of clear space.
struct RotBars: View {
    var drawn = false
    var near = false

    var body: some View {
        let gap = drawn ? Color(white: 0.1) : Color.clear
        VStack(spacing: 0) {
            gap.frame(width: RotLab.width, height: 30)
            RotLab.green.frame(width: RotLab.width, height: 10)
            gap.frame(width: RotLab.width, height: near ? 4 : 24)
            RotLab.green.frame(width: RotLab.width, height: 10)
            gap.frame(width: RotLab.width, height: 200)
        }
    }
}

enum RotProbe2 {
    static let shift: CGFloat = -28

    /// Columns: 0 plain (GeometryEffect + clip), 1 compositingGroup, 2 geometryGroup (17+), 3 drawingGroup, 4 no clip
    /// (bars 30 / 44: both always inside the slot), 5 offset instead of the effect, 6 drawn grey gaps, 7 the content
    /// placed by a custom Layout proposing a nil height (ScrollContentLayout), 8 the 15-16 host (clear + topLeading
    /// overlay + fixedSize), 9 the effect on a clipped container of the content (ZTron: clip outside the effect).
    @ViewBuilder
    static func construct(_ col: Int, ty: CGFloat) -> some View {
        switch col {
        case 1: RotBars().compositingGroup().modifier(RotShift(dy: ty)).frame(width: RotLab.width, height: RotLab.slot, alignment: .top).clipped()
        case 2:
            if #available(iOS 17, *) {
                RotBars().geometryGroup().modifier(RotShift(dy: ty)).frame(width: RotLab.width, height: RotLab.slot, alignment: .top).clipped()
            }
        case 3: RotBars().drawingGroup().modifier(RotShift(dy: ty)).frame(width: RotLab.width, height: RotLab.slot, alignment: .top).clipped()
        case 4: RotBars(near: true).modifier(RotShift(dy: ty)).frame(width: RotLab.width, height: RotLab.slot, alignment: .top)
        case 5: RotBars().offset(y: ty).frame(width: RotLab.width, height: RotLab.slot, alignment: .top).clipped()
        case 6: RotBars(drawn: true).modifier(RotShift(dy: ty)).frame(width: RotLab.width, height: RotLab.slot, alignment: .top).clipped()
        case 7:
            if #available(iOS 16, *) {
                RotNilHeightLayout { RotBars() }.modifier(RotShift(dy: ty)).frame(width: RotLab.width, height: RotLab.slot).clipped()
            }
        case 8:
            Color.clear.overlay(alignment: .topLeading) { RotBars().fixedSize(horizontal: false, vertical: true) }
                .modifier(RotShift(dy: ty)).frame(width: RotLab.width, height: RotLab.slot).clipped()
        case 9:
            ZStack(alignment: .topLeading) { RotBars().modifier(RotShift(dy: ty)) }
                .frame(width: RotLab.width, height: RotLab.slot, alignment: .topLeading).clipped()
        default: RotBars().modifier(RotShift(dy: ty)).frame(width: RotLab.width, height: RotLab.slot, alignment: .top).clipped()
        }
    }
}

/// Proposes a nil height to its subview and fills the proposal itself (the library's ScrollContentLayout).
@available(iOS 16, *)
struct RotNilHeightLayout: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        CGSize(width: proposal.width ?? 0, height: proposal.height ?? 0)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for s in subviews { s.place(at: bounds.origin, anchor: .topLeading, proposal: ProposedViewSize(width: bounds.width, height: nil)) }
    }
}

struct RotLab2Row: View {
    let row: Int
    let v: Bool

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(0..<10, id: \.self) { col in
                RotProbe.slot(RotProbe2.construct(col, ty: v ? RotProbe2.shift : 0), col: col, row: row)
            }
        }
    }
}

struct RotLab2ObservedRow: View {
    let row: Int
    @ObservedObject var model: RotModel

    var body: some View { RotLab2Row(row: row, v: model.land) }
}

/// Row 3: col 0 = an intermediate value in the callback and the final one in a run-loop block (t5); col 1 = the final
/// value in the callback and a 0.01 pt x nudge of the same transform in the run-loop block (t6).
struct RotLab2DoubleRow: View {
    @ObservedObject var model: RotModel2

    var body: some View {
        ZStack(alignment: .topLeading) {
            RotProbe.slot(RotBars().modifier(RotShift2(dx: 0, dy: model.t5))
                .frame(width: RotLab.width, height: RotLab.slot, alignment: .top).clipped(), col: 0, row: 3)
            RotProbe.slot(RotBars().modifier(RotShift2(dx: model.t6x, dy: model.t6y))
                .frame(width: RotLab.width, height: RotLab.slot, alignment: .top).clipped(), col: 1, row: 3)
        }
    }
}

struct RotShift2: GeometryEffect {
    var dx: CGFloat
    var dy: CGFloat
    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(dx, dy) }
        set { dx = newValue.first; dy = newValue.second }
    }
    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: dx, y: dy))
    }
}

// MARK: Set 3: text crispness under a scale transform (pushed down vs. a layer group)

/// Static: "Ag" at 9 pt scaled x4 by a GeometryEffect (1) on the text directly, (2) over a geometryGroup (17+), (3) over a
/// compositingGroup, (4) over a drawingGroup; (5) the reference: 36 pt unscaled. Black on white, one per column.
struct RotLab3Crisp: View {
    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.white
            ForEach(0..<5, id: \.self) { i in
                cell(i).padding(.leading, 20 + CGFloat(i) * 76).padding(.top, 200)
            }
        }
    }

    @ViewBuilder
    private func cell(_ i: Int) -> some View {
        let t = Text("Ag").font(.system(size: 9)).foregroundColor(.black).fixedSize()
        switch i {
        case 0: t.modifier(RotScale(s: 4))
        case 1:
            if #available(iOS 17, *) { t.geometryGroup().modifier(RotScale(s: 4)) }
        case 2: t.compositingGroup().modifier(RotScale(s: 4))
        case 3: t.drawingGroup().modifier(RotScale(s: 4))
        default: Text("Ag").font(.system(size: 36)).foregroundColor(.black).fixedSize()
        }
    }
}

struct RotScale: GeometryEffect {
    var s: CGFloat
    var animatableData: CGFloat {
        get { s }
        set { s = newValue }
    }
    func effectValue(size: CGSize) -> ProjectionTransform { ProjectionTransform(CGAffineTransform(scaleX: s, y: s)) }
}

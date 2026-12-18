import SwiftUI
import ZTronScrollView
#if canImport(UIKit)
import UIKit
#endif

/// The values of the UIKit-backed controls of `UIKitControlsScreen`; the readout outside the scroll view prints them, so a
/// UI test reads one `Text` instead of each control's own accessibility value (which differs per OS and per control).
final class UIKitControlsModel: ObservableObject {
    /// Fixed so a calendar popover opens on the same month on every run: 15 March 2026, noon, local time.
    static let start = Calendar.current.date(from: DateComponents(year: 2026, month: 3, day: 15, hour: 12)) ?? Date(timeIntervalSince1970: 0)
    private static let dayFormat: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    @Published var steps = 0
    @Published var segment = 0
    @Published var compactDate = UIKitControlsModel.start
    @Published var wheelDate = UIKitControlsModel.start
    @Published var choice = "none"
    @Published var color = Color.red
    /// How many times the colour binding was set (the colour picker reports each selection while it is open).
    @Published var colorChanges = 0
    /// `-ZTronControlsWheels` (PICKER-s1): the `Picker(.wheel)` row and the slider of the wheels content.
    @Published var pick = 0
    @Published var slider = 0.0
    /// Open item 129 (D118): the wheels slider's `onEditingChanged` begins (true) and ends (false) since launch.
    @Published var sliderBegins = 0
    @Published var sliderEnds = 0
    /// Item 47 (the control claim): the switch row of the wheels content.
    @Published var flag = false
    /// `-ZTronControlsAncestorDrag`: an app `.simultaneousGesture` drag above the page saw a change (anc) / an end (ancEnd).
    @Published var anc = 0
    @Published var ancEnd = 0

    var readout: String {
        "stepper=\(steps) segment=\(segment) compact=\(Self.dayFormat.string(from: compactDate)) "
            + "wheel=\(Self.dayFormat.string(from: wheelDate)) menu=\(choice) colorChanges=\(colorChanges) color=\(colorHex) "
            + "pick=\(pick) slider=\(Int((slider * 100).rounded())) edits=\(sliderBegins).\(sliderEnds) toggle=\(flag ? 1 : 0) "
            + "anc=\(anc) ancEnd=\(ancEnd)"
    }

    private var colorHex: String {
        #if canImport(UIKit)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(color).getRed(&r, green: &g, blue: &b, alpha: &a)
        return String(format: "%02X%02X%02X", Int((r * 255).rounded()), Int((g * 255).rounded()), Int((b * 255).rounded()))
        #else
        return "-"
        #endif
    }
}

/// Touch-based UIKit controls behind SwiftUI (DBG-s4): Stepper, `Picker(.segmented)`, `DatePicker` (compact and wheel), `Menu`,
/// `ColorPicker`, all inside the scroll view. Every control has an identifier `ctl.<name>`.
struct UIKitControlsContent: View {
    @ObservedObject var model: UIKitControlsModel

    var body: some View {
        VStack(spacing: 14) {
            Stepper("Steps", value: $model.steps, in: 0...200).accessibilityIdentifier("ctl.stepper")
            Picker("Segment", selection: $model.segment) {
                Text("One").tag(0)
                Text("Two").tag(1)
                Text("Three").tag(2)
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("ctl.segmented")
            DatePicker("Compact", selection: $model.compactDate, displayedComponents: .date)
                .datePickerStyle(.compact)
                .accessibilityIdentifier("ctl.date.compact")
            Menu("Menu") {
                Button("Alpha") { model.choice = "alpha" }
                Button("Beta") { model.choice = "beta" }
                Button("Gamma") { model.choice = "gamma" }
            }
            .accessibilityIdentifier("ctl.menu")
            ColorPicker("Color", selection: Binding(get: { model.color }, set: { model.color = $0; model.colorChanges += 1 }))
                .accessibilityIdentifier("ctl.color")
            DatePicker("Wheel", selection: $model.wheelDate, displayedComponents: .date)
                .datePickerStyle(.wheel)
                .labelsHidden()
                .accessibilityIdentifier("ctl.date.wheel")
            ForEach(0..<40, id: \.self) { Text("Filler \($0)").frame(maxWidth: .infinity).padding(.vertical, 10) }
        }
        .padding(.horizontal, 12)
    }
}

/// `-ZTronControlsWheels` (PICKER-s1, open items 37-39): the two wheel pickers first (`DatePicker(.wheel)`, `Picker(.wheel)`),
/// then a slider (the UIKit control the decline must leave alone) and fillers, short enough to sit in a nested inner or a page.
struct WheelsContent: View {
    @ObservedObject var model: UIKitControlsModel

    var body: some View {
        VStack(spacing: 14) {
            DatePicker("Wheel", selection: $model.wheelDate, displayedComponents: .date)
                .datePickerStyle(.wheel)
                .labelsHidden()
                .accessibilityIdentifier("ctl.date.wheel")
            Picker("Pick", selection: $model.pick) {
                ForEach(0..<30, id: \.self) { Text("Item \($0)").tag($0) }
            }
            .pickerStyle(.wheel)
            .labelsHidden()
            .frame(height: 150)
            .clipped()
            .accessibilityIdentifier("ctl.picker.wheel")
            Slider(value: $model.slider, onEditingChanged: { if $0 { model.sliderBegins += 1 } else { model.sliderEnds += 1 } })
                .accessibilityIdentifier("ctl.slider")
            Toggle("Switch", isOn: $model.flag).labelsHidden().accessibilityIdentifier("ctl.toggle")
            ForEach(0..<30, id: \.self) { Text("Filler \($0)").frame(maxWidth: .infinity).padding(.vertical, 10) }
        }
        .padding(.horizontal, 12)
    }
}

private struct NativeOffsetKey: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = nextValue() }
}

#if canImport(UIKit)
/// Native lanes' offsets, read from UIKit (demo only, PICKER-s1): the preference readers above stayed at 0 while a native
/// `ScrollView` scrolled (27.0, a filler drag), so they cannot prove "the native view stayed put". Candidates are the window's
/// `UIScrollView`s that are neither tables nor collection views (a picker's table, a calendar) nor inside a picker. Inner =
/// the deepest candidate that holds a picker (the controls' scroll view), outer = the outermost candidate when it is not
/// the inner one. Offsets are relative to the resting position (`contentOffset + adjustedContentInset`).
@MainActor enum NativeScrollProbe {
    static func read() -> (inner: CGPoint, outer: CGPoint) {
        let all = candidates()
        func holdsPicker(_ v: UIView) -> Bool { v is UIPickerView || v is UIDatePicker || v.subviews.contains(where: holdsPicker) }
        let inner = all.filter(holdsPicker).last
        let outer = outermost(all)
        return (rest(inner), outer === inner ? .zero : rest(outer))
    }

    /// The page's offset in `nativePage` (UIKITPAN-s5). The page is the window's only candidate there and it holds the picker
    /// (inside the ZTron view), so `read()` takes it for the inner one and reports the outer as zero.
    static func page() -> CGPoint { rest(outermost(candidates())) }

    /// `vnested` (item 132): the inner vertical view (the candidate inside another) and the outer one.
    static func nested() -> (inner: CGPoint, outer: CGPoint) {
        let all = candidates()
        let inner = all.first { sv in all.contains { $0 !== sv && sv.isDescendant(of: $0) } }
        return (rest(inner), rest(outermost(all)))
    }

    /// The carousel's offset in `nativePageCarousel` (item 47): the one candidate wider than its bounds. Also the horizontal
    /// view of `hplain` and `hnested` and the two-axis view of `both` (item 132), whose `y` it gives too.
    static func carousel() -> CGPoint { rest(candidates().first { $0.contentSize.width > $0.bounds.width + 0.5 }) }

    private static func candidates() -> [UIScrollView] {
        guard let window = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene })
            .flatMap({ $0.windows }).first(where: { $0.isKeyWindow }) else { return [] }
        var all: [UIScrollView] = []
        func walk(_ v: UIView, inPicker: Bool) {
            let picker = inPicker || v is UIPickerView || v is UIDatePicker
            if let sv = v as? UIScrollView, !(v is UITableView), !(v is UICollectionView), !picker { all.append(sv) }
            v.subviews.forEach { walk($0, inPicker: picker) }
        }
        walk(window, inPicker: false)
        return all
    }

    private static func outermost(_ all: [UIScrollView]) -> UIScrollView? {
        all.first { sv in !all.contains { $0 !== sv && sv.isDescendant(of: $0) } }
    }

    private static func rest(_ sv: UIScrollView?) -> CGPoint {
        guard let sv else { return .zero }
        return CGPoint(x: sv.contentOffset.x + sv.adjustedContentInset.left, y: sv.contentOffset.y + sv.adjustedContentInset.top)
    }
}
#endif

/// Item 132: the content of the horizontal and two-axis topologies (`hplain`, `hnested`, `both`): `columns` columns `width`
/// wide of `rows` cells each, labelled `Cell <column>.<row>` (the UI tests' drag anchors).
struct ColumnsContent: View {
    let columns: Int
    let rows: Int
    let width: CGFloat

    var body: some View {
        HStack(spacing: 0) {
            ForEach(0..<columns, id: \.self) { c in
                VStack(spacing: 14) {
                    ForEach(0..<rows, id: \.self) { r in Text("Cell \(c).\(r)").frame(maxWidth: .infinity).padding(.vertical, 10) }
                }
                .frame(width: width)
            }
        }
    }
}

private struct NativeOuterOffsetKey: PreferenceKey {
    static let defaultValue: CGPoint = .zero
    static func reduce(value: inout CGPoint, nextValue: () -> CGPoint) { value = nextValue() }
}

/// `-ZTronScreen uikitControls`. `-ZTronNativeScroll` swaps the `ZTronScrollView` for SwiftUI's `ScrollView` with the same
/// content: the baseline that tells a failing control from a failing UI test (its offset comes from a preference, `phase=n/a`).
/// PICKER-s1: `-ZTronControlsWheels` shows `WheelsContent`; `-ZTronControlsTopology nested|pager` puts the scroll view in an
/// outer vertical `ZTronScrollView` (an inner 520 pt tall, outer fillers below) or as page 0 of a horizontal paging one (3
/// pages); native: `ScrollView` in `ScrollView`, or page 0 of a paging horizontal `ScrollView` (17+) / `TabView` (15-16).
/// D60 N: `-ZTronControlsTopology nativePage` puts the ZTron view (520 pt tall) in SwiftUI's own vertical `ScrollView` with
/// fillers below, and `-ZTronUIKitPanN` opts it into `.ztronScrollUIKitPan([.inSheet, .inNativeScrollView])`; the page's
/// offset is `oy`; `-ZTronPickersAbsorb` adds `ztronScrollPickersAbsorbDrags()` to that view.
/// PICKER-s4 S0: `-ZTronPickersAbsorb` also puts the modifier on the outermost ZTron view of `plain`, `nested` and `pager` (the
/// nested views hear it through the environment and the outermost's probe hub), so the wheel rows run with it on in the default
/// lane; the native branches ignore it.
/// Item 47 (the control claim): `nativePageNested` nests the ZTron view in an outer vertical ZTron view (`zo` = its offset),
/// `nativePageCarousel` puts the content on page 0 of a horizontal ZTron carousel inside an outer vertical ZTron view (`x` =
/// the carousel's offset), both in the native page; with `-ZTronNativeScroll` the same nestings are native. `-ZTronUIKitPanN`
/// also opts the plain view in, `-ZTronControlsClaimOptOut` passes `controlDrags: .ancestorGestures`, and
/// `-ZTronControlsAncestorDrag` puts an app drag gesture above the page. `-ZTronControlsInSheet` (D102) shows the screen in a
/// sheet (large), so the claim rows run in a sheet: on 17.x route A's leaf (`rs`, `ra`, `rw` = the sheet check's outcomes).
/// D103: `-ZTronControlsCoverOnSheet` puts the screen in a cover presented from that sheet, `-ZTronOverlayWindow` adds a key
/// pass-through window above the app's (`WindowIdentityProbe.swift`).
/// Item 132: `-ZTronControlsTopology hplain|hnested|vnested|both` shows `ColumnsContent` in a horizontal view, in a horizontal
/// carousel or a vertical view inside a vertical view, or in a two-axis view (`columnsView`), ZTron or native, for the
/// diagonal drag rows.
/// `Info` adds the outer offset (`ox`, `oy`), the probe's counters (`hit`, `miss`, `decl`) and the claim's (`claims` built,
/// `claimed` sequences); `pickerChain` is the class chain the probe saw from the hit view up to the picker (observed names,
/// DEBUG).
struct UIKitControlsScreen: View {
    private static let args = ProcessInfo.processInfo.arguments
    private static let native = args.contains("-ZTronNativeScroll")
    private static let wheels = args.contains("-ZTronControlsWheels")
    private static let uikitPanN = args.contains("-ZTronUIKitPanN")
    private static let ancestorDrag = args.contains("-ZTronControlsAncestorDrag")
    private static let inSheet = args.contains("-ZTronControlsInSheet")
    /// D103 (design UIKIT-control-claim.md §10.1): with `-ZTronControlsInSheet`, the screen in a cover presented from the sheet.
    private static let coverOnSheet = args.contains("-ZTronControlsCoverOnSheet")
    private static let optIn: ZTronUIKitPan = uikitPanN ? [.inSheet, .inNativeScrollView] : .standard
    private static let controlDrags: ZTronControlDrags = args.contains("-ZTronControlsClaimOptOut") ? .ancestorGestures : .control
    /// The modifier state for `plain`, `nested` and `pager` (PICKER-s4 S0): `-ZTronPickersAbsorb`, or the `--picker` lane's build,
    /// whose root already sets it. Applied only when on (`PickersAbsorbIfAsked`): an explicit `false` would override that root
    /// and, since PICKER-s4 S1a, the unset state (DEBUG `-ZTronPickerProbeDefault on`, S2's flip measurement).
    private static let pickersAbsorb: Bool = {
        #if ZTRON_DEMO_PICKERS_ABSORB
        return true
        #else
        return args.contains("-ZTronPickersAbsorb")
        #endif
    }()
    private static var inPage: Bool { topology.hasPrefix("nativePage") }
    /// Item 132: the topologies whose content is `ColumnsContent` (a horizontal view, one in a vertical view, a two-axis one).
    private static var columns: Bool { ["hplain", "hnested", "vnested", "both"].contains(topology) }
    private static let topology: String = {
        if let i = args.firstIndex(of: "-ZTronControlsTopology"), i + 1 < args.count { return args[i + 1] }
        return "plain"
    }()
    @State private var state = ZTronScrollState()
    @State private var outer: ZTronScrollState = {
        let s = ZTronScrollState()
        s.isPagingEnabled = UIKitControlsScreen.topology == "pager"
        return s
    }()
    @StateObject private var model = UIKitControlsModel()
    @State private var info = ""
    @State private var chain = ""
    @State private var nativeY: CGFloat = 0
    @State private var nativeOuter: CGPoint = .zero

    var body: some View {
        Group {
            if Self.inSheet {
                Color.clear.sheet(isPresented: .constant(true)) {
                    if Self.coverOnSheet { Color.clear.fullScreenCover(isPresented: .constant(true)) { screen } } else { screen }
                }
            } else {
                screen
            }
        }
        #if canImport(UIKit)
        .onAppear { OverlayWindowProbe.installIfAsked() }
        #endif
    }

    private var screen: some View {
        VStack(spacing: 6) {
            Button("Info") {
                var y = Self.native ? nativeY : state.contentOffset.y
                var x = Self.native ? 0 : state.contentOffset.x
                var o = Self.native ? nativeOuter : outer.contentOffset
                let zo = Self.native ? 0 : outer.contentOffset.y
                #if canImport(UIKit)
                if Self.native { (y, x, o) = { let r = NativeScrollProbe.read(); return (r.inner.y, r.inner.x, r.outer) }() }
                if Self.inPage { o = NativeScrollProbe.page() }   // the page, read from UIKit
                if Self.native, Self.topology == "nativePageCarousel" { x = NativeScrollProbe.carousel().x }
                if Self.native, Self.columns, Self.topology != "vnested" {
                    let w = NativeScrollProbe.carousel(); x = w.x; if Self.topology == "both" { y = w.y }
                }
                if Self.native, Self.topology == "vnested" { (y, o) = { let n = NativeScrollProbe.nested(); return (n.inner.y, n.outer) }() }
                #endif
                let c = { (k: String) in ZTronRenderCounters.value(k) }
                info = "phase=\(Self.native ? "n/a" : "\(state.phase.rawValue)") y=\(Int(y.rounded())) x=\(Int(x.rounded())) "
                    + "ox=\(Int(o.x.rounded())) oy=\(Int(o.y.rounded())) zo=\(Int(zo.rounded())) "
                    + "hit=\(c("picker.hit")) miss=\(c("picker.miss")) decl=\(c("picker.declined")) "
                    + "claims=\(c("claim.made")) claimed=\(c("claim.began")) "
                    + "rs=\(c("claim.route.sheet")) ra=\(c("claim.route.anchor")) rw=\(c("claim.route.wait")) "
                    + "pwin=\(c("probe.route.window")) pa=\(c("probe.route.anchor")) pw=\(c("probe.route.wait"))"
                chain = "chain=\(ZTronRenderCounters.notes["picker.chain"] ?? "-") missed=\(ZTronRenderCounters.notes["picker.miss"] ?? "-")"
            }
            .accessibilityIdentifier("Info")
            Text(info).font(.caption2).accessibilityIdentifier("stateInfo").accessibilityValue(info)
            Text(chain).font(.system(size: 7)).lineLimit(2).accessibilityIdentifier("pickerChain").accessibilityValue(chain)
            Text(model.readout).font(.system(size: 9, design: .monospaced)).lineLimit(2)
                .accessibilityIdentifier("values").accessibilityValue(model.readout)
            if Self.topology != "plain" {
                GeometryReader { g in topologyView(page: g.size) }
                    .frame(maxHeight: .infinity)
                    .border(Color.gray)
                    .modifier(AncestorDragProbe(on: Self.ancestorDrag, model: model))
            } else if Self.native {
                ScrollView(.vertical) {
                    content
                        .background(GeometryReader { g in
                            Color.clear.preference(key: NativeOffsetKey.self, value: -g.frame(in: .named("nativeScroll")).minY)
                        })
                }
                .coordinateSpace(name: "nativeScroll")
                .onPreferenceChange(NativeOffsetKey.self) { nativeY = $0 }
                .frame(maxHeight: .infinity)
                .border(Color.gray)
            } else {
                ZTronScrollView(.vertical, state: state) { content }
                    .ztronScrollUIKitPan(Self.optIn, controlDrags: Self.controlDrags)
                    .modifier(PickersAbsorbIfAsked(on: Self.pickersAbsorb))
                    .frame(maxHeight: .infinity)
                    .border(Color.gray)
            }
        }
        .padding(8)
    }

    /// Page 0 of the `nativePageCarousel` carousels: the slider and the switch at the top, short enough to fit the page.
    private var carouselControls: some View {
        VStack(spacing: 14) {
            Slider(value: $model.slider).accessibilityIdentifier("ctl.slider")
            Toggle("Switch", isOn: $model.flag).labelsHidden().accessibilityIdentifier("ctl.toggle")
            ForEach(0..<4, id: \.self) {
                Text("Carousel \($0)").frame(maxWidth: .infinity).padding(.vertical, 10).accessibilityIdentifier("carousel.\($0)")
            }
        }
        .padding(.horizontal, 12)
    }

    @ViewBuilder private var content: some View {
        if Self.wheels { WheelsContent(model: model) } else { UIKitControlsContent(model: model) }
    }

    private func outerFillers(_ n: Int) -> some View {
        ForEach(0..<n, id: \.self) { Text("Outer \($0)").frame(maxWidth: .infinity).padding(.vertical, 10) }
    }

    /// The controls' scroll view inside an outer one (`nested`) or as page 0 of a pager (`pager`), ZTron or native.
    @ViewBuilder private func topologyView(page: CGSize) -> some View {
        let innerHeight = min(520, page.height)
        if Self.columns {
            columnsView(page: page)
        } else if Self.native, Self.topology == "nativePageNested" || Self.topology == "nativePageCarousel" {
            // Native counterparts of the claim's nestings: a vertical ScrollView in the page holding the controls' scroll
            // view (vertical) or a horizontal carousel whose page 0 is the controls' content.
            ScrollView(.vertical) {
                VStack(spacing: 0) {
                    ScrollView(.vertical) {
                        if Self.topology == "nativePageNested" {
                            nativeInner.frame(height: innerHeight - 60)
                        } else {
                            nativeCarousel(width: page.width - 16).frame(height: innerHeight - 60)
                        }
                        outerFillers(5)
                    }
                    .frame(height: innerHeight)
                    outerFillers(30)
                }
            }
        } else if Self.native {
            if Self.topology == "nested" {
                ScrollView(.vertical) {
                    VStack(spacing: 0) {
                        nativeInner.frame(height: innerHeight)
                        outerFillers(30)
                    }
                    .background(GeometryReader { g in
                        Color.clear.preference(key: NativeOuterOffsetKey.self, value: CGPoint(x: 0, y: -g.frame(in: .named("nativeOuter")).minY))
                    })
                }
                .coordinateSpace(name: "nativeOuter")
                .onPreferenceChange(NativeOuterOffsetKey.self) { nativeOuter = $0 }
            } else {
                nativePager(page: page)
            }
        } else if Self.topology == "nativePage" {
            ScrollView(.vertical) {
                VStack(spacing: 0) {
                    ZTronScrollView(.vertical, state: state) { content }
                        .frame(height: innerHeight)
                        .ztronScrollUIKitPan(Self.optIn, controlDrags: Self.controlDrags)
                        .modifier(PickersAbsorbIfAsked(on: Self.args.contains("-ZTronPickersAbsorb")))
                    outerFillers(30)
                }
            }
        } else if Self.topology == "nativePageNested" || Self.topology == "nativePageCarousel" {
            // Item 47: the claim is built in the outer vertical ZTron view only; the controls sit in a nested ZTron view.
            ScrollView(.vertical) {
                VStack(spacing: 0) {
                    ZTronScrollView(.vertical, state: outer) {
                        VStack(spacing: 0) {
                            if Self.topology == "nativePageNested" {
                                ZTronScrollView(.vertical, state: state) { content }.frame(height: innerHeight - 60)
                            } else {
                                ZTronScrollView(.horizontal, state: state) {
                                    HStack(spacing: 0) {
                                        carouselControls.frame(width: page.width - 16)
                                        VStack { outerFillers(8) }.frame(width: page.width - 16)
                                    }
                                }
                                .frame(height: innerHeight - 60)
                            }
                            outerFillers(5)
                        }
                    }
                    .frame(height: innerHeight)
                    .ztronScrollUIKitPan(Self.optIn, controlDrags: Self.controlDrags)
                    outerFillers(30)
                }
            }
        } else if Self.topology == "nested" {
            ZTronScrollView(.vertical, state: outer) {
                VStack(spacing: 0) {
                    ZTronScrollView(.vertical, state: state) { content }.frame(height: innerHeight)
                    outerFillers(30)
                }
            }
            .modifier(PickersAbsorbIfAsked(on: Self.pickersAbsorb))
        } else {
            ZTronScrollView(.horizontal, state: outer) {
                HStack(spacing: 0) {
                    ZTronScrollView(.vertical, state: state) { content }.frame(width: page.width, height: page.height)
                    ForEach(1..<3, id: \.self) { _ in
                        ZTronScrollView(.vertical) { VStack { outerFillers(30) } }.frame(width: page.width, height: page.height)
                    }
                }
            }
            .modifier(PickersAbsorbIfAsked(on: Self.pickersAbsorb))
        }
    }

    /// Item 132: `hplain` (a horizontal view, 4 columns of 10 cells), `hnested` (a horizontal carousel 300 pt tall, 4 columns
    /// of 5 cells, above 30 fillers in a vertical outer: `ox` / `oy` = the outer's offset), `vnested` (the same with a vertical
    /// inner of 20 cells: `y` is the inner's offset) and `both` (a two-axis view, 3 columns 0.8 of the page wide, 30 cells
    /// each). `x` (and `y` in `both`) is the view's offset; ZTron or native.
    @ViewBuilder private func columnsView(page: CGSize) -> some View {
        if Self.topology == "hplain" {
            if Self.native {
                ScrollView(.horizontal) { ColumnsContent(columns: 4, rows: 10, width: page.width) }
            } else {
                ZTronScrollView(.horizontal, state: state) { ColumnsContent(columns: 4, rows: 10, width: page.width) }
            }
        } else if Self.topology == "vnested" {
            if Self.native {
                ScrollView(.vertical) {
                    VStack(spacing: 0) {
                        ScrollView(.vertical) { ColumnsContent(columns: 1, rows: 20, width: page.width) }.frame(height: 300)
                        outerFillers(30)
                    }
                }
            } else {
                ZTronScrollView(.vertical, state: outer) {
                    VStack(spacing: 0) {
                        ZTronScrollView(.vertical, state: state) { ColumnsContent(columns: 1, rows: 20, width: page.width) }
                            .frame(height: 300)
                        outerFillers(30)
                    }
                }
            }
        } else if Self.topology == "hnested" {
            if Self.native {
                ScrollView(.vertical) {
                    VStack(spacing: 0) {
                        ScrollView(.horizontal) { ColumnsContent(columns: 4, rows: 5, width: page.width) }.frame(height: 300)
                        outerFillers(30)
                    }
                }
            } else {
                ZTronScrollView(.vertical, state: outer) {
                    VStack(spacing: 0) {
                        ZTronScrollView(.horizontal, state: state) { ColumnsContent(columns: 4, rows: 5, width: page.width) }
                            .frame(height: 300)
                        outerFillers(30)
                    }
                }
            }
        } else if Self.native {
            ScrollView([.horizontal, .vertical]) { ColumnsContent(columns: 3, rows: 30, width: page.width * 0.8) }
        } else {
            ZTronScrollView([.horizontal, .vertical], state: state) { ColumnsContent(columns: 3, rows: 30, width: page.width * 0.8) }
        }
    }

    private var nativeInner: some View {
        ScrollView(.vertical) {
            content.background(GeometryReader { g in
                Color.clear.preference(key: NativeOffsetKey.self, value: -g.frame(in: .named("nativeScroll")).minY)
            })
        }
        .coordinateSpace(name: "nativeScroll")
        .onPreferenceChange(NativeOffsetKey.self) { nativeY = $0 }
    }

    /// Native carousel (item 47's `nativePageCarousel`): the controls' content on page 0, fillers on page 1; its offset is `x`.
    private func nativeCarousel(width: CGFloat) -> some View {
        ScrollView(.horizontal) {
            HStack(spacing: 0) {
                carouselControls.frame(width: width)
                VStack { outerFillers(8) }.frame(width: width)
            }
        }
    }

    /// Native pager: the page index is the outer offset (`ox` = index × page width).
    @ViewBuilder private func nativePager(page: CGSize) -> some View {
        if #available(iOS 17, *) {
            ScrollView(.horizontal) {
                HStack(spacing: 0) {
                    nativeInner.frame(width: page.width, height: page.height)
                    ForEach(1..<3, id: \.self) { _ in
                        ScrollView(.vertical) { VStack { outerFillers(30) } }.frame(width: page.width, height: page.height)
                    }
                }
                .background(GeometryReader { g in
                    Color.clear.preference(key: NativeOuterOffsetKey.self, value: CGPoint(x: -g.frame(in: .named("nativeOuter")).minX, y: 0))
                })
            }
            .coordinateSpace(name: "nativeOuter")
            .scrollTargetBehavior(.paging)
            .onPreferenceChange(NativeOuterOffsetKey.self) { nativeOuter = $0 }
        } else {
            TabView {
                nativeInner.tag(0)
                ForEach(1..<3, id: \.self) { i in ScrollView(.vertical) { VStack { outerFillers(30) } }.tag(i) }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
        }
    }
}

/// `ztronScrollPickersAbsorbDrags()` when the screen's flag asks for it, else nothing: never an explicit `false`, which since
/// PICKER-s4 S1a is `.off` and beats the unset state (so DEBUG `-ZTronPickerProbeDefault on` would never reach the screen) and
/// the `--picker` lane's root. The flag is constant per process, so the structure never flips.
struct PickersAbsorbIfAsked: ViewModifier {
    let on: Bool
    @ViewBuilder func body(content: Content) -> some View {
        if on { content.ztronScrollPickersAbsorbDrags() } else { content }
    }
}

/// `-ZTronControlsAncestorDrag` (item 47, design §3.6): an app's own drag gesture above the page, attached only under the flag
/// (constant per process, so the structure never flips); without the flag nothing is attached.
private struct AncestorDragProbe: ViewModifier {
    let on: Bool
    @ObservedObject var model: UIKitControlsModel
    @ViewBuilder func body(content: Content) -> some View {
        if on {
            content.simultaneousGesture(DragGesture(minimumDistance: 10)
                .onChanged { _ in if model.anc == 0 { model.anc = 1 } }
                .onEnded { _ in model.ancEnd = 1 })
        } else {
            content
        }
    }
}

import SwiftUI
import ZTronScrollView
import ZTronScrollPhysics
#if canImport(UIKit)
import UIKit
import UIKit.UIGestureRecognizerSubclass

// SHEET-s5 (D87's S1 spike, docs/design/SHEET-parity.md §5). Demo only, never the library.
// Item 10 (17.x: a UIKit view in a `TabView` page makes the sheet large-only), three library-side candidates:
// - `-ZTronSheetProxyRoute anchorless`: no UIKit view inside the page. SwiftUI reports the viewport's frame (`.global`) into a
//   reference box, the window scene's presented controllers give the sheet, and the proxy plus its pan live on the sheet's
//   root view (`-ZTronSheetAXHost root|wrapper`: the presented controller's view or its superview).
// - `-ZTronSheetRedeclare`: our view repeats the sheet's standard detents (read through the window scene when its state is
//   first made) with `.presentationDetents`.
// - `-ZTronSheetRestoreDetents`: the anchor keeps the sheet's UIKit detents as read before SwiftUI replaces them, and puts them
//   back (`animateChanges`) when they change.
// `uk*` readout fields: the content's UIScrollView read directly (SwiftUI's own for native, the proxy otherwise).

enum S1Args {
    private static var args: [String] { ProcessInfo.processInfo.arguments }
    private static func value(_ flag: String) -> String? {
        guard let i = args.firstIndex(of: flag), i + 1 < args.count else { return nil }
        return args[i + 1]
    }
    static var proxyRoute: String { value("-ZTronSheetProxyRoute") ?? "representable" }
    static var anchorless: Bool { proxyRoute == "anchorless" }
    /// `-ZTronSheetAXHost root|wrapper|hit`: where the anchorless proxy view lives (its pan is always on the sheet's root view):
    /// the root, the root's superview, or the UIKit view the root hit-tests at the viewport's centre (a pager page's hosting view),
    /// so the proxy sits where a native ScrollView's own scroll view would (after the pager in a depth-first walk).
    static var axHost: String { value("-ZTronSheetAXHost") ?? "root" }
    static var redeclare: Bool { args.contains("-ZTronSheetRedeclare") }
    static var restoreDetents: Bool { args.contains("-ZTronSheetRestoreDetents") }
    /// Design §5 item 5: `r1` (UIKit decelerates the proxy, we follow) or `r2` (ZTronScrollPhysics' release solver with
    /// UIKit's velocity; the proxy follows us; 0 velocity when the sheet moved during the drag).
    static var release: String { value("-ZTronSheetRelease") ?? "r1" }
    /// `-ZTronSheetNest nn|zz|nz|zn` (outer, inner: n = SwiftUI's ScrollView, z = ours) and `-ZTronSheetNestAxis v|h`.
    static var nest: String { value("-ZTronSheetNest") ?? "nn" }
    static var nestAxis: String { value("-ZTronSheetNestAxis") ?? "v" }
    /// `-ZTronSheetNestTree tree|tree0` (zz): the inner proxy lives inside the outer proxy, as UIKit nests scroll views (the
    /// sheet tracks the first scroll view of a depth-first walk and treats the ones inside it as nested); `tree0` also drops
    /// the outer pan's `require(toFail:)` link to the inner's (on `nz` / `zn` only the link is dropped).
    static var nestTree: String { value("-ZTronSheetNestTree") ?? "none" }
    /// Design §5 item 9: `-ZTronSheetOcclusion repr|press|press2`: the proxy's pan begins only after a touch-down mark from our
    /// viewport (`repr`: a UIKit recognizer vended by `UIGestureRecognizerRepresentable`, 18+; `press`: a 0 s SwiftUI
    /// `LongPressGesture`), so a touch on an overlay drawn above the viewport is left to whatever is under it.
    static var occlusion: String { value("-ZTronSheetOcclusion") ?? "none" }
    /// `-ZTronSheetOurRefresher` (with `-ZTronSheetProxyRefresh`): the proxy's refresh control only tells the sheet to leave the
    /// pull to the scroll view; at UIKit's trigger our refresher begins (`beginRefreshing`), holds the inset (mirrored to the
    /// proxy) and ends after the 1 s action.
    static var ourRefresher: Bool { args.contains("-ZTronSheetOurRefresher") }
    /// `-ZTronSheetRefresherKeep` (with `-ZTronSheetOurRefresher`): UIKit's control stays refreshing for our action, so the proxy's
    /// refreshing inset is UIKit's own (as native), and the mirrored inset leaves our refresher's hold out until both end.
    static var refresherKeep: Bool { args.contains("-ZTronSheetRefresherKeep") }
    /// `-ZTronSheetIdleInset`: the proxy's inset is written only while it is idle and no refresh control refreshes (design §5 item 6),
    /// so UIKit's control keeps its own inset during the pull.
    static var idleInset: Bool { args.contains("-ZTronSheetIdleInset") }
    /// `-ZTronSheetProxyCancel`: the proxy's `touchesShouldCancel(in:)` answers true (controls, K2-K9).
    static var proxyCancel: Bool { args.contains("-ZTronSheetProxyCancel") }
    /// `-ZTronSheetEvents` (DIAG, header first layout): the library's DEBUG event log before the first probe reset, in the readout.
    static var events: Bool { args.contains("-ZTronSheetEvents") }
}

/// What the window scene shows, with no view of ours: the key window's presented controllers.
@MainActor
enum SheetScene {
    static var keyWindow: UIWindow? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let active = scenes.filter { $0.activationState == .foregroundActive }
        for scene in active + scenes {
            if let w = scene.windows.first(where: { $0.isKeyWindow }) ?? scene.windows.first { return w }
        }
        return nil
    }

    /// The topmost presented controller that is a sheet (or a popover adapted to one), not being dismissed: in the key window,
    /// else in the scene's other windows (D103's `-ZTronOverlayWindow` is key above the window that presents the sheet).
    static func presentedSheet() -> UIViewController? {
        let others = keyWindow?.windowScene?.windows.filter { $0 !== keyWindow } ?? []
        for window in [keyWindow].compactMap({ $0 }) + others {
            var vc = window.rootViewController
            var sheet: UIViewController?
            while let p = vc?.presentedViewController {
                if !p.isBeingDismissed, sheetController(p) != nil { sheet = p }
                vc = p
            }
            if let sheet { return sheet }
        }
        return nil
    }

    static func sheetController(_ vc: UIViewController) -> UISheetPresentationController? {
        vc.sheetPresentationController ?? vc.popoverPresentationController?.adaptiveSheetPresentationController
    }

    static func detentIDs(_ s: UISheetPresentationController?) -> String {
        guard let s else { return "none" }
        if #available(iOS 16, *) { return s.detents.map { lastComponent($0.identifier.rawValue) }.joined(separator: ",") }
        return "15"
    }

    /// The sheet's standard detents as SwiftUI values; nil when there is no sheet or a detent is custom.
    @available(iOS 16, *)
    static func swiftUIDetents() -> Set<PresentationDetent>? {
        guard let vc = presentedSheet(), let s = sheetController(vc) else { return nil }
        var out = Set<PresentationDetent>()
        for d in s.detents {
            switch d.identifier {
            case .large: out.insert(.large)
            case .medium: out.insert(.medium)
            default: return nil
            }
        }
        return out.isEmpty ? nil : out
    }
}

/// Item 10 (a): the proxy with no UIKit view inside the page.
@MainActor
final class SheetAnchorless {
    static let shared = SheetAnchorless()
    private(set) var global: CGRect = .zero
    private var notes = 0
    private var attempts = 0
    private var found = "-"
    private var wanted = false
    private var placed = false
    private var pending = false
    private var hitT = "-"
    private weak var root: UIView?
    private var proxy: SheetProxyScrollView?

    /// The viewport's frame in SwiftUI's `.global` space (a GeometryReader in the viewport's background).
    /// Called during SwiftUI's update, so the UIKit work (frame, hit test) waits one main-queue hop: hit-testing a hosting view
    /// inside its graph's update aborts on 27.0 (AttributeGraph precondition, N1-N3, ax27-3).
    func note(_ r: CGRect) {
        notes += 1
        guard r != global else { return }
        global = r
        guard !pending else { return }
        pending = true
        DispatchQueue.main.async {
            self.pending = false
            self.layout()
        }
    }

    func attach(state: ZTronScrollState) {
        wanted = true
        tryAttach(state: state)
    }

    /// The sheet may not be presented yet at the first appearance: retries for up to 2 s before taking the key root.
    private func tryAttach(state: ZTronScrollState) {
        guard wanted, proxy == nil else { return }
        attempts += 1
        let sheet = SheetScene.presentedSheet()
        if sheet == nil, attempts < 40 {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { self.tryAttach(state: state) }
            return
        }
        guard let vc = sheet ?? SheetScene.keyWindow?.rootViewController, let rootView = vc.view else { return }
        found = sheet == nil ? "keyRoot" : "sheet"
        let host = S1Args.axHost == "wrapper" ? (rootView.superview ?? rootView) : rootView
        let p = SheetProxyAnchor.makeProxy()
        p.passThrough = true
        host.insertSubview(p, at: 0)
        host.addGestureRecognizer(p.panGestureRecognizer)
        root = rootView
        proxy = p
        SheetProxyProbe.shared.proxy = p
        SheetProxyProbe.shared.state = state
        layout()
    }

    func detach() {
        wanted = false
        guard let p = proxy else { return }
        p.panGestureRecognizer.view?.removeGestureRecognizer(p.panGestureRecognizer)
        p.addGestureRecognizer(p.panGestureRecognizer)
        p.removeFromSuperview()
        proxy = nil
        placed = false
    }

    /// SwiftUI's `.global` is window space in a sheet (17.5: `ax.g` = the scroller's XCUI frame, i10a-1), so the frame is
    /// converted from the window; `ax.pxw` (the proxy's window frame) checks it.
    func layout() {
        guard let p = proxy, let root, p.superview != nil else { return }
        if S1Args.axHost == "hit", !placed, global.width > 0 {
            placed = true
            let c = root.convert(CGPoint(x: global.midX, y: global.midY), from: nil)
            // The deepest view under the centre whose bounds hold the whole viewport (not a native inner ScrollView).
            var v = root.hitTest(c, with: nil)
            let want = global.insetBy(dx: 1, dy: 1)
            while let x = v, x !== root, !x.convert(x.bounds, to: nil).contains(want) { v = x.superview }
            if let hit = v, hit !== root, hit.isDescendant(of: root) {
                hit.insertSubview(p, at: 0)
            }
            hitT = shortName(p.superview)
        }
        guard let host = p.superview else { return }
        let f = host.convert(global, from: nil)
        if p.frame != f { p.frame = f }
    }

    /// The proxy's superviews up to the root, with a `*` on scroll views (the depth the sheet's tracking walk meets it at).
    private var chain: String {
        var out: [String] = []
        var v = proxy?.superview
        while let x = v, out.count < 12 {
            out.append(shortName(x) + (x is UIScrollView ? "*" : ""))
            if x === root { break }
            v = x.superview
        }
        return out.joined(separator: "<")
    }

    var summary: String {
        func r(_ f: CGRect) -> String { "\(Int(f.minX)),\(Int(f.minY)),\(Int(f.width)),\(Int(f.height))" }
        let pw = proxy.map { r($0.convert($0.bounds, to: nil)) } ?? "-"
        let rw = root.map { r($0.convert($0.bounds, to: nil)) } ?? "-"
        return "ax.found=\(found) ax.try=\(attempts) ax.notes=\(notes) ax.g=\(r(global)) ax.pxw=\(pw) ax.root=\(rw) ax.rootT=\(shortName(root)) ax.hostT=\(shortName(proxy?.superview)) ax.hit=\(hitT) ax.chain=\(chain)"
    }
}

/// The anchorless reporter: pure SwiftUI (a GeometryReader and appearance callbacks), so the page holds no UIKit view.
struct SheetAnchorlessReporter: View {
    let state: ZTronScrollState
    var body: some View {
        GeometryReader { g in
            let _ = SheetAnchorless.shared.note(g.frame(in: .global))
            Color.clear
        }
        .onAppear { SheetAnchorless.shared.attach(state: state) }
        .onDisappear { SheetAnchorless.shared.detach() }
    }
}

/// Item 10 (c): keeps the sheet's UIKit detents as first read and puts them back when they change. `log` has every read.
@MainActor
final class SheetDetentKeeper {
    static let shared = SheetDetentKeeper()
    private var saved: [Any] = []
    private weak var sheet: UISheetPresentationController?
    private var log: [String] = []
    private(set) var restores = 0
    private var scheduled = false

    /// Reads the sheet through the window scene; the first read with a sheet is the one kept.
    func capture(_ tag: String) {
        guard #available(iOS 16, *) else { return }
        guard let vc = SheetScene.presentedSheet(), let s = SheetScene.sheetController(vc) else {
            log.append("\(tag):none")
            return
        }
        log.append("\(tag):\(SheetScene.detentIDs(s))")
        if sheet !== s { sheet = s; saved = s.detents }
        guard S1Args.restoreDetents || SheetProbeArgs.pageInert == "restore", !scheduled else { return }
        scheduled = true
        for (i, delay) in [0.0, 0.05, 0.15, 0.3, 0.6, 1.0, 2.0, 3.0].enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { self.check("t\(i)") }
        }
    }

    /// Puts the kept detents back when the sheet's differ (also once per display frame from the sampler).
    func check(_ tag: String) {
        guard #available(iOS 16, *), let s = sheet, let kept = saved as? [UISheetPresentationController.Detent] else { return }
        guard S1Args.restoreDetents || SheetProbeArgs.pageInert == "restore" else { return }
        let now = s.detents.map(\.identifier), want = kept.map(\.identifier)
        guard now != want else { return }
        restores += 1
        if log.count < 24 { log.append("\(tag):\(SheetScene.detentIDs(s))>restore") }
        s.animateChanges { s.detents = kept }
    }

    /// The first detents read with a sheet (at the anchor's make or window move), as SwiftUI values; nil when custom.
    @available(iOS 16, *)
    var firstDetents: Set<PresentationDetent>? {
        guard let kept = saved as? [UISheetPresentationController.Detent], !kept.isEmpty else { return nil }
        var out = Set<PresentationDetent>()
        for d in kept {
            switch d.identifier {
            case .large: out.insert(.large)
            case .medium: out.insert(.medium)
            default: return nil
            }
        }
        return out
    }

    var summary: String {
        "rd.n=\(restores) rd.log=\(log.prefix(14).joined(separator: ";")) rd.now=\(SheetScene.detentIDs(sheet))"
    }
}

/// Item 10 (b): the sheet's standard detents repeated inside our view. Read when this modifier's state is made (the scene's
/// sheet), else at its appearance and on the next ticks (the detents the anchor's make or window move saw first, else the
/// scene's). `rdcl=<detents>@<when>`; a late read switches the branch, so the content is rebuilt once (spike only).
struct SheetRedeclare: ViewModifier {
    @State private var dets: [String]? = SheetRedeclare.read("init")

    @MainActor private static func read(_ when: String) -> [String]? {
        guard #available(iOS 16, *), let d = SheetDetentKeeper.shared.firstDetents ?? SheetScene.swiftUIDetents() else {
            SheetProbe.shared.redeclared = "nil@\(when)"
            return nil
        }
        let names = d.map { $0 == .large ? "large" : "medium" }.sorted()
        SheetProbe.shared.redeclared = names.joined(separator: ",") + "@" + when
        return names
    }

    func body(content: Content) -> some View {
        Group {
            if #available(iOS 16, *), let dets {
                content.presentationDetents(Set(dets.map { $0 == "large" ? PresentationDetent.large : .medium }))
            } else {
                content
            }
        }
        .onAppear { if dets == nil { retry(0) } }
    }

    private func retry(_ i: Int) {
        if let d = SheetRedeclare.read(i == 0 ? "appear" : "t\(i)") { dets = d; return }
        guard i < 8 else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { retry(i + 1) }
    }
}

/// The content's UIScrollView read directly once per display frame: SwiftUI's own (native) or the proxy.
@MainActor
final class UIKitOffsetChannel {
    static let shared = UIKitOffsetChannel()
    private weak var view: UIScrollView?
    private(set) var y: CGFloat = 0, minY: CGFloat = 0, maxY: CGFloat = 0, top: CGFloat = 0, topAtMin: CGFloat = 0
    private var refreshing = 0

    func reset() { minY = y; maxY = y; topAtMin = top; refreshing = 0 }

    func sample(from anchor: UIView) {
        if view?.window == nil { view = find(from: anchor) }
        guard let v = view else { return }
        y = v.contentOffset.y
        top = v.adjustedContentInset.top
        if y < minY { minY = y; topAtMin = top }
        maxY = max(maxY, y)
        if v.refreshControl?.isRefreshing == true { refreshing += 1 }
    }

    private func find(from anchor: UIView) -> UIScrollView? {
        if SheetArgs.option == "proxy" { return SheetProxyProbe.shared.proxy }
        guard SheetArgs.native, let root = SheetDetect.controller(of: anchor)?.view else { return nil }
        var queue: [UIView] = [root]
        var budget = 3000
        while !queue.isEmpty, budget > 0 {
            let v = queue.removeFirst()
            budget -= 1
            if let s = v as? UIScrollView, !(s is SheetProxyScrollView), s.bounds.height > 100 { return s }
            queue += v.subviews
        }
        return nil
    }

    var summary: String {
        guard view != nil else { return "uk=none" }
        func f(_ v: CGFloat) -> String { String(Int(v.rounded())) }
        return "uk=\(f(y)) ukMin=\(f(minY)) ukMax=\(f(maxY)) ukTop=\(f(top)) ukTopAtMin=\(f(topAtMin)) ukRef=\(refreshing)"
    }
}

// MARK: - rows of design §5 "Not covered"

/// `-ZTronSheetContent controls`: the values of the controls in the sheet (`k.*` readout fields).
@MainActor
final class SheetControlsModel: ObservableObject {
    static let shared = SheetControlsModel()
    @Published var slider = 0.5
    @Published var steps = 0
    @Published var pick = 0
    @Published var date = UIKitControlsModel.start
    @Published var color = Color.red
    @Published var text = ""
    var colorChanges = 0, taps = 0
    var focused = false
    private static let day: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "MMdd"
        return f
    }()

    var summary: String {
        String(format: "k.sl=%.2f", slider) + " k.st=\(steps) k.pk=\(pick) k.dt=\(Self.day.string(from: date)) k.cc=\(colorChanges) "
            + "k.tf=\(focused ? 1 : 0) k.bt=\(taps) " + SheetKeyboard.shared.summary
    }
}

/// The software keyboard's visible height (window points), from UIKit's notifications.
@MainActor
final class SheetKeyboard {
    static let shared = SheetKeyboard()
    private(set) var height: CGFloat = 0, maxHeight: CGFloat = 0
    private var token: [NSObjectProtocol] = []

    func start() {
        guard token.isEmpty else { return }
        let nc = NotificationCenter.default
        token.append(nc.addObserver(forName: UIResponder.keyboardWillChangeFrameNotification, object: nil, queue: .main) { n in
            let end = (n.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue ?? .zero
            MainActor.assumeIsolated { self.note(max(0, UIScreen.main.bounds.height - end.minY)) }
        })
        token.append(nc.addObserver(forName: UIResponder.keyboardWillHideNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { self.note(0) }
        })
    }

    private func note(_ h: CGFloat) { height = h; maxHeight = max(maxHeight, h) }
    func reset() { maxHeight = height }
    var summary: String { "kb=\(Int(height)) kbMax=\(Int(maxHeight))" }
}

/// The controls of D34 / D37 / D84 in one list: Button, TextField, Slider, Stepper, ColorPicker, a wheel Picker and a wheel
/// DatePicker, then filler rows. Identifiers `k.*`.
struct SheetControls: View {
    @ObservedObject private var model = SheetControlsModel.shared
    @FocusState private var focused: Bool

    var body: some View {
        VStack(spacing: 8) {
            Button("Tap me") { model.taps += 1 }
                .frame(maxWidth: .infinity, minHeight: 44).background(Color.yellow.opacity(0.3)).accessibilityIdentifier("k.button")
            TextField("Type here", text: $model.text).textFieldStyle(.roundedBorder).focused($focused)
                .frame(height: 44).accessibilityIdentifier("k.text")
            Slider(value: $model.slider, in: 0...1).frame(height: 44).accessibilityIdentifier("k.slider")
            Stepper("Steps \(model.steps)", value: $model.steps, in: 0...200).frame(height: 44).accessibilityIdentifier("k.stepper")
            ColorPicker("Color", selection: Binding(get: { model.color }, set: { model.color = $0; model.colorChanges += 1 }))
                .frame(height: 44).accessibilityIdentifier("k.color")
            Picker("Wheel", selection: $model.pick) {
                ForEach(0..<30, id: \.self) { Text("Item \($0)").tag($0) }
            }
            .pickerStyle(.wheel).frame(height: 150).clipped().accessibilityIdentifier("k.wheel")
            DatePicker("Date", selection: $model.date, displayedComponents: .date).datePickerStyle(.wheel).labelsHidden()
                .accessibilityIdentifier("k.date")
            ForEach(0..<40, id: \.self) { i in
                Text("Filler \(i)").frame(maxWidth: .infinity, minHeight: 44, maxHeight: 44)
                    .background(i % 2 == 0 ? Color.blue.opacity(0.15) : Color.green.opacity(0.15))
            }
        }
        .padding(.horizontal, 16)
        .onChange(of: focused) { model.focused = $0 }
        .onAppear { SheetKeyboard.shared.start() }
    }
}

/// `-ZTronSheetContent nest`: the inner scroller's offset (ours from its state, SwiftUI's from a preference).
@MainActor
final class SheetNestProbe {
    static let shared = SheetNestProbe()
    let innerState = ZTronScrollState()
    private(set) var x: CGFloat = 0, y: CGFloat = 0
    private var xMin: CGFloat = 0, xMax: CGFloat = 0, yMin: CGFloat = 0, yMax: CGFloat = 0

    func note(x nx: CGFloat, y ny: CGFloat) {
        x = nx; y = ny
        xMin = min(xMin, nx); xMax = max(xMax, nx); yMin = min(yMin, ny); yMax = max(yMax, ny)
    }

    func sample() { if S1Args.nest.hasSuffix("z") { note(x: innerState.contentOffset.x, y: innerState.contentOffset.y) } }
    func reset() { xMin = x; xMax = x; yMin = y; yMax = y }
    var summary: String {
        func f(_ v: CGFloat) -> String { String(Int(v.rounded())) }
        return "in=\(S1Args.nest)\(S1Args.nestAxis) inX=\(f(x)) inXMin=\(f(xMin)) inXMax=\(f(xMax)) inY=\(f(y)) inYMin=\(f(yMin)) inYMax=\(f(yMax))"
    }
}

private struct NestInnerOffsetKey: PreferenceKey {
    static let defaultValue = CGPoint.zero
    static func reduce(value: inout CGPoint, nextValue: () -> CGPoint) { value = nextValue() }
}

/// The inner scroller of a nested pair: 240 pt high; vertical (30 rows) or horizontal (12 cards).
struct SheetNestInner: View {
    var body: some View {
        let vertical = S1Args.nestAxis == "v"
        let axis: Axis.Set = vertical ? .vertical : .horizontal
        Group {
            if S1Args.nest.hasSuffix("z") {
                ZTronScrollView(axis, state: SheetNestProbe.shared.innerState) { cards(vertical) }
                    .modifier(SheetProxyIf(probe: SheetProxyProbe.inner, state: SheetNestProbe.shared.innerState, axes: axis))
            } else {
                ScrollView(axis) {
                    cards(vertical).background(GeometryReader { g in
                        let f = g.frame(in: .named("nest.inner"))
                        Color.clear.preference(key: NestInnerOffsetKey.self, value: CGPoint(x: -f.minX, y: -f.minY))
                    })
                }
                .coordinateSpace(name: "nest.inner")
                .onPreferenceChange(NestInnerOffsetKey.self) { p in MainActor.assumeIsolated { SheetNestProbe.shared.note(x: p.x, y: p.y) } }
            }
        }
        .frame(height: 240)
        .border(Color.red)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("sheet.inner")
    }

    @ViewBuilder private func cards(_ vertical: Bool) -> some View {
        if vertical {
            VStack(spacing: 0) {
                ForEach(0..<30, id: \.self) { i in
                    Text("Inner \(i)").frame(maxWidth: .infinity, minHeight: 44, maxHeight: 44).background(Color.orange.opacity(i % 2 == 0 ? 0.25 : 0.1))
                }
            }
        } else {
            HStack(spacing: 0) {
                ForEach(0..<12, id: \.self) { i in
                    Text("Card \(i)").frame(width: 160, height: 240).background(Color.orange.opacity(i % 2 == 0 ? 0.25 : 0.1))
                }
            }
        }
    }
}

/// The outer list of a nested pair: rows 0-1, the inner scroller, rows 2-59.
struct SheetNestRows: View {
    var body: some View {
        VStack(spacing: 0) {
            ForEach(0..<2, id: \.self) { row($0) }
            SheetNestInner()
            ForEach(2..<60, id: \.self) { row($0) }
        }
    }
    private func row(_ i: Int) -> some View {
        Text("Row \(i)").frame(maxWidth: .infinity, minHeight: 44, maxHeight: 44)
            .background(i % 2 == 0 ? Color.blue.opacity(0.15) : Color.green.opacity(0.15)).id("row.\(i)")
    }
}

/// The proxy anchor for a view that is not the probed one (the inner of a nested pair), with its own probe instance.
struct SheetProxyIf: ViewModifier {
    let probe: SheetProxyProbe
    let state: ZTronScrollState
    let axes: Axis.Set
    @ViewBuilder func body(content: Content) -> some View {
        if SheetArgs.option == "proxy" {
            content.ztronScrollYieldsToSheet(true).background(SheetProxyAnchor(state: state, probe: probe, axes: axes))
        } else {
            content
        }
    }
}

/// Same-axis or cross-axis pairs: UIKit's nested scroll views let the inner one have the drag first. With both pans on the
/// root view (or the outer being SwiftUI's own scroll view), the outer pan is made to wait for the inner's (`require(toFail:)`).
@MainActor
enum SheetNestLink {
    private static var linked = Set<ObjectIdentifier>()
    private(set) static var links: [String] = []

    static func tick(from anchor: UIView) {
        guard SheetArgs.content == "nest", SheetArgs.option == "proxy" else { return }
        let outer = SheetProxyProbe.shared.proxy, inner = SheetProxyProbe.inner.proxy
        // `tree0` on a mixed pair: SwiftUI already nests our inner proxy inside its outer scroll view (nz); no link either way.
        if S1Args.nestTree == "tree0", S1Args.nest != "zz" { return }
        switch S1Args.nest {
        case "zz":
            if S1Args.nestTree != "none", let o = outer, let i = inner, let a = SheetProxyProbe.inner.anchorView {
                if i.superview !== o { i.autoresizingMask = []; o.insertSubview(i, at: 0); links.append("tree") }
                let f = a.convert(a.bounds, to: o)
                if i.frame != f { i.frame = f }
            }
            if S1Args.nestTree != "tree0", let o = outer, let i = inner { link(o.panGestureRecognizer, waitsFor: i.panGestureRecognizer, "zz") }
        case "nz":
            // SwiftUI's outer scroll view: the first UIScrollView ancestor of the inner's anchor.
            if let i = inner, let host = SheetProxyProbe.inner.anchorView {
                var v = host.superview
                while let cur = v, !(cur is UIScrollView) || cur is SheetProxyScrollView { v = cur.superview }
                if let sv = v as? UIScrollView { link(sv.panGestureRecognizer, waitsFor: i.panGestureRecognizer, "nz") }
            }
        case "zn":
            // SwiftUI's inner scroll view: a UIScrollView of 240 pt inside the outer proxy's frame.
            if let o = outer, let root = SheetDetect.controller(of: anchor)?.view {
                var queue: [UIView] = [root]
                var budget = 3000
                while !queue.isEmpty, budget > 0 {
                    let v = queue.removeFirst()
                    budget -= 1
                    if let sv = v as? UIScrollView, !(sv is SheetProxyScrollView), abs(sv.bounds.height - 240) < 1 {
                        link(o.panGestureRecognizer, waitsFor: sv.panGestureRecognizer, "zn")
                        break
                    }
                    queue += v.subviews
                }
            }
        default: break
        }
    }

    private static func link(_ outer: UIGestureRecognizer, waitsFor inner: UIGestureRecognizer, _ tag: String) {
        let key = ObjectIdentifier(outer)
        guard !linked.contains(key) else { return }
        linked.insert(key)
        outer.require(toFail: inner)
        links.append(tag)
    }
}

/// `-ZTronSheetContent zoom`: the zoom readout (`z*` fields) and the x range.
@MainActor
final class SheetZoomProbe {
    static let shared = SheetZoomProbe()
    private var zMax: CGFloat = 1, xMin: CGFloat = 0, xMax: CGFloat = 0
    private var zoom: CGFloat = 1, x: CGFloat = 0
    /// `SheetZoomGestures` callbacks (the proxy rows' stand-in for the library's pinch and double tap).
    var pinchChanges = 0, doubleTaps = 0

    func sample(_ state: ZTronScrollState?) {
        guard let state else { return }
        zoom = state.zoomScale; x = state.contentOffset.x
        zMax = max(zMax, zoom); xMin = min(xMin, x); xMax = max(xMax, x)
    }
    func reset() { zMax = zoom; xMin = x; xMax = x; pinchChanges = 0; doubleTaps = 0 }
    var summary: String {
        String(format: "z=%.2f zMax=%.2f zx=%ld zxMin=%ld zxMax=%ld", zoom, zMax, Int(x), Int(xMin), Int(xMax))
            + " zp=\(pinchChanges) zt=\(doubleTaps)"
    }
}

/// The proxy's zoom rows: `ztronScrollYieldsToSheet` masks the library's pinch and double tap too, where S3 keeps them
/// (design §5 item 4), so the demo attaches a SwiftUI pinch and double tap of its own that drive the public zoom API.
struct SheetZoomGestures: ViewModifier {
    let state: ZTronScrollState
    @State private var base: CGFloat = 1

    func body(content: Content) -> some View {
        content
            .simultaneousGesture(MagnificationGesture()
                .onChanged { s in
                    state.setZoomScale(min(4, max(1, base * s)), animated: false)
                    SheetZoomProbe.shared.pinchChanges += 1
                }
                .onEnded { _ in base = state.zoomScale })
            .simultaneousGesture(TapGesture(count: 2).onEnded {
                let to: CGFloat = state.zoomScale > 1.01 ? 1 : 2
                state.setZoomScale(to, animated: true)
                base = to
                SheetZoomProbe.shared.doubleTaps += 1
            })
    }
}

/// R2 (design §5 item 5): our release solver with UIKit's velocity; the proxy is held on our offset until it settles.
@MainActor
final class SheetReleaseR2: NSObject {
    static let shared = SheetReleaseR2()
    private weak var owner: SheetProxyProbe?
    private var motion: AxisMotion?
    private var link: CADisplayLink?
    private var topAtBegin: CGFloat = 0
    private var sheetMoved = false
    private(set) var releases = 0, zeroed = 0, settled = 0
    private var lastV: CGFloat = 0, lastEnd: CGFloat = 0

    func owns(_ p: SheetProxyProbe) -> Bool { motion != nil && owner === p }
    func noteBegin(_ p: SheetProxyProbe) {
        if owner === p { stop() }
        topAtBegin = SheetProbe.shared.sheetTop
        sheetMoved = false
    }
    /// Once per display frame while a drag runs: did the sheet move under the finger?
    func noteFrame(_ p: SheetProxyProbe) {
        guard let px = p.proxy, px.isTracking || px.isDragging else { return }
        if abs(SheetProbe.shared.sheetTop - topAtBegin) > 1 { sheetMoved = true }
    }

    func release(_ p: SheetProxyProbe, _ s: UIScrollView, velocity v: CGPoint, target t: UnsafeMutablePointer<CGPoint>) {
        // HDRSHEET-s1: the header's room needs R2 (UIKit would decelerate inside the room, not spring back).
        guard S1Args.release == "r2" || p.room != nil, p.state != nil else { return }
        releases += 1
        var vy = v.y * 1000
        let held = sheetMoved || abs(SheetProbe.shared.sheetTop - topAtBegin) > 1
        if held { vy = 0; zeroed += 1 }
        lastV = vy
        // HDRSHEET-s1: with the room, our top edge and our (banded) offset, not the proxy's.
        let minY = p.room?.edge ?? -s.adjustedContentInset.top
        let maxY = max(minY, s.contentSize.height - s.bounds.height + s.adjustedContentInset.bottom)
        let raw = held ? 0 : -s.panGestureRecognizer.velocity(in: s).y
        let ctx = ReleaseContext(origin: p.ours(fromProxy: s.contentOffset.y), velocity: vy,
                                 bounds: AxisBounds(min: minY, max: maxY), rubberBandVelocity: raw)
        let m = ReleaseSolver.resolve(ctx, at: CACurrentMediaTime())
        motion = m
        owner = p
        t.pointee = s.contentOffset
        DispatchQueue.main.async { s.setContentOffset(s.contentOffset, animated: false) }
        if link == nil {
            let l = CADisplayLink(target: self, selector: #selector(step))
            l.add(to: .main, forMode: .common)
            link = l
        }
        step()
    }

    @objc private func step() {
        guard let m = motion, let p = owner, let state = p.state else { stop(); return }
        let sample = m.sample(at: CACurrentMediaTime())
        state.setContentOffset(CGPoint(x: state.contentOffset.x, y: sample.position), animated: false)
        p.forceSync()
        if sample.isSettled { lastEnd = sample.position; settled += 1; stop() }
    }

    private func stop() {
        motion = nil
        link?.invalidate()
        link = nil
    }

    var summary: String { "r2.n=\(releases) r2.zero=\(zeroed) r2.done=\(settled) r2.v=\(Int(lastV)) r2.end=\(Int(lastEnd))" }
}

/// `-ZTronSheetOurRefresher`: UIKit's trigger on the proxy's refresh control starts our refresher.
@MainActor
final class SheetRefreshBridge: NSObject {
    static let shared = SheetRefreshBridge()
    weak var state: ZTronScrollState?
    private(set) var triggers = 0
    private(set) var holdMax: CGFloat = 0

    /// `-ZTronSheetRefresherKeep`: our adjusted top inset before our refresher's hold, mirrored to the proxy while UIKit's control
    /// refreshes (the control adds its own inset there).
    private(set) var keptTop: CGFloat?

    @objc func fire(_ rc: UIRefreshControl) {
        triggers += 1
        let keep = S1Args.refresherKeep
        if !keep { rc.endRefreshing() }
        guard let state else { return }
        SheetProbe.shared.refreshRuns += 1
        if keep { keptTop = state.adjustedContentInset.top }
        state.beginRefreshing(edge: .top)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            state.endRefreshing(edge: .top)
            if keep { rc.endRefreshing(); self.keptTop = nil }
        }
    }

    func sample() { if let state { holdMax = max(holdMax, state.adjustedContentInset.top) } }
    func reset() { triggers = 0; holdMax = state?.adjustedContentInset.top ?? 0 }
    var summary: String { "rf.trig=\(triggers) rf.holdMax=\(Int(holdMax))" }
}

/// Design §5 item 9: the last touch-down our viewport saw (from SwiftUI's hit-testing), and the proxy's use of it.
@MainActor
final class SheetOcclusion {
    static let shared = SheetOcclusion()
    private(set) var marks = 0, allowed = 0, refused = 0
    private var lastMark: CFTimeInterval = 0

    func mark() { marks += 1; lastMark = CACurrentMediaTime() }
    /// The proxy's pan may begin when our viewport saw this touch go down (within the last second).
    func allows() -> Bool {
        guard S1Args.occlusion != "none" else { return true }
        let ok = CACurrentMediaTime() - lastMark < 1.0
        if ok { allowed += 1; lastMark = 0 } else { refused += 1 }
        return ok
    }
    var summary: String { "oc=\(S1Args.occlusion) oc.mark=\(marks) oc.ok=\(allowed) oc.no=\(refused)" }
}

/// `repr` (18+): a recognizer SwiftUI hit-tests for our view; it notes the touch-down and fails at once.
final class SheetTouchMark: UIGestureRecognizer {
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        MainActor.assumeIsolated { SheetOcclusion.shared.mark() }
        state = .failed
    }
}

@available(iOS 18, *)
struct SheetTouchMarkRepresentable: UIGestureRecognizerRepresentable {
    func makeUIGestureRecognizer(context: Context) -> SheetTouchMark {
        let g = SheetTouchMark()
        g.cancelsTouchesInView = false
        g.delaysTouchesBegan = false
        return g
    }
}

/// The occlusion mark on the probed view.
struct SheetOcclusionMark: ViewModifier {
    @ViewBuilder func body(content: Content) -> some View {
        switch S1Args.occlusion {
        case "repr":
            if #available(iOS 18, *) { content.gesture(SheetTouchMarkRepresentable()) } else { content }
        case "press":
            content.simultaneousGesture(LongPressGesture(minimumDuration: 0, maximumDistance: 2).onEnded { _ in SheetOcclusion.shared.mark() })
        case "press2":
            // 17.5: `press` claims the touch at once (the proxy's pan is never asked, A1 / O5 / O6). A press that never completes
            // reports the touch-down (`onChanged`) without claiming it, as a Button's press does (K13 scrolls).
            content.simultaneousGesture(LongPressGesture(minimumDuration: 3600, maximumDistance: .infinity).onChanged { _ in SheetOcclusion.shared.mark() })
        default:
            content
        }
    }
}
#endif

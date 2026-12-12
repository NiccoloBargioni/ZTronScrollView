import SwiftUI
import UIKit
import ZTronScrollView

// D75 (M8b-s8 s10, design M8b-s8-d75 §8 step 7): `-ZTronScreen shortContent`, the "Short content" page. Content shorter
// than the viewport below a `.fixed(min: 64, max: 240)` scaling header, centred (`.defaultScrollAnchor(.center, for:
// .alignment)`; a zoomable view centres by default), with the three `fittingContent:` cases on a segmented picker
// (`short.fitting`: "Top" `.topAligned`, "Follows" `.headerFollows`, "Pinned" `.headerPinned`; a change is animated),
// the pull behaviour (`short.pull`: "Preserve" / "Stretch") and, with "Stretch", the `stretchContent:` picker
// (`header.stretchContent`). Rows: `short.add` / `short.remove` (animated, 0.5 s) and `short.addPlain` /
// `short.removePlain` (unanimated); `short.zoomable` toggles a zoomable variant (`zoomRange(1...4)`: pinch the rows).
// Launch arguments: `-ZTronShortFitting top|follows|pinned` (default follows), `-ZTronShortRows <n>` (default 5),
// `-ZTronShortPull preserve|stretch` (default preserve), `-ZTronShortZoomable 1`, `-ZTronStretchContent magnified|size`.
// The chrome's counters show `content.body` (only the inserted rows' own bodies run) and `header.builder` (a cold
// option change runs it once).
//
// D100 (`fittingScroll:`, design docs/design/M8b-s8-d100-collapse-fitting.md §5.8 / §6): `short.scroll` ("Bounce" /
// "Collapse" / "Anywhere": `.bounce`, `.collapse`, `.collapse(rest: .anywhere)`; an animated change, 0.5 s) and
// `short.collapse` ("Compress" / "Slide 1" / "Slide 0.5": `.compress`, `.slideBehind(parallax: 1)`,
// `.slideBehind(parallax: 0.5)`). Launch arguments: `-ZTronShortScroll bounce|collapse|anywhere|expanded` (default bounce),
// `-ZTronShortRest nearest|anywhere` (with collapse: the `rest:`), `-ZTronShortCollapse compress|slide1|slide<k>`
// (default compress; slide<k> = parallax k, e.g. slide0.5), `-ZTronShortSnap none|immediately|after|mid` (`snap:`, default
// none = `.disabled`; mid = `.immediately(at: [0, 0.5, 1])`), `-ZTronShortBounce automatic|basedOnSize|never`
// (`ztronScrollBounceBehavior(.basedOnSize, axes: .vertical)`; never = `state.bounces = false`), `-ZTronShortRefresher 0|1`
// (the `.system` refresher, default 1), `-ZTronShortBackdrop 0|1` (a slide's `backdrop:`, pure orange, default 0),
// `-ZTronShortMin <pt>` (the size's `min`, default 64), `-ZTronShortPosition 1` (a `ZTronScrollPosition` binding:
// `short.bottom` calls `scrollTo(edge: .bottom)` on it, `short.top` `scrollTo(edge: .top)`), `-ZTronShortRowHeight <pt>`
// (default 50). `short.refresh` calls `beginRefreshing()`, `short.endRefresh` `endRefreshing()`.
// The chrome's `stateInfo` (Info) also shows `lift`, `st` (stretch) and `omin` / `omax` (the geometry's minimum / maximum
// content offset, y).
// Native references (`-ZTronShortHost`): `native` = the same rows in a large-title `List` in a `NavigationStack`
// (`NavigationView` before 16; its transient collapse, T16 baseline a), `nativeScroll` = a SwiftUI `ScrollView` with a
// 240 pt header view above the same rows (T16 baseline b), `uikit` = G0 (Q11): a `UITableViewController` with
// `-ZTronShortRows` rows (3 by default there) and `prefersLargeTitles` in a `UINavigationController`; its `Info` button
// (`g0.info`) shows the navigation bar's height and the table's content offset in `g0.state`.

enum ShortDemo {
    static var host: String { HeaderDemo.argument("-ZTronShortHost", "ztron") }

    static var fittingScroll: ZTronHeaderFittingScroll {
        let arg = HeaderDemo.argument("-ZTronShortScroll", "bounce")
        if arg == "expanded" { return .collapse(rest: .expanded) }
        guard arg == "collapse" || arg == "anywhere" else { return .bounce }
        let anywhere = arg == "anywhere" || HeaderDemo.argument("-ZTronShortRest", "nearest") == "anywhere"
        return anywhere ? .collapse(rest: .anywhere) : .collapse
    }

    static let orange = Color(red: 1, green: 0.5, blue: 0)

    /// `-ZTronShortCurve 1` (D108): record every release's per-frame curve (`ShortCurveRecorder`).
    static var curve: Bool { HeaderDemo.argument("-ZTronShortCurve", "0") == "1" }

    static var backdrop: Bool { HeaderDemo.argument("-ZTronShortBackdrop", "0") == "1" }

    /// `compress`, `slide1`, `slide<k>`.
    static var collapseName: String { HeaderDemo.argument("-ZTronShortCollapse", "compress") }

    static func collapse(_ name: String) -> ZTronHeaderCollapseBehavior {
        guard name.hasPrefix("slide") else { return .compress }
        let k = Double(name.dropFirst(5)).map { CGFloat($0) } ?? 0.5
        return .slideBehind(parallax: k, backdrop: backdrop ? orange : nil)
    }

    static var snap: ZTronHeaderSnap {
        switch HeaderDemo.argument("-ZTronShortSnap", "none") {
        case "immediately": return .immediately()
        case "after": return .afterFinishAccelerating()
        case "mid": return .immediately(at: [0, 0.5, 1])
        default: return .disabled
        }
    }

    static var bounce: String { HeaderDemo.argument("-ZTronShortBounce", "automatic") }
    static var refresher: Bool { HeaderDemo.argument("-ZTronShortRefresher", "1") == "1" }
    static var minHeight: CGFloat { CGFloat(Double(HeaderDemo.argument("-ZTronShortMin", "64")) ?? 64) }
    static var usesPosition: Bool { HeaderDemo.argument("-ZTronShortPosition", "0") == "1" }
    static var rowHeight: CGFloat { CGFloat(Double(HeaderDemo.argument("-ZTronShortRowHeight", "50")) ?? 50) }
}

struct ShortContentScreen: View {
    var body: some View {
        switch ShortDemo.host {
        case "native": ShortNativeListScreen()
        case "nativeScroll": ShortNativeScrollScreen()
        case "uikit": ShortUIKitLargeTitleScreen().ignoresSafeArea()
        default: ShortZTronScreen()
        }
    }
}

struct ShortZTronScreen: View {
    @State private var state: ZTronScrollState = {
        let s = ZTronScrollState()
        if ShortDemo.bounce == "never" { s.bounces = false }
        return s
    }()
    @State private var info = ""
    @State private var snapshot: [String: Int] = [:]
    @State private var fitting: ZTronHeaderFittingContent = {
        switch HeaderDemo.argument("-ZTronShortFitting", "follows") {
        case "top": return .topAligned
        case "pinned": return .headerPinned
        default: return .headerFollows
        }
    }()
    @State private var stretch = HeaderDemo.argument("-ZTronShortPull", "preserve") == "stretch"
    @State private var stretchContent = HeaderDemo.stretchContent
    @State private var rows = Int(HeaderDemo.argument("-ZTronShortRows", "5")) ?? 5
    @State private var zoomable = HeaderDemo.argument("-ZTronShortZoomable", "0") == "1"
    @State private var scroll = ShortDemo.fittingScroll
    @State private var collapse = ShortDemo.collapseName
    @State private var position = ZTronScrollPosition()

    var body: some View {
        VStack(spacing: 4) {
            HeaderDemoChrome(state: state, info: $info, snapshot: $snapshot, below: AnyView(controls), infoHeight: 56)
            scroller
                .border(Color.gray)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("short.scroller")
        }
        .padding(.horizontal, 6)
        .onAppear { if ShortDemo.curve { recorder.start(state) } }
    }

    @State private var recorder = ShortCurveRecorder()

    private var controls: some View {
        VStack(spacing: 4) {
            Picker("Fitting", selection: $fitting.animation(.easeInOut(duration: 0.5))) {
                Text("Top").tag(ZTronHeaderFittingContent.topAligned)
                Text("Follows").tag(ZTronHeaderFittingContent.headerFollows)
                Text("Pinned").tag(ZTronHeaderFittingContent.headerPinned)
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("short.fitting")
            HStack(spacing: 8) {
                Picker("Pull", selection: $stretch) {
                    Text("Preserve").tag(false)
                    Text("Stretch").tag(true)
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 170)
                .accessibilityIdentifier("short.pull")
                if stretch { StretchContentPicker(value: $stretchContent) }
            }
            HStack(spacing: 6) {
                Picker("Scroll", selection: $scroll.animation(.easeInOut(duration: 0.5))) {
                    Text("Bounce").tag(ZTronHeaderFittingScroll.bounce)
                    Text("Collapse").tag(ZTronHeaderFittingScroll.collapse)
                    Text("Anywhere").tag(ZTronHeaderFittingScroll.collapse(rest: .anywhere))
                    Text("Expanded").tag(ZTronHeaderFittingScroll.collapse(rest: .expanded))
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("short.scroll")
                Picker("Collapse", selection: $collapse) {
                    Text("Compress").tag("compress")
                    Text("Slide 1").tag("slide1")
                    Text("Slide 0.5").tag("slide0.5")
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("short.collapse")
            }
            HStack(spacing: 10) {
                Button("Add") { withAnimation(.easeInOut(duration: 0.5)) { rows += 1 } }.accessibilityIdentifier("short.add")
                Button("Remove") { withAnimation(.easeInOut(duration: 0.5)) { rows = max(0, rows - 1) } }
                    .accessibilityIdentifier("short.remove")
                Button("Add plain") { rows += 1 }.accessibilityIdentifier("short.addPlain")
                Button("Remove plain") { rows = max(0, rows - 1) }.accessibilityIdentifier("short.removePlain")
                Toggle("Zoom", isOn: $zoomable).labelsHidden().accessibilityIdentifier("short.zoomable")
            }
            HStack(spacing: 10) {
                Button("Bottom") { position.scrollTo(edge: .bottom) }.accessibilityIdentifier("short.bottom")
                Button("Top") { position.scrollTo(edge: .top) }.accessibilityIdentifier("short.top")
                Button("Refresh") { state.beginRefreshing() }.accessibilityIdentifier("short.refresh")
                Button("End") { state.endRefreshing() }.accessibilityIdentifier("short.endRefresh")
            }
        }
    }

    private var scroller: some View {
        let rows = rows, height = ShortDemo.rowHeight
        var view = ZTronScrollView(.vertical, state: state) {
            VStack(spacing: 0) { ForEach(0..<rows, id: \.self) { HeaderRow(index: $0, height: height) } }
        }
        if zoomable { view = view.zoomRange(min: .absolute(1), max: .absolute(4)) }
        if ShortDemo.usesPosition { view = view.scrollPosition($position) }
        view = view.defaultScrollAnchor(.center, for: .alignment)
        // D113 A2: `-ZTronShortNoHeader 1` is the same page without a header (the no-header default path).
        if HeaderDemo.argument("-ZTronShortNoHeader", "0") != "1" {
            view = view
            .withScalingHeader(size: .fixed(min: ShortDemo.minHeight, max: 240), collapse: ShortDemo.collapse(collapse),
                               pull: stretch ? .stretch : .preserve, snap: ShortDemo.snap,
                               fade: .linear(to: .black, from: 0.4), fittingContent: fitting, fittingScroll: scroll,
                               stretchContent: stretchContent) { header in
                ShortContentHeader(header: header)
            }
        }
        if ShortDemo.refresher { view = view.refresher(style: .system) { await HeaderDemo.load() } }
        return Group {
            if ShortDemo.bounce == "basedOnSize" {
                view.ztronScrollBounceBehavior(.basedOnSize, axes: .vertical)
            } else {
                view
            }
        }
    }
}

/// The page's header: a gradient banner with a title and a symbol (text keeps its point size under `.keepTextSize`).
struct ShortContentHeader: View {
    let header: ZTronHeaderProxy

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            LinearGradient(colors: [.indigo, .teal], startPoint: .topLeading, endPoint: .bottomTrailing)
            HStack(spacing: 8) {
                Image(systemName: "text.alignleft")
                Text("Short content").font(.title2.bold())
            }
            .foregroundColor(.white)
            .padding(12)
            HeaderBox()
            HeaderProbe(header: header)
        }
        // `.contain`: an identifier on a plain container would replace its children's (`header.box` would read `short.header`).
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("short.header")
    }
}

// MARK: Native references (D100 §6: T16 baselines a / b, G0)

/// `-ZTronShortHost native`: the same rows in a large-title `List` (a native header that collapses transiently).
struct ShortNativeListScreen: View {
    private let rows = Int(HeaderDemo.argument("-ZTronShortRows", "5")) ?? 5

    var body: some View {
        if #available(iOS 16, *) {
            NavigationStack { list }
        } else {
            NavigationView { list }.navigationViewStyle(.stack)
        }
    }

    private var list: some View {
        List {
            ForEach(0..<rows, id: \.self) { HeaderRow(index: $0) }
        }
        .listStyle(.plain)
        .navigationTitle("Short content")
        .accessibilityIdentifier("short.scroller")
    }
}

/// `-ZTronShortHost nativeScroll`: a SwiftUI `ScrollView` with a 240 pt header view above the same rows (it rubber-bands).
struct ShortNativeScrollScreen: View {
    private let rows = Int(HeaderDemo.argument("-ZTronShortRows", "5")) ?? 5

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                LinearGradient(colors: [.indigo, .teal], startPoint: .topLeading, endPoint: .bottomTrailing)
                    .frame(height: 240)
                ForEach(0..<rows, id: \.self) { HeaderRow(index: $0) }
            }
        }
        .border(Color.gray)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("short.scroller")
        .padding(.horizontal, 6)
    }
}

/// G0 (Q11, for the docs only): UIKit's own large title over a table that fits (`-ZTronShortRows`, default 3).
struct ShortUIKitLargeTitleScreen: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> UINavigationController {
        let table = ShortG0TableController(rows: Int(HeaderDemo.argument("-ZTronShortRows", "3")) ?? 3)
        let nav = UINavigationController(rootViewController: table)
        // `-ZTronG0Large 0` (D108, G0b): the same table without the large title, a plain UIScrollView bounce control.
        nav.navigationBar.prefersLargeTitles = HeaderDemo.argument("-ZTronG0Large", "1") == "1"
        if !nav.navigationBar.prefersLargeTitles { table.tableView.alwaysBounceVertical = true }
        return nav
    }

    func updateUIViewController(_ controller: UINavigationController, context: Context) {}
}

final class ShortG0TableController: UITableViewController {
    private let rows: Int
    private let label = UILabel()

    init(rows: Int) {
        self.rows = rows
        super.init(style: .plain)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Short content"
        navigationItem.largeTitleDisplayMode = .always
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "row")
        tableView.accessibilityIdentifier = "short.scroller"
        let info = UIBarButtonItem(title: "Info", style: .plain, target: self, action: #selector(readout))
        info.accessibilityIdentifier = "g0.info"
        navigationItem.rightBarButtonItem = info
        label.accessibilityIdentifier = "g0.state"
        label.font = .preferredFont(forTextStyle: .caption2)
        label.numberOfLines = 0
        label.frame = CGRect(x: 0, y: 0, width: 300, height: 30)
        tableView.tableFooterView = label
        // D113 (item 94, G0c): `-ZTronG0Refresh 1` adds a `UIRefreshControl` (ends after 1 s) beside the large title.
        if HeaderDemo.argument("-ZTronG0Refresh", "0") == "1" {
            let control = UIRefreshControl()
            control.addAction(UIAction { [weak control] _ in
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { control?.endRefreshing() }
            }, for: .valueChanged)
            refreshControl = control
        }
    }

    /// G0's trackers since the last readout: the largest content offset (the rubber band's peak) and the smallest bar
    /// height (the large title's transient collapse) seen by KVO, and the offset and pan velocity at the last lift.
    private var maxY = -CGFloat.greatestFiniteMagnitude
    private var minBar = CGFloat.greatestFiniteMagnitude
    private var lift = "none"
    private var watch: NSKeyValueObservation?

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard watch == nil else { return }
        watch = tableView.observe(\.contentOffset, options: [.new]) { [weak self] table, _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.maxY = max(self.maxY, table.contentOffset.y)
                if let h = self.navigationController?.navigationBar.frame.height { self.minBar = min(self.minBar, h) }
            }
        }
        tableView.panGestureRecognizer.addTarget(self, action: #selector(pan(_:)))
    }

    @objc private func pan(_ pan: UIPanGestureRecognizer) {
        guard pan.state == .ended || pan.state == .cancelled else { return }
        lift = String(format: "%.1f@%.0f", tableView.contentOffset.y, pan.velocity(in: tableView).y)
        startRecording()
    }

    // G0b (D108, item 68): `-ZTronG0Overflow <pt>` sizes the table footer so the content's own range
    // `contentSize + adjustedInset.bottom - bounds + adjustedInset.top` is that many points (after the first layout with the
    // bar expanded), and every lift records the release's per-frame curve (`CADisplayLink`, demo only): time since the lift,
    // offset and bar height per frame until it holds still for 10 frames (or 2.5 s). Shown in `g0.state`'s value as `curve=`.
    private var overflowApplied = false
    private var link: CADisplayLink?
    private var samples: [(t: Double, y: CGFloat, bar: CGFloat)] = []
    private var liftTime = 0.0
    private var curve = ""

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        guard !overflowApplied, let target = Double(HeaderDemo.argument("-ZTronG0Overflow", "")),
              tableView.bounds.height > 0, (navigationController?.navigationBar.frame.height ?? 0) > 60 else { return }
        overflowApplied = true
        let inset = tableView.adjustedContentInset
        let n0 = tableView.contentSize.height + inset.bottom - tableView.bounds.height + inset.top
        let h = max(0, label.frame.height + CGFloat(target) - n0)
        label.frame = CGRect(x: 0, y: 0, width: 300, height: h)
        tableView.tableFooterView = label
    }

    private func startRecording() {
        link?.invalidate()
        samples = []
        liftTime = CACurrentMediaTime()
        let l = CADisplayLink(target: self, selector: #selector(tick))
        l.add(to: .main, forMode: .common)
        link = l
        record()
    }

    private func record() {
        samples.append((CACurrentMediaTime() - liftTime, tableView.contentOffset.y,
                        navigationController?.navigationBar.frame.height ?? 0))
    }

    @objc private func tick() {
        record()
        let still = samples.count > 10 && samples.suffix(10).allSatisfy { abs($0.y - samples.last!.y) < 0.01 }
        guard still || samples.last!.t > 2.5 else { return }
        link?.invalidate(); link = nil
        // settle = the last frame more than 0.5 pt from the final offset
        let end = samples.last!.y
        let settle = samples.last { abs($0.y - end) > 0.5 }?.t ?? 0
        let body = samples.enumerated().filter { $0.offset % 2 == 0 }
            .map { String(format: "%.3f:%.1f:%.1f", $0.element.t, $0.element.y, $0.element.bar) }.joined(separator: ",")
        curve = String(format: "settle=%.3f n=%d [%@]", settle, samples.count, body)
    }

    @objc private func readout() {
        let bar = navigationController?.navigationBar.frame ?? .zero
        let s = String(format: "bar=%.1f y=%.1f top=%.1f ymax=%.1f barmin=%.1f ch=%.1f bh=%.1f lift=%@", bar.height,
                       tableView.contentOffset.y, tableView.adjustedContentInset.top, maxY, minBar,
                       tableView.contentSize.height, tableView.bounds.height, lift)
        label.text = s
        label.accessibilityValue = curve.isEmpty ? s : s + " curve=" + curve
        maxY = tableView.contentOffset.y; minBar = bar.height; lift = "none"; curve = ""
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { rows }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "row", for: indexPath)
        cell.textLabel?.text = "Row \(indexPath.row)"
        cell.accessibilityIdentifier = "header.row.\(indexPath.row)"
        return cell
    }
}

/// D108 (`-ZTronShortCurve 1`, demo only): the ZTron page's counterpart of G0b's recorder. A `CADisplayLink` samples the
/// state's offset and the drawn header height each frame; from every lift (the phase leaving `.interacting`) it records the
/// time since the lift, offset and header height until they hold still for 10 frames (or 2.5 s) and publishes
/// `settle=<s> n=<frames> [t:y:h,...]` (every second frame) as `HeaderDemo.curve` (read by `Info`, `curve=`). It writes no
/// state the page observes: nothing re-renders.
@MainActor
final class ShortCurveRecorder: NSObject {
    private var link: CADisplayLink?
    private weak var state: ZTronScrollState?
    private var wasDragging = false
    private var recording = false
    private var origin = 0.0
    private var samples: [(t: Double, y: CGFloat, h: CGFloat)] = []

    func start(_ state: ZTronScrollState) {
        guard link == nil else { return }
        self.state = state
        let l = CADisplayLink(target: self, selector: #selector(tick))
        l.add(to: .main, forMode: .common)
        link = l
    }

    @objc private func tick() {
        guard let state else { return }
        let dragging = state.phase == .interacting
        if wasDragging, !dragging {
            recording = true
            origin = CACurrentMediaTime()
            samples = []
            HeaderDemo.curve = ""
        }
        wasDragging = dragging
        guard recording else { return }
        samples.append((CACurrentMediaTime() - origin, state.contentOffset.y, state.headerGeometry?.height ?? 0))
        let last = samples.last!
        let still = samples.count > 10 && samples.suffix(10).allSatisfy { abs($0.y - last.y) < 0.01 }
        guard still || last.t > 2.5 else { return }
        recording = false
        let settle = samples.last { abs($0.y - last.y) > 0.5 }?.t ?? 0
        let body = samples.enumerated().filter { $0.offset % 2 == 0 }
            .map { String(format: "%.3f:%.1f:%.1f", $0.element.t, $0.element.y, $0.element.h) }.joined(separator: ",")
        HeaderDemo.curve = String(format: "settle=%.3f n=%d [%@]", settle, samples.count, body)
    }
}

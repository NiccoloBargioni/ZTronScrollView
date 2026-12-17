import Foundation
import SwiftUI
import Testing
import ZTronScrollPhysics
@testable import ZTronScrollView
#if canImport(UIKit) && os(iOS)
import UIKit

// PICKER-s4 R0 (open items 37-39, PICKER-default-on.md §1 / §5): why `Picker(.wheel)` loses its pick on 18.5+ with
// `ztronScrollPickersAbsorbDrags` off while `DatePicker(.wheel)` keeps its date. Suspect: the content gate (`TransformHost`'s
// `.disabled` / `allowsHitTesting(false)` while a drag is recognized). Each test puts the wheel's UIKit view on row 2 (the date
// wheel on 2026-05-15) without a delegate call, as in mid-spin (the bindings stay at 0 / 2026-03-15), then closes and opens the
// gate, or applies one of its means without ZTron, and prints one `R0 ` line per reading. The spin tests move the wheel's table
// instead (2.4 rows, unsnapped, as a finger leaves it). Only the set-up is asserted: the readings are diagnostic (row 0 / pY 0
// after a flip = SwiftUI selected the bound row again; row 2 = it did not). First read on 2026-12-17 on 17.5 / 18.5 / 26.5 / 27.0.
//
// Line fields: row / bound = the picker's `selectedRow` / its binding; pUIE = the picker's `isUserInteractionEnabled`; date /
// dBound = the date wheel's date / its binding; dEn / dUIE = its `isEnabled` / `isUserInteractionEnabled`; gate = evaluations of
// the gate with `.disabled` on (DEBUG counter). Then: lock = what the gate applies now (dis = disabled + hits, hit = hits only,
// open); ph / y = phase and content offset; pSame / dSame = the view found is the one moved (0 = SwiftUI replaced it); nP = wheel
// pickers found; pAnc / dAnc = every ancestor up to the window takes touches; pPan / dPan = every scroll view in the view scrolls, its
// pan enabled (0 at rest on every OS: the wheels hold passive tables); pHit / dHit = the window's hit test at the view's center
// lands in it; body = content body evaluations; txt = a text input is edited (must be 0: it swaps the gate's means); pY = the
// wheel's table offset from row 0's.

@MainActor
final class PickerGateModel: ObservableObject {
    static let start = Calendar.current.date(from: DateComponents(year: 2026, month: 3, day: 15, hour: 12)) ?? Date(timeIntervalSince1970: 0)
    static let moved = Calendar.current.date(from: DateComponents(year: 2026, month: 5, day: 15, hour: 12)) ?? Date(timeIntervalSince1970: 0)
    @Published var pick = 0
    @Published var date = PickerGateModel.start
    /// Shown by the Button: changing it re-runs the content body without touching the pickers' bindings.
    @Published var label = "a"
    var taps = 0
}

/// The plain (no ZTron) hosts' switch, outside the content so flipping it re-runs no content body.
@MainActor
final class PickerGateSwitch: ObservableObject {
    @Published var off = false
}

/// `DatePicker(.wheel)`, `Picker(.wheel)` (10 rows), a Button and fillers.
struct PickerGateContent: View {
    @ObservedObject var model: PickerGateModel
    let counts: BodyCount
    let fillers: Int

    var body: some View {
        counts.bodies += 1
        return VStack(spacing: 14) {
            Button("Tap \(model.label)") { model.taps += 1 }.frame(height: 44)
            DatePicker("Wheel", selection: $model.date, displayedComponents: .date)
                .datePickerStyle(.wheel)
                .labelsHidden()
            Picker("Pick", selection: $model.pick) {
                ForEach(0..<10, id: \.self) { Text("Item \($0)").tag($0) }
            }
            .pickerStyle(.wheel)
            .labelsHidden()
            .frame(height: 150)
            .clipped()
            ForEach(0..<fillers, id: \.self) { Text("Filler \($0)").frame(maxWidth: .infinity).padding(.vertical, 10) }
        }
        .padding(.horizontal, 12)
    }
}

/// The plain controls: one means of the gate, or an unrelated update, switched by `sw.off`.
enum PickerGatePlainMode: String {
    case disabled, hitTesting, tint, gate, rerun
}

struct PickerGatePlainHost: View {
    @ObservedObject var sw: PickerGateSwitch
    let model: PickerGateModel
    let counts: BodyCount
    let mode: PickerGatePlainMode

    var body: some View {
        let content = PickerGateContent(model: model, counts: counts, fillers: 4)
        switch mode {
        case .disabled: content.disabled(sw.off)
        case .hitTesting: content.allowsHitTesting(!sw.off)
        case .tint: content.tint(sw.off ? .red : .blue)
        case .gate: content.modifier(ContentGate(lock: sw.off ? ContentLock(blocksHits: true, disables: true) : .open))
        case .rerun: content
        }
    }
}

/// One hosted window, its model and the wheels' UIKit views as first found.
@MainActor
final class PickerGateRig {
    let test: String
    let path: OSPath?
    let window: UIWindow
    let model: PickerGateModel
    let sw: PickerGateSwitch
    let counts: BodyCount
    let state: ZTronScrollState?
    let mode: PickerGatePlainMode?
    let picker: UIPickerView
    let datePicker: UIDatePicker
    /// The wheel's scrolling table (the scroll view a finger drives) and its offset at row 0.
    let wheel: UIScrollView?
    let wheelRest: CGFloat

    private static let day: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    private init(test: String, path: OSPath?, window: UIWindow, model: PickerGateModel, sw: PickerGateSwitch, counts: BodyCount,
                 state: ZTronScrollState?, mode: PickerGatePlainMode?) throws {
        self.test = test
        self.path = path
        self.window = window
        self.model = model
        self.sw = sw
        self.counts = counts
        self.state = state
        self.mode = mode
        let found = Self.wheels(in: window)
        picker = try #require(found.pickers.first, "no Picker(.wheel) UIPickerView in \(test)")
        datePicker = try #require(found.dates.first, "no UIDatePicker in \(test)")
        wheel = Self.activeScrollView(in: picker)
        wheelRest = wheel?.contentOffset.y ?? 0
    }

    static func makeWindow() -> UIWindow { UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874)) }

    /// The wheels inside a vertical `ZTronScrollView` (20 fillers: it can scroll).
    static func ztron(_ path: OSPath, _ test: String) throws -> PickerGateRig {
        ZTronRenderCounters.reset()
        let model = PickerGateModel(), counts = BodyCount(), sw = PickerGateSwitch()
        let s = makeState(path)
        let w = withOSPath(path) {
            host(ZTronScrollView(.vertical, state: s) { PickerGateContent(model: model, counts: counts, fillers: 20) }, in: makeWindow())
        }
        pump(0.5)
        return try PickerGateRig(test: test, path: path, window: w, model: model, sw: sw, counts: counts, state: s, mode: nil)
    }

    /// The wheels without ZTron, under one plain means.
    static func plain(_ mode: PickerGatePlainMode, _ test: String) throws -> PickerGateRig {
        ZTronRenderCounters.reset()
        let model = PickerGateModel(), counts = BodyCount(), sw = PickerGateSwitch()
        let w = host(PickerGatePlainHost(sw: sw, model: model, counts: counts, mode: mode), in: makeWindow())
        pump(0.5)
        return try PickerGateRig(test: test, path: nil, window: w, model: model, sw: sw, counts: counts, state: nil, mode: mode)
    }

    /// `Picker`'s UIPickerView = one with no UIDatePicker ancestor (a UIDatePicker holds its own UIPickerView subclass).
    static func wheels(in root: UIView) -> (pickers: [UIPickerView], dates: [UIDatePicker]) {
        var pickers: [UIPickerView] = [], dates: [UIDatePicker] = []
        func walk(_ v: UIView, inDate: Bool) {
            if let d = v as? UIDatePicker { dates.append(d) }
            if let p = v as? UIPickerView, !inDate { pickers.append(p) }
            let below = inDate || v is UIDatePicker
            v.subviews.forEach { walk($0, inDate: below) }
        }
        walk(root, inDate: false)
        return (pickers, dates)
    }

    // MARK: Actions

    /// Mid-spin: the wheels' UIKit views move, their bindings do not (no delegate call, no valueChanged).
    func move() {
        picker.selectRow(2, inComponent: 0, animated: false)
        datePicker.setDate(PickerGateModel.moved, animated: false)
        #expect(picker.selectedRow(inComponent: 0) == 2, "selectRow moved the picker")
        #expect(model.pick == 0, "selectRow sends no delegate call")
    }

    /// A recognized drag: finger down, then the drag (the gate disables the content and blocks its hits).
    func close() {
        guard let state else { return }
        state.beginTracking()
        state.beginDragging()
    }

    /// The lift without a fling (the gate opens).
    func open() { state?.endTracking() }

    /// A release with velocity: the content moves 100 pt without a finger (the gate blocks hits only).
    func decelerate() {
        guard let state else { return }
        let t = state.now(), y = state.contentOffset.y
        state.beginDeceleration(x: .rest(position: state.contentOffset.x), y: .spring(CriticalSpring(origin: y, target: y + 100), start: t),
                                at: t)
    }

    /// A finger mid-drag: the wheel's table scrolls about 2.4 rows, unsnapped, with no selection call (as the table's pan does).
    func spin() {
        #expect(self.wheel != nil, "no scrolling table in the picker")
        self.wheel?.contentOffset.y = wheelRest + 2.4 * picker.rowSize(forComponent: 0).height
    }

    /// The first scroll view under `v` that a finger can drive (the picker's other tables follow it).
    static func activeScrollView(in v: UIView) -> UIScrollView? {
        if let s = v as? UIScrollView, s.isScrollEnabled, s.panGestureRecognizer.isEnabled, s.isUserInteractionEnabled { return s }
        for sub in v.subviews { if let s = activeScrollView(in: sub) { return s } }
        return nil
    }

    func finish() { unhost(window) }

    // MARK: Reading

    func read(_ stage: String) {
        let found = Self.wheels(in: window)
        let p = found.pickers.first, d = found.dates.first
        let os = UIDevice.current.systemVersion
        let pathLabel = path.map { $0 == .preferred ? "pref" : "forced" } ?? "plain"
        var gate = 0
        #if DEBUG
        gate = ZTronRenderCounters.value("gate.disabled")
        #endif
        let lock: String
        if let state {
            let l = ContentGatePolicy.lock(phase: state.phase, isTracking: state.storage.isTracking,
                                           isDragging: state.storage.isDragging, isEditingText: TextEditingMonitor.shared.isEditing)
            lock = l.disables ? "dis" : l.blocksHits ? "hit" : l.shields ? "shield" : "open"
        } else {
            lock = sw.off ? (mode?.rawValue ?? "off") : "open"
        }
        var line = "R0 os=\(os) path=\(pathLabel) test=\(test) stage=\(stage)"
        line += " row=\(p.map { $0.selectedRow(inComponent: 0) } ?? -1) bound=\(model.pick) pUIE=\(Self.bit(p?.isUserInteractionEnabled))"
        line += " date=\(d.map { Self.day.string(from: $0.date) } ?? "nil") dBound=\(Self.day.string(from: model.date))"
        line += " dEn=\(Self.bit(d?.isEnabled)) dUIE=\(Self.bit(d?.isUserInteractionEnabled)) gate=\(gate)"
        line += " lock=\(lock) ph=\(state.map { "\($0.phase)" } ?? "-") y=\(state.map { "\(Int($0.contentOffset.y.rounded()))" } ?? "-")"
        line += " pSame=\(Self.bit(p.map { $0 === picker })) dSame=\(Self.bit(d.map { $0 === datePicker })) nP=\(found.pickers.count)"
        line += " pAnc=\(Self.bit(p.map(ancestorsTakeTouches))) dAnc=\(Self.bit(d.map(ancestorsTakeTouches)))"
        line += " pPan=\(Self.bit(p.map(Self.recognizersEnabled))) dPan=\(Self.bit(d.map(Self.recognizersEnabled)))"
        line += " pHit=\(Self.bit(p.map(hitLands))) dHit=\(Self.bit(d.map(hitLands)))"
        line += " body=\(counts.bodies) txt=\(Self.bit(TextEditingMonitor.shared.isEditing))"
        line += " pY=\(wheel.map { "\(Int(($0.contentOffset.y - wheelRest).rounded()))" } ?? "-")"
        print(line)
    }

    private static func bit(_ b: Bool?) -> String { b.map { $0 ? "1" : "0" } ?? "-" }

    private func ancestorsTakeTouches(_ v: UIView) -> Bool {
        var next = v.superview
        while let s = next, s !== window {
            if !s.isUserInteractionEnabled || s.isHidden { return false }
            next = s.superview
        }
        return true
    }

    /// The wheel's own spin: every scroll view in it scrolls and its pan is enabled (other recognizers are off by design).
    private static func recognizersEnabled(_ v: UIView) -> Bool {
        if let s = v as? UIScrollView, !s.isScrollEnabled || !s.panGestureRecognizer.isEnabled || !s.isUserInteractionEnabled {
            return false
        }
        return v.subviews.allSatisfy(recognizersEnabled)
    }

    private func hitLands(_ v: UIView) -> Bool {
        let center = v.convert(CGPoint(x: v.bounds.midX, y: v.bounds.midY), to: window)
        var hit = window.hitTest(center, with: nil)
        while let h = hit {
            if h === v { return true }
            hit = h.superview
        }
        return false
    }
}

/// R0's scenarios. ZTron ones drive the gate through the state hooks the pan coordinator calls (`TransformHost` reads only the
/// state); plain ones apply one means of the gate without ZTron.
/// Opt-in (PICKER-s4 fix round): a diagnostic that asserts only its set-up, about 40 s, and hosts inside `withOSPath` (the
/// AvailabilityTests race, ITEM99-s1 K4), so the full unit run skips it. Run it with
/// `TEST_RUNNER_ZS_DIAG=1 ZS_DEST='platform=iOS Simulator,id=<udid>' scripts/test.sh -only-testing:ZTronScrollViewTests/PickerGateCauseTests`
/// (xcodebuild passes `TEST_RUNNER_ZS_DIAG` to the test process as `ZS_DIAG`).
@MainActor
@Suite(.serialized, .claimHooks, .enabled(if: ProcessInfo.processInfo.environment["ZS_DIAG"] == "1", "diagnostic: set ZS_DIAG=1"))
struct PickerGateCauseTests {
    /// No route override and no candidate window: nothing reads `UIApplication.shared` (as `PickerAbsorbModifierTests`).
    init() {
        ControlClaimRoutePolicy.override = nil
        ViewWindowFinder.sceneSource = { [] }
    }

    // MARK: ZTron

    /// 1. Mid-spin, a drag is recognized (gate closes), held, then lifted (gate opens).
    @Test(arguments: OSPath.allCases) func zCloseThenOpen(path: OSPath) throws {
        let r = try PickerGateRig.ztron(path, "zCloseThenOpen")
        r.move(); pump(0.1); r.read("moved")
        r.close(); pump(0.3); r.read("closed")
        pump(0.3); r.read("held")
        r.open(); pump(0.3); r.read("opened")
        pump(0.5); r.read("after")
        r.finish()
    }

    /// 2. Closing alone: the gate closes at rest, the wheels move while it is closed, then it opens.
    @Test(arguments: OSPath.allCases) func zOpenOnly(path: OSPath) throws {
        let r = try PickerGateRig.ztron(path, "zOpenOnly")
        r.close(); pump(0.3); r.read("closedEmpty")
        r.move(); pump(0.3); r.read("movedWhileClosed")
        r.open(); pump(0.3); r.read("opened")
        pump(0.5); r.read("after")
        r.finish()
    }

    /// 3. Mid-spin, a drag is recognized, then released with velocity: `.disabled` drops, hits stay blocked until it settles.
    @Test(arguments: OSPath.allCases) func zDecelerate(path: OSPath) throws {
        let r = try PickerGateRig.ztron(path, "zDecelerate")
        r.move(); pump(0.1); r.read("moved")
        r.close(); pump(0.3); r.read("closed")
        r.decelerate(); pump(0.1); r.read("decelerating")
        pump(1.5); r.read("settled")
        r.finish()
    }

    /// 3b. Hits blocked without `.disabled`: a deceleration from rest (no drag), the content moves 100 pt without a finger.
    @Test(arguments: OSPath.allCases) func zHitsOnly(path: OSPath) throws {
        let r = try PickerGateRig.ztron(path, "zHitsOnly")
        r.move(); pump(0.1); r.read("moved")
        r.decelerate(); pump(0.1); r.read("decelerating")
        pump(1.5); r.read("settled")
        r.finish()
    }

    /// 4. The content moves with no drag state at all (gate open throughout).
    @Test(arguments: OSPath.allCases) func zContentMovesAlone(path: OSPath) throws {
        let r = try PickerGateRig.ztron(path, "zContentMovesAlone")
        r.move(); pump(0.1); r.read("moved")
        r.state?.setContentOffset(CGPoint(x: 0, y: 60), animated: false); pump(0.3); r.read("offset60")
        pump(0.5); r.read("after")
        r.finish()
    }

    /// A21: close and open in the same run-loop turn (SwiftUI may never apply the closed gate).
    @Test(arguments: OSPath.allCases) func zFlipSameTurn(path: OSPath) throws {
        let r = try PickerGateRig.ztron(path, "zFlipSameTurn")
        r.move(); pump(0.1); r.read("moved")
        r.close(); r.open(); pump(0.3); r.read("flipped")
        r.finish()
    }

    /// A21: the gate closed for about one frame.
    @Test(arguments: OSPath.allCases) func zFlipOneFrame(path: OSPath) throws {
        let r = try PickerGateRig.ztron(path, "zFlipOneFrame")
        r.move(); pump(0.1); r.read("moved")
        r.close(); pump(1.0 / 60); r.read("closedOneFrame")
        r.open(); pump(0.3); r.read("opened")
        r.finish()
    }

    /// Mid-drag as a finger leaves it: the wheel's table scrolled 2.4 rows, no selection call (`selectedRow` may still say 0 =
    /// the binding). pY back at 0 after a flip = SwiftUI selected the bound row although `selectedRow` already equalled it.
    @Test(arguments: OSPath.allCases) func zSpinCloseThenOpen(path: OSPath) throws {
        let r = try PickerGateRig.ztron(path, "zSpinCloseThenOpen")
        r.spin(); pump(0.1); r.read("spun")
        r.close(); pump(0.3); r.read("closed")
        r.spin(); pump(0.1); r.read("spunWhileClosed")
        r.open(); pump(0.3); r.read("opened")
        r.finish()
    }

    // MARK: Plain (no ZTron)

    /// The same finger-like spin under `.disabled` alone, and under an unrelated environment change.
    @Test(arguments: [PickerGatePlainMode.disabled, .tint]) func plainSpin(mode: PickerGatePlainMode) throws {
        let r = try PickerGateRig.plain(mode, "plainSpin-\(mode.rawValue)")
        r.spin(); pump(0.1); r.read("spun")
        r.sw.off = true; pump(0.3); r.read("off")
        r.spin(); pump(0.1); r.read("spunWhileOff")
        r.sw.off = false; pump(0.3); r.read("on")
        r.finish()
    }

    private func plain(_ mode: PickerGatePlainMode, _ test: String) throws {
        let r = try PickerGateRig.plain(mode, test)
        r.move(); pump(0.1); r.read("moved")
        if mode == .rerun { r.model.label = "b" } else { r.sw.off = true }
        pump(0.3); r.read("off")
        if mode == .rerun { r.model.label = "c" } else { r.sw.off = false }
        pump(0.3); r.read("on")
        r.finish()
    }

    /// 5. `.disabled` alone.
    @Test func plainDisabled() throws { try plain(.disabled, "plainDisabled") }

    /// 6. `allowsHitTesting` alone.
    @Test func plainHitTesting() throws { try plain(.hitTesting, "plainHitTesting") }

    /// 7. An unrelated environment change (`.tint`) that reaches the controls.
    @Test func plainEnvOnly() throws { try plain(.tint, "plainEnvOnly") }

    /// 8. The gate's own modifier (`ContentGate`: hits blocked + disabled + the never-beginning mask gesture), without ZTron.
    @Test func plainContentGate() throws { try plain(.gate, "plainContentGate") }

    /// 9. The content body re-runs (the Button's label changes), the pickers' bindings do not.
    @Test func plainContentRerun() throws { try plain(.rerun, "plainContentRerun") }
}
#endif

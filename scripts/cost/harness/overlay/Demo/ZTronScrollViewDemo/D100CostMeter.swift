import SwiftUI
import QuartzCore
import UIKit
import MachO
import os

// d100-ui2 SCRATCH (never committed; T16 cost harness). `-ZTronD100Busy <start>,<max>[,<tail>[,<gestures>]]`: main-thread busy
// time per display frame (run-loop observers: after-waiting at the lowest order to before-waiting at the highest), closed by a
// CADisplayLink, from <start> s after the app's init for at most <max> s, or until <tail> s (default 1.4) after the lift of
// the <gestures>-th touch (default 1: a program of several gestures names its count, their gaps are longer than the tail).
// A swizzled UIApplication.sendEvent stamps the touches (down, slop = first move >= 10 pt from the down point,
// up) of every gesture of the launch. Lines appended to <tmp>/busy.log: `RUN <label> <args>`,
// `BUSY t=<CACurrentMediaTime> dt=<ms> busy=<ms> cpu=<ms> ev=<touch events delivered in the frame>
// [ins=<millions of instructions> cyc=<millions of cycles>] [mi= mc= l0i= l0c= l0t= l1t=]`, `TOUCH down|slop|up t=`, `NOTE <key>=<value> ...` (what the
// floor pages counted, `CostNotes`), `AX start=<n> end=<n>` (loaded accessibility images: AXRuntime / *.axbundle),
// `LOAD start=<1-min> end=<1-min>`.
//
// Stage 0 of docs/design/COST-native-parity.md: the rows are kept as numbers and formatted at the end; `ins` / `cyc` are the
// WHOLE PROCESS's retired instructions and cycles in the frame (`proc_pid_rusage(RUSAGE_INFO_V4)`, looked up by name: the iOS
// SDK ships its result type and not its declaration; decision 7, kit only), absent where the call fails; `mi` / `mc` are the
// MAIN THREAD's own (`proc_pidinfo`, PROC_PIDTHREADCOUNTS): the work the busy time is spent on, in a unit that does not
// move with the host's load, and without the other threads' work that `ins` carries; `l0i` / `l0c` are the part of `mi` / `mc`
// retired on the host's core type 0 and `l0t` / `l1t` the thread's CPU ms on core types 0 and 1 (the kernel keeps a thread's
// counters per core type; `hw.perflevel0.name` names type 0: on an M3, the performance cores), so a frame's row says which
// kind of core it ran on (design 2.7, R11); `NOTE perf.levels=<n>` is the number of core types; the touches also
// post Points of Interest signposts, so a time profile recorded over a run can be cut by phase. `-ZTronCostSample <hz>` runs
// the kit's own stack sampler of the main thread over the meter's window (`CostSampler`; attribution runs only).
@MainActor final class D100BusyMeter: NSObject {
    static let shared = D100BusyMeter()
    private struct Row { var t, dt, busy, cpu: Double; var ev: Int; var ins, cyc, mi, mc, l0i, l0c, l0t, l1t: UInt64 }
    private typealias ThreadCounts = (ins: UInt64, cyc: UInt64, l0i: UInt64, l0c: UInt64, l0t: UInt64, l1t: UInt64)
    private var link: CADisplayLink?
    private var hardEnd: CFTimeInterval = 0
    private var softEnd: CFTimeInterval = .infinity
    private var tail: CFTimeInterval = 1.4
    private var expected = 1
    private var lifts = 0
    private var wake: CFTimeInterval = 0
    private var busy: CFTimeInterval = 0
    private var cpu: UInt64 = 0
    private var cpuWake: UInt64 = 0
    private var last: CFTimeInterval = 0
    private var events = 0
    private var counters: (ins: UInt64, cyc: UInt64)?
    private var mainCounters: ThreadCounts?
    private var mainThread: UInt64 = 0
    private var perfLevels = 0
    /// One mach tick in ms: the kernel's per-core-type CPU times are in ticks.
    private static let tickMs: Double = {
        var tb = mach_timebase_info_data_t()
        mach_timebase_info(&tb)
        return Double(tb.numer) / Double(max(1, tb.denom)) / 1e6
    }()
    private let scratch = UnsafeMutablePointer<UInt64>.allocate(capacity: 21)   // proc_threadcounts: 8 bytes, then 5 counters per core type
    private var rows = ContiguousArray<Row>()
    private var marks: [String] = []
    private var observers: [CFRunLoopObserver] = []
    private var active = false
    private var downPoint: CGPoint?
    private var slopDone = false
    private var axStart = 0
    private var loadStart = 0.0
    /// Called at every display-link tick while the meter runs (the flush probe's frame boundary).
    var onTick: (() -> Void)?
    /// Called at a touch's end, after its mark (the eighth set's library pages have no gesture of their own to ask
    /// where their rows are drawn: `FloorDrawn.atEveryLift`).
    var onUp: (() -> Void)?
    private static let poi = OSLog(subsystem: "dev.ztron.cost", category: .pointsOfInterest)

    private typealias Rusage = @convention(c) (Int32, Int32, UnsafeMutableRawPointer) -> Int32
    private static let rusage: Rusage? = {
        guard let p = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "proc_pid_rusage") else { return nil }   // RTLD_DEFAULT
        return unsafeBitCast(p, to: Rusage.self)
    }()

    /// The process's retired instructions and cycles so far; nil where the call is missing or fails.
    private static func processCounters() -> (ins: UInt64, cyc: UInt64)? {
        guard let rusage else { return nil }
        var info = rusage_info_v4()
        let rc = withUnsafeMutablePointer(to: &info) { rusage(getpid(), 4, UnsafeMutableRawPointer($0)) }   // RUSAGE_INFO_V4
        return rc == 0 && info.ri_instructions > 0 ? (info.ri_instructions, info.ri_cycles) : nil
    }

    private typealias PidInfo = @convention(c) (Int32, Int32, UInt64, UnsafeMutableRawPointer, Int32) -> Int32
    private static let pidInfo: PidInfo? = {
        guard let p = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "proc_pidinfo") else { return nil }
        return unsafeBitCast(p, to: PidInfo.self)
    }()

    /// The instructions and cycles ONE THREAD retired so far, summed over the core types (`proc_pidinfo`'s
    /// PROC_PIDTHREADCOUNTS, flavor 34: a length, then instructions, cycles, user, system and energy per core type); nil
    /// where the call is missing or fails. Two runs of the same loop on a loaded host: 181.0 M and 180.9 M instructions,
    /// split differently between the core types.
    private func threadCounters() -> ThreadCounts? {
        guard let f = Self.pidInfo, mainThread != 0 else { return nil }
        scratch.update(repeating: 0, count: 21)
        let n = f(getpid(), 34, mainThread, UnsafeMutableRawPointer(scratch), 21 * 8)
        guard n >= 48 else { return nil }
        let levels = min(4, Int(scratch[0] & 0xffff))
        var ins: UInt64 = 0, cyc: UInt64 = 0
        for i in 0..<levels { ins &+= scratch[1 + 5 * i]; cyc &+= scratch[2 + 5 * i] }
        perfLevels = levels
        // core type 0 by itself, and the CPU time (user + system, mach ticks) on types 0 and 1
        let l1t = levels > 1 ? scratch[8] &+ scratch[9] : 0
        return ins > 0 ? (ins, cyc, scratch[1], scratch[2], scratch[3] &+ scratch[4], l1t) : nil
    }

    static func installIfAsked() {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: "-ZTronD100Busy"), i + 1 < a.count else { return }
        let parts = a[i + 1].split(separator: ",").compactMap { Double($0) }
        guard parts.count >= 2 else { return }
        if parts.count > 2 { shared.tail = parts[2] }
        if parts.count > 3 { shared.expected = max(1, Int(parts[3])) }
        D100TouchStamp.install()
        // `-ZTronCostDrawn 1`: any page says where its rows are drawn after each touch (NOTE floor.drawn.y<lift>).
        if let d = a.firstIndex(of: "-ZTronCostDrawn"), d + 1 < a.count, a[d + 1] == "1" { FloorDrawn.atEveryLift() }
        DispatchQueue.main.asyncAfter(deadline: .now() + parts[0]) { shared.begin(parts[1]) }
    }

    static func axImages() -> Int {
        var n = 0
        for i in 0..<_dyld_image_count() {
            guard let c = _dyld_get_image_name(i) else { continue }
            let s = String(cString: c)
            if s.contains("AccessibilityBundles") || s.contains(".axbundle") || s.contains("AXRuntime") { n += 1 }
        }
        return n
    }

    static func load1() -> Double {
        var l = [Double](repeating: 0, count: 3)
        return getloadavg(&l, 3) > 0 ? l[0] : -1
    }

    private func observer(_ activity: CFRunLoopActivity, _ order: CFIndex, _ body: @escaping @MainActor (CFTimeInterval) -> Void) -> CFRunLoopObserver {
        let o = CFRunLoopObserverCreateWithHandler(nil, activity.rawValue, true, order) { _, _ in
            let t = CACurrentMediaTime()
            MainActor.assumeIsolated { body(t) }
        }!
        CFRunLoopAddObserver(CFRunLoopGetMain(), o, .commonModes)
        return o
    }

    private func begin(_ duration: Double) {
        axStart = Self.axImages()
        loadStart = Self.load1()
        rows.reserveCapacity(2400)
        counters = Self.processCounters()
        pthread_threadid_np(nil, &mainThread)
        mainCounters = threadCounters()
        if CostSampler.requested > 0 { CostSampler.shared.start(hz: CostSampler.requested, seconds: duration + 1) }
        wake = CACurrentMediaTime()
        cpuWake = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
        observers = [
            observer(.afterWaiting, CFIndex.min) { t in
                self.wake = t; self.cpuWake = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
                CostSampler.shared.asleep.pointee = 0
            },
            observer(.beforeWaiting, CFIndex.max) { t in
                self.busy += t - self.wake; self.wake = t
                let c = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID); self.cpu += c - self.cpuWake; self.cpuWake = c
                CostSampler.shared.asleep.pointee = 1
            },
        ]
        hardEnd = CACurrentMediaTime() + duration
        let l = CADisplayLink(target: self, selector: #selector(tick(_:)))
        l.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        l.add(to: .main, forMode: .common)
        link = l
        active = true
    }

    /// One delivered touch event (`sendEvent`), whatever its touches.
    func event() { if active { events += 1 } }

    func touch(_ phase: UITouch.Phase, _ p: CGPoint) {
        guard active else { return }
        let t = CACurrentMediaTime()
        switch phase {
        case .began:
            downPoint = p; slopDone = false
            softEnd = .infinity
            marks.append(String(format: "TOUCH down t=%.4f\n", t))
            os_signpost(.event, log: Self.poi, name: "cost.down")
        case .moved:
            guard let d = downPoint, !slopDone, hypot(p.x - d.x, p.y - d.y) >= 10 else { return }
            slopDone = true
            marks.append(String(format: "TOUCH slop t=%.4f\n", t))
            os_signpost(.event, log: Self.poi, name: "cost.slop")
        case .ended, .cancelled:
            marks.append(String(format: "TOUCH up t=%.4f\n", t))
            os_signpost(.event, log: Self.poi, name: "cost.up")
            lifts += 1
            if lifts >= expected { softEnd = t + tail }
            onUp?()
        default: break
        }
    }

    @objc func tick(_ l: CADisplayLink) {
        if l.timestamp == last { return }
        let now = CACurrentMediaTime()
        busy += now - wake; wake = now
        let c = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID); cpu += c - cpuWake; cpuWake = c
        var ins: UInt64 = 0, cyc: UInt64 = 0
        if let before = counters, let after = Self.processCounters() {
            ins = after.ins &- before.ins; cyc = after.cyc &- before.cyc
            counters = after
        }
        var mi: UInt64 = 0, mc: UInt64 = 0, l0i: UInt64 = 0, l0c: UInt64 = 0, l0t: UInt64 = 0, l1t: UInt64 = 0
        if let before = mainCounters, let after = threadCounters() {
            mi = after.ins &- before.ins; mc = after.cyc &- before.cyc
            l0i = after.l0i &- before.l0i; l0c = after.l0c &- before.l0c
            l0t = after.l0t &- before.l0t; l1t = after.l1t &- before.l1t
            mainCounters = after
        }
        if last > 0 {
            rows.append(Row(t: l.timestamp, dt: (l.timestamp - last) * 1000, busy: busy * 1000, cpu: Double(cpu) / 1e6, ev: events,
                            ins: ins, cyc: cyc, mi: mi, mc: mc, l0i: l0i, l0c: l0c, l0t: l0t, l1t: l1t))
        }
        last = l.timestamp
        busy = 0; cpu = 0; events = 0
        CostSampler.shared.frame.pointee = Int32(truncatingIfNeeded: rows.count)   // the row the time from here on is counted in
        onTick?()
        guard l.timestamp >= min(hardEnd, softEnd) else { return }
        l.invalidate(); link = nil; active = false
        for o in observers { CFRunLoopRemoveObserver(CFRunLoopGetMain(), o, .commonModes) }
        observers.removeAll()
        let args = ProcessInfo.processInfo.arguments
        let label = args.firstIndex(of: "-ZTronCostLabel").flatMap { $0 + 1 < args.count ? args[$0 + 1] : nil } ?? "?"
        CostSampler.shared.stop(label: label)
        var text = "RUN \(label) " + args.dropFirst().joined(separator: " ") + "\n"
        let counted = counters != nil, mainCounted = mainCounters != nil
        for r in rows {
            text += String(format: "BUSY t=%.4f dt=%.2f busy=%.3f cpu=%.3f ev=%d", r.t, r.dt, r.busy, r.cpu, r.ev)
            if counted { text += String(format: " ins=%.3f cyc=%.3f", Double(r.ins) / 1e6, Double(r.cyc) / 1e6) }
            if mainCounted {
                text += String(format: " mi=%.3f mc=%.3f l0i=%.3f l0c=%.3f l0t=%.3f l1t=%.3f", Double(r.mi) / 1e6, Double(r.mc) / 1e6,
                               Double(r.l0i) / 1e6, Double(r.l0c) / 1e6, Double(r.l0t) * Self.tickMs, Double(r.l1t) * Self.tickMs)
            }
            text += "\n"
        }
        text += marks.joined()
        if mainCounted { text += "NOTE perf.levels=\(perfLevels)\n" }
        text += CostNotes.lines()
        text += String(format: "AX start=%d end=%d vo=%d\nLOAD start=%.2f end=%.2f\nEND\n", axStart, Self.axImages(),
                       UIAccessibility.isVoiceOverRunning ? 1 : 0, loadStart, Self.load1())
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("busy.log")
        if let h = try? FileHandle(forWritingTo: url) {
            h.seekToEndOfFile(); h.write(text.data(using: .utf8)!); try? h.close()
        } else {
            try? text.write(to: url, atomically: true, encoding: .utf8)
        }
        rows.removeAll(); marks.removeAll()
    }
}

/// What a cost page counted during a run, written by the meter as one `NOTE <key>=<value> ...` line. Thread-safe: an effect
/// SwiftUI evaluates on its render thread counts here too.
final class CostNotes: @unchecked Sendable {
    static let shared = CostNotes()
    private let lock = NSLock()
    private var counts: [String: Int] = [:]
    private var values: [String: String] = [:]

    static func bump(_ key: String, by n: Int = 1) {
        shared.lock.lock(); shared.counts[key, default: 0] += n; shared.lock.unlock()
    }

    static func set(_ key: String, _ value: String) {
        shared.lock.lock(); shared.values[key] = value; shared.lock.unlock()
    }

    static func lines() -> String {
        shared.lock.lock(); defer { shared.lock.unlock() }
        var all = shared.values
        for (k, v) in shared.counts { all[k] = String(v) }
        guard !all.isEmpty else { return "" }
        return "NOTE " + all.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: " ") + "\n"
    }
}

/// Touch stamps for the meter: `UIApplication.sendEvent(_:)` exchanged once with a forwarding twin (observation only).
enum D100TouchStamp {
    @MainActor static var installed = false
    @MainActor static func install() {
        guard !installed else { return }
        installed = true
        guard let a = class_getInstanceMethod(UIApplication.self, #selector(UIApplication.sendEvent(_:))),
              let b = class_getInstanceMethod(UIApplication.self, #selector(UIApplication.d100_sendEvent(_:))) else { return }
        method_exchangeImplementations(a, b)
    }
}

extension UIApplication {
    @objc func d100_sendEvent(_ event: UIEvent) {
        if event.type == .touches, let touches = event.allTouches {
            MainActor.assumeIsolated { D100BusyMeter.shared.event() }
            for t in touches where t.phase != .stationary {
                let p = t.location(in: nil)
                MainActor.assumeIsolated { D100BusyMeter.shared.touch(t.phase, p) }
            }
        }
        d100_sendEvent(event)
    }
}

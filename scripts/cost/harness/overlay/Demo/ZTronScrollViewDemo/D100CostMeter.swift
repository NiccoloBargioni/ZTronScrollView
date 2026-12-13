import SwiftUI
import QuartzCore
import UIKit
import MachO

// d100-ui2 SCRATCH (never committed; T16 cost harness). `-ZTronD100Busy <start>,<max>`: main-thread busy time per display
// frame (run-loop observers: after-waiting at the lowest order to before-waiting at the highest), closed by a CADisplayLink,
// from <start> s after the app's init for at most <max> s, or until 1.4 s after the last touch's lift. A swizzled
// UIApplication.sendEvent stamps the touches (down, slop = first move >= 10 pt from the down point, up). Lines appended to
// <tmp>/busy.log: `RUN <label> <args>`, `BUSY t=<CACurrentMediaTime> dt=<ms> busy=<ms> cpu=<ms>`, `TOUCH down|slop|up t=`,
// `AX start=<n> end=<n>` (loaded accessibility images: AXRuntime / *.axbundle), `LOAD start=<1-min> end=<1-min>`.
@MainActor final class D100BusyMeter: NSObject {
    static let shared = D100BusyMeter()
    private var link: CADisplayLink?
    private var hardEnd: CFTimeInterval = 0
    private var softEnd: CFTimeInterval = .infinity
    private var wake: CFTimeInterval = 0
    private var busy: CFTimeInterval = 0
    private var cpu: UInt64 = 0
    private var cpuWake: UInt64 = 0
    private var last: CFTimeInterval = 0
    private var lines: [String] = []
    private var observers: [CFRunLoopObserver] = []
    private var active = false
    private var downPoint: CGPoint?
    private var slopDone = false
    private var axStart = 0
    private var loadStart = 0.0

    static func installIfAsked() {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: "-ZTronD100Busy"), i + 1 < a.count else { return }
        let parts = a[i + 1].split(separator: ",").compactMap { Double($0) }
        guard parts.count == 2 else { return }
        D100TouchStamp.install()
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
        wake = CACurrentMediaTime()
        cpuWake = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
        observers = [
            observer(.afterWaiting, CFIndex.min) { t in self.wake = t; self.cpuWake = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) },
            observer(.beforeWaiting, CFIndex.max) { t in
                self.busy += t - self.wake; self.wake = t
                let c = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID); self.cpu += c - self.cpuWake; self.cpuWake = c
            },
        ]
        hardEnd = CACurrentMediaTime() + duration
        let l = CADisplayLink(target: self, selector: #selector(tick(_:)))
        l.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        l.add(to: .main, forMode: .common)
        link = l
        active = true
    }

    func touch(_ phase: UITouch.Phase, _ p: CGPoint) {
        guard active else { return }
        let t = CACurrentMediaTime()
        switch phase {
        case .began:
            downPoint = p; slopDone = false
            lines.append(String(format: "TOUCH down t=%.4f\n", t))
        case .moved:
            guard let d = downPoint, !slopDone, hypot(p.x - d.x, p.y - d.y) >= 10 else { return }
            slopDone = true
            lines.append(String(format: "TOUCH slop t=%.4f\n", t))
        case .ended, .cancelled:
            lines.append(String(format: "TOUCH up t=%.4f\n", t))
            softEnd = t + 1.4
        default: break
        }
    }

    @objc func tick(_ l: CADisplayLink) {
        if l.timestamp == last { return }
        let now = CACurrentMediaTime()
        busy += now - wake; wake = now
        let c = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID); cpu += c - cpuWake; cpuWake = c
        if last > 0 {
            lines.append(String(format: "BUSY t=%.4f dt=%.2f busy=%.3f cpu=%.3f\n", l.timestamp, (l.timestamp - last) * 1000,
                                busy * 1000, Double(cpu) / 1e6))
        }
        last = l.timestamp
        busy = 0; cpu = 0
        guard l.timestamp >= min(hardEnd, softEnd) else { return }
        l.invalidate(); link = nil; active = false
        for o in observers { CFRunLoopRemoveObserver(CFRunLoopGetMain(), o, .commonModes) }
        observers.removeAll()
        let args = ProcessInfo.processInfo.arguments
        let label = args.firstIndex(of: "-ZTronCostLabel").flatMap { $0 + 1 < args.count ? args[$0 + 1] : nil } ?? "?"
        let head = "RUN \(label) " + args.dropFirst().joined(separator: " ") + "\n"
        let tail = String(format: "AX start=%d end=%d vo=%d\nLOAD start=%.2f end=%.2f\nEND\n", axStart, Self.axImages(),
                          UIAccessibility.isVoiceOverRunning ? 1 : 0, loadStart, Self.load1())
        let text = head + lines.joined() + tail
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("busy.log")
        if let h = try? FileHandle(forWritingTo: url) {
            h.seekToEndOfFile(); h.write(text.data(using: .utf8)!); try? h.close()
        } else {
            try? text.write(to: url, atomically: true, encoding: .utf8)
        }
        lines.removeAll()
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
            for t in touches where t.phase != .stationary {
                let p = t.location(in: nil)
                MainActor.assumeIsolated { D100BusyMeter.shared.touch(t.phase, p) }
            }
        }
        d100_sendEvent(event)
    }
}

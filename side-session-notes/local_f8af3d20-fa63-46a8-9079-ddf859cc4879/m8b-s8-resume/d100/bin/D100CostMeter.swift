import SwiftUI
import QuartzCore
import UIKit

// d100-ui SCRATCH (never committed): `-ZTronD100Busy <start>,<dur>`: main-thread busy time per display frame (run-loop
// observers: after-waiting at the lowest order to before-waiting at the highest), closed by a CADisplayLink; the lines
// `BUSY wall=<unix s> dt=<ms> busy=<ms> cpu=<ms>` are appended to <tmp>/busy.log with a `RUN <args>` header.
@MainActor final class D100BusyMeter: NSObject {
    static let shared = D100BusyMeter()
    private var link: CADisplayLink?
    private var end: CFTimeInterval = 0
    private var wake: CFTimeInterval = 0
    private var busy: CFTimeInterval = 0
    private var cpu: UInt64 = 0
    private var cpuWake: UInt64 = 0
    private var last: CFTimeInterval = 0
    private var lines: [String] = []
    private var observers: [CFRunLoopObserver] = []

    static func installIfAsked() {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: "-ZTronD100Busy"), i + 1 < a.count else { return }
        let parts = a[i + 1].split(separator: ",").compactMap { Double($0) }
        guard parts.count == 2 else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + parts[0]) { shared.begin(parts[1]) }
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
        wake = CACurrentMediaTime()
        cpuWake = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
        observers = [
            observer(.afterWaiting, CFIndex.min) { t in self.wake = t; self.cpuWake = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) },
            observer(.beforeWaiting, CFIndex.max) { t in
                self.busy += t - self.wake; self.wake = t
                let c = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID); self.cpu += c - self.cpuWake; self.cpuWake = c
            },
        ]
        end = CACurrentMediaTime() + duration
        let l = CADisplayLink(target: self, selector: #selector(tick(_:)))
        l.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        l.add(to: .main, forMode: .common)
        link = l
    }

    @objc func tick(_ l: CADisplayLink) {
        if l.timestamp == last { return }
        let now = CACurrentMediaTime()
        busy += now - wake; wake = now
        let c = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID); cpu += c - cpuWake; cpuWake = c
        if last > 0 {
            lines.append(String(format: "BUSY wall=%.4f dt=%.2f busy=%.3f cpu=%.3f\n", Date().timeIntervalSince1970,
                                (l.timestamp - last) * 1000, busy * 1000, Double(cpu) / 1e6))
        }
        last = l.timestamp
        busy = 0; cpu = 0
        guard l.timestamp >= end else { return }
        l.invalidate(); link = nil
        for o in observers { CFRunLoopRemoveObserver(CFRunLoopGetMain(), o, .commonModes) }
        observers.removeAll()
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("busy.log")
        let head = "RUN " + ProcessInfo.processInfo.arguments.dropFirst().joined(separator: " ") + "\n"
        let text = head + lines.joined()
        if let h = try? FileHandle(forWritingTo: url) {
            h.seekToEndOfFile(); h.write(text.data(using: .utf8)!); try? h.close()
        } else {
            try? text.write(to: url, atomically: true, encoding: .utf8)
        }
        lines.removeAll()
    }
}

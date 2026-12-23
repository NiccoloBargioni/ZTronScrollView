import Foundation
import Darwin
import MachO

// Stage 0 SCRATCH (the cost kit's overlay; docs/design/COST-native-parity.md 5.0 item 7: attribution).
// An in-process sampler of the MAIN thread's call stacks. `-ZTronCostSample <hz>` (with `-ZTronD100Busy`): from the meter's
// start to its end a second thread stops the main thread <hz> times a second, copies its program counter and the return
// addresses of its frame-pointer chain into a preallocated buffer, and lets it run again. A tick that finds the run loop
// asleep (the meter's own observers say so: `asleep`) records nothing, so the samples are the meter's busy time and nothing
// else. Every sample carries `frame`, the index of the meter row being accumulated when it was taken, so
// scripts/cost/attribute.py puts each sample in the frame row, and so the phase, the per-phase verdict reads: no clock
// is compared. At the meter's end the samples go to `<tmp>/samples/<label>.zsmp`: text lines (`ZSMP 2`, `LABEL`, `HZ`,
// `SECONDS_PER_TICK`, `DROPPED` = samples lost to a full buffer, `IDLE` = ticks that found the run loop asleep, one
// `IMAGE <load address> <path>` per loaded image, `DATA <words>`), then little-endian UInt64 words, per sample:
// mach_absolute_time, the frame count n in the low half and the row index in the high half (-1 before the meter's first
// tick), n addresses (the leaf's pc first). attribute.py names the addresses on the host (`atos` against the images' files).
//
// Why in-process: the samples share the meter's rows and the run needs nothing attached from outside (an Instruments
// recording has to find and attach to the app between its launch and the gesture). What it costs: the main thread is stopped
// for a few microseconds per sample, so a sampled run is for attribution, never for a verdict.
// Between suspend and resume the sampler calls nothing but Mach traps and reads memory it validated against the main
// thread's stack bounds: no allocation, no lock the stopped thread could hold. A frame without a frame record (a leaf) hides
// its direct caller: the chain starts one frame further out. arm64 only (the simulator on Apple silicon); elsewhere it is off.
final class CostSampler: @unchecked Sendable {
    static let shared = CostSampler()
    static let maxDepth = 512

    /// 1 while the main run loop sleeps. Written by the meter's run-loop observers, read by the sampler (one aligned word).
    let asleep: UnsafeMutablePointer<Int32> = CostSampler.word(0)
    /// The index of the meter row being accumulated (-1 before the meter's first tick). Written by the meter's tick.
    let frame: UnsafeMutablePointer<Int32> = CostSampler.word(-1)

    private var words: UnsafeMutablePointer<UInt64>?
    private var capacity = 0
    private var used = 0
    private var dropped = 0
    private var idle = 0
    private var mainPort: thread_act_t = 0
    private var stackLow: UInt = 0
    private var stackHigh: UInt = 0
    private var interval: UInt64 = 0
    private var secondsPerTick = 0.0
    private var hz = 0
    private var thread: pthread_t?
    private let flag = NSLock()
    private var running = false

    private static func word(_ v: Int32) -> UnsafeMutablePointer<Int32> {
        let p = UnsafeMutablePointer<Int32>.allocate(capacity: 1)
        p.initialize(to: v)
        return p
    }

    /// The rate the launch asked for (0 = off).
    static var requested: Int {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: "-ZTronCostSample"), i + 1 < a.count else { return 0 }
        return Int(a[i + 1]) ?? 0
    }

    private func isRunning() -> Bool {
        flag.lock(); defer { flag.unlock() }
        return running
    }

    /// Call on the main thread: it is the thread sampled.
    func start(hz: Int, seconds: Double) {
        #if arch(arm64)
        guard thread == nil, hz > 0, pthread_main_np() != 0 else { return }
        var tb = mach_timebase_info_data_t()
        mach_timebase_info(&tb)
        secondsPerTick = Double(tb.numer) / Double(tb.denom) / 1e9
        interval = UInt64(1.0 / Double(hz) / secondsPerTick)
        self.hz = hz
        let me = pthread_self()
        mainPort = pthread_mach_thread_np(me)
        stackHigh = UInt(bitPattern: pthread_get_stackaddr_np(me))
        stackLow = stackHigh - UInt(pthread_get_stacksize_np(me))
        capacity = min(12 << 20, max(1 << 16, Int(Double(hz) * seconds) * 160))   // words: at most 96 MB
        let buffer = UnsafeMutablePointer<UInt64>.allocate(capacity: capacity)
        buffer.initialize(repeating: 0, count: capacity)                           // every page touched before the first suspend
        words = buffer
        asleep.pointee = 0; frame.pointee = -1
        used = 0; dropped = 0; idle = 0
        sample(suspend: false)             // a dry pass: nothing is first used (or first bound) while the main thread is stopped
        _ = thread_resume(mainPort)        // fails on a running thread; binds the call
        used = 0
        flag.lock(); running = true; flag.unlock()
        var t: pthread_t?
        var attr = pthread_attr_t()
        pthread_attr_init(&attr)
        pthread_attr_set_qos_class_np(&attr, QOS_CLASS_USER_INTERACTIVE, 0)
        let me2 = Unmanaged.passUnretained(self).toOpaque()
        let rc = pthread_create(&t, &attr, { arg in
            Unmanaged<CostSampler>.fromOpaque(arg).takeUnretainedValue().loop()
            return nil
        }, me2)
        pthread_attr_destroy(&attr)
        thread = rc == 0 ? t : nil
        if rc != 0 { flag.lock(); running = false; flag.unlock() }
        #endif
    }

    private func loop() {
        var next = mach_absolute_time()
        while isRunning() {
            next += interval
            let now = mach_absolute_time()
            if next < now { next = now + interval }   // never a burst of late samples
            mach_wait_until(next)
            sample(suspend: true)
        }
    }

    private func sample(suspend: Bool) {
        #if arch(arm64)
        guard let words else { return }
        if suspend, asleep.pointee != 0 { idle += 1; return }
        if used + 2 + Self.maxDepth > capacity { dropped += 1; return }
        let base = words + used + 2
        var n = 0
        let t = mach_absolute_time()
        if suspend, thread_suspend(mainPort) != KERN_SUCCESS { return }
        let row = frame.pointee                    // read with the thread stopped: the row this stack's time is counted in
        if suspend, asleep.pointee != 0 {          // it went to sleep between the check and the stop
            thread_resume(mainPort)
            idle += 1
            return
        }
        var state = arm_thread_state64_t()
        var count = mach_msg_type_number_t(MemoryLayout<arm_thread_state64_t>.size / MemoryLayout<natural_t>.size)
        let kr = withUnsafeMutablePointer(to: &state) { p in
            p.withMemoryRebound(to: natural_t.self, capacity: Int(count)) { thread_get_state(mainPort, ARM_THREAD_STATE64, $0, &count) }
        }
        if kr == KERN_SUCCESS {
            base[0] = UInt64(state.__pc)
            n = 1
            var fp = UInt(state.__fp) & 0x0000_FFFF_FFFF_FFFF
            while n < Self.maxDepth, fp >= stackLow, fp &+ 16 <= stackHigh, fp & 7 == 0 {
                let record = UnsafePointer<UInt>(bitPattern: fp).unsafelyUnwrapped
                let ret = record[1] & 0x0000_FFFF_FFFF_FFFF
                if ret == 0 { break }
                base[n] = UInt64(ret)
                n += 1
                let up = record[0] & 0x0000_FFFF_FFFF_FFFF
                if up <= fp { break }
                fp = up
            }
        }
        if suspend { thread_resume(mainPort) }
        words[used] = t
        words[used + 1] = UInt64(n) | UInt64(UInt32(bitPattern: row)) << 32
        used += 2 + n
        #endif
    }

    /// Stops the sampler and writes `<tmp>/samples/<label>.zsmp`. Call on the main thread.
    func stop(label: String) {
        guard let thread else { return }
        flag.lock(); running = false; flag.unlock()
        pthread_join(thread, nil)
        self.thread = nil
        guard let words else { return }
        var head = "ZSMP 2\nLABEL \(label)\nHZ \(hz)\nSECONDS_PER_TICK \(secondsPerTick)\nDROPPED \(dropped)\nIDLE \(idle)\n"
        for i in 0..<_dyld_image_count() {
            guard let h = _dyld_get_image_header(i), let c = _dyld_get_image_name(i) else { continue }
            head += "IMAGE \(String(UInt(bitPattern: h), radix: 16)) \(String(cString: c))\n"
        }
        head += "DATA \(used)\n"
        var data = Data(head.utf8)
        data.append(UnsafeBufferPointer(start: words, count: used))
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("samples", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let name = label.replacingOccurrences(of: "/", with: "_")
        try? data.write(to: dir.appendingPathComponent(name + ".zsmp"))
        words.deallocate()
        self.words = nil
    }
}

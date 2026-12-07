
@_silgen_name("swift_demangle")
private func _demangle(_ name: UnsafePointer<CChar>?, _ length: UInt, _ out: UnsafeMutablePointer<CChar>?, _ outLen: UnsafeMutablePointer<UInt>?, _ flags: UInt32) -> UnsafeMutablePointer<CChar>?

private func demangled(_ s: String) -> String {
    guard s.hasPrefix("$s") || s.hasPrefix("_$s") else { return s }
    return s.withCString { p in
        guard let r = _demangle(p, UInt(strlen(p)), nil, nil, 0) else { return s }
        defer { free(r) }
        return String(cString: r)
    }
}

/// "3   UIKitCore   0x000000010a2b3c4d -[UIGestureRecognizer setState:] + 123" -> "UIKitCore -[UIGestureRecognizer setState:]"
private func condensed(_ frames: [String], skip: Int, take: Int) -> String {
    frames.dropFirst(skip).prefix(take).map { line -> String in
        let parts = line.split(separator: " ", omittingEmptySubsequences: true).map(String.init)
        guard parts.count > 3 else { return line }
        let module = parts[1]
        var sym = parts[3...].joined(separator: " ")
        if let r = sym.range(of: " + ", options: .backwards) { sym = String(sym[..<r.lowerBound]) }
        let d = String(demangled(sym).prefix(110))
        return "\(module):\(d)"
    }.joined(separator: " <- ")
}

/// KVO on recognizer state / enabled and scroll view scrollEnabled; logs the old/new value and WHO set it (call stack).
final class ProbeKVO: NSObject {
    static let stackKeys: Set<String> = ["state", "enabled", "scrollEnabled"]

    override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) {
        guard let keyPath else { return }
        let old = change?[.oldKey].map { "\($0)" } ?? "-", new = change?[.newKey].map { "\($0)" } ?? "-"
        guard old != new else { return }
        let who: String
        if let g = object as? UIGestureRecognizer { who = String(String(describing: type(of: g)).prefix(34)) + (g.view.map { "@" + String(String(describing: type(of: $0)).prefix(20)) } ?? "") }
        else if let o = object { who = String(describing: type(of: o)) } else { who = "?" }
        var s = "KVO \(who).\(keyPath) \(old)->\(new)"
        if Self.stackKeys.contains(keyPath) { s += "\n      stack: " + condensed(Thread.callStackSymbols, skip: 2, take: 14) }
        MixedProbeLog.log(s)
    }
}

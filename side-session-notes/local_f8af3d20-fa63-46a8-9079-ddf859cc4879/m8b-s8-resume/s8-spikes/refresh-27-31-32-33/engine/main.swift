import SwiftUI
// Replays a hold -> end -> re-grab sequence and prints the effects and the leaf's look inputs (mode, retract).
func run(_ title: String, look: Bool, _ script: [(String, RefreshEngine.Event)]) {
    SpikeFlags.look = look
    var e = RefreshEngine(config: ZTronRefreshConfiguration(), edge: .top)
    var retract: RefreshEngine.RetractLook? = nil
    var mode = ZTronRefreshState.Mode.notRefreshing
    print("== \(title) (\(look ? "carry" : "HEAD"))")
    for (tag, ev) in script {
        let fx = e.handle(ev)
        for f in fx {
            if case let .retract(l) = f { retract = l }
            if case let .mode(m, _) = f { mode = m }
        }
        let short = fx.filter { if case .progress = $0 { return false }; if case .announce = $0 { return false }; return true }
        print("  \(tag.padding(toLength: 22, withPad: " ", startingAt: 0)) phase=\(e.phase) mode=\(mode) retract=\(String(describing: retract))  fx=\(short)")
    }
}
func I(_ pull: CGFloat, tracking: Bool, t: TimeInterval, settled: Bool = true) -> RefreshEngine.Input {
    var i = RefreshEngine.Input(); i.pull = pull; i.isTracking = tracking; i.time = t; i.isSettled = settled; return i
}
let base: [(String, RefreshEngine.Event)] = [
    ("begin", .begin(I(0, tracking: false, t: 0), runAction: false)),
    ("done (end) at s 60", .done(I(60, tracking: false, t: 2))),
    ("retracting s 40", .sample(I(40, tracking: false, t: 2.1))),
    ("re-grab s 30", .sample(I(30, tracking: true, t: 2.2))),
    ("drag s 50", .sample(I(50, tracking: true, t: 2.3))),
]
for look in [false, true] {
    run("re-grab, lift below the trigger, back to rest", look: look, base + [
        ("lift s 50", .lift(I(50, tracking: false, t: 2.4), cancelled: false)),
        ("spring s 20", .sample(I(20, tracking: false, t: 2.5, settled: false))),
        ("spring s 0.2", .sample(I(0.2, tracking: false, t: 2.6, settled: false))),
    ])
    run("re-grab, pull past the trigger", look: look, base + [
        ("drag s 101 (fire)", .sample(I(101, tracking: true, t: 2.4))),
        ("lift s 101", .lift(I(101, tracking: false, t: 2.5), cancelled: false)),
    ])
    run("re-grab, pushed back into the content", look: look, base + [
        ("drag s -5", .sample(I(-5, tracking: true, t: 2.4))),
        ("lift s -5", .lift(I(-5, tracking: false, t: 2.5), cancelled: false)),
    ])
    run("re-grab, cancelled", look: look, base + [("cancel", .cancel)])
}

import SwiftUI
// New holdsPlacement: the band keeps its refreshing placement through the spinner retraction whatever the style.
func holdsNew(mode: ZTronRefreshState.Mode, retract: RefreshEngine.RetractLook?, overlay: Bool, band: Bool, style: ZTronRefreshStyle) -> Bool {
    mode == .refreshing || (retract == .spinner && (!overlay || band))
}
struct Look { var c: CGFloat; var drawn: CGFloat; var op: Double; var top: CGFloat; var bot: CGFloat }
let vp = CGSize(width: 400, height: 800), base = EdgeInsets()
/// The 20 pt built-in spinner / arrow, centred in the indicator's frame, inside its clip, along d (top edge, base 0).
func look(new: Bool, style: ZTronRefreshStyle, overlay: Bool, band: Bool, refreshing: Bool, drag: CGFloat, pull: CGFloat,
          L: CGFloat = 60, H: CGFloat = 60) -> Look? {
    let p = new ? RefreshIndicatorMathNew.placement(edge: .top, style: style, overlay: overlay, band: band, refreshing: refreshing,
                                                   dragPosition: drag, pull: pull, length: L, viewport: vp, base: base, hold: H)
                : RefreshIndicatorMath.placement(edge: .top, style: style, overlay: overlay, band: band, refreshing: refreshing,
                                                dragPosition: drag, pull: pull, length: L, viewport: vp, base: base, hold: H)
    guard let p else { return nil }
    let c = p.frame.midY
    let t = max(c - 10, p.clip.minY), b = min(c + 10, p.clip.maxY)
    return Look(c: c, drawn: max(0, b - t), op: p.opacity, top: t, bot: b)
}
func f(_ x: CGFloat) -> String { String(format: "%6.1f", x) }
func show(_ tag: String, _ a: Look?, _ b: Look?) {
    guard let a, let b else { print(tag, "nil", a == nil, b == nil); return }
    print("\(tag)  centre \(f(a.c)) -> \(f(b.c)) (step \(f(b.c - a.c)))  drawn \(f(a.drawn)) -> \(f(b.drawn))  opacity \(String(format: "%.2f -> %.2f", a.op, b.op))")
}
let L: CGFloat = 60
for new in [false, true] {
    print("==== \(new ? "PROPOSED" : "HEAD 09226f4")")
    let holds = new ? holdsNew : holdsOld
    print("-- item 31: .stretch band .system, finger pull reaches the trigger T (pull look at g = T, drag 0.99 -> refreshing at g = T)")
    for T: CGFloat in [30, 40, 50, 60, 100] {
        let a = look(new: new, style: .system, overlay: true, band: true, refreshing: false, drag: 0.99, pull: T)
        let b = look(new: new, style: .system, overlay: true, band: true, refreshing: true, drag: 1, pull: T)
        show(String(format: "T %3.0f", T), a, b)
    }
    print("-- item 31 analog: .stretch band .default, trigger T")
    for T: CGFloat in [40, 100] {
        let a = look(new: new, style: .default, overlay: true, band: true, refreshing: false, drag: 0.99, pull: T)
        let b = look(new: new, style: .default, overlay: true, band: true, refreshing: true, drag: 1, pull: T)
        show(String(format: "T %3.0f", T), a, b)
    }
    print("-- item 31 analog: overlay: refresher (no band), trigger T")
    for T: CGFloat in [40, 100] {
        let a = look(new: new, style: .system, overlay: true, band: false, refreshing: false, drag: 0.99, pull: T)
        let b = look(new: new, style: .system, overlay: true, band: false, refreshing: true, drag: 1, pull: T)
        show(String(format: "T %3.0f", T), a, b)
    }
    print("-- item 32: .stretch band .system spinner retraction at s, re-grab (T 100). Without the engine carry: retract nil, mode .pulling")
    for s: CGFloat in [10, 20, 30, 45, 60] {
        let r1 = holds(.notRefreshing, .spinner, true, true, .system)
        let r2 = holds(.pulling, nil, true, true, .system)
        let a = look(new: new, style: .system, overlay: true, band: true, refreshing: r1, drag: s / 100, pull: s)
        let b = look(new: new, style: .system, overlay: true, band: true, refreshing: r2, drag: s / 100, pull: s)
        show(String(format: "s %3.0f", s), a, b)
    }
    if new {
        print("-- item 32 with the engine carry (retract stays .spinner while the re-grab pulls)")
        for s: CGFloat in [10, 20, 30, 45, 60] {
            let a = look(new: new, style: .system, overlay: true, band: true, refreshing: holds(.notRefreshing, .spinner, true, true, .system), drag: s / 100, pull: s)
            let b = look(new: new, style: .system, overlay: true, band: true, refreshing: holds(.pulling, .spinner, true, true, .system), drag: s / 100, pull: s)
            show(String(format: "s %3.0f", s), a, b)
        }
    }
    print("-- gap (.preserve) .system re-grab (T 100), no carry")
    for s: CGFloat in [10, 30, 60] {
        let a = look(new: new, style: .system, overlay: false, band: false, refreshing: holds(.notRefreshing, .spinner, false, false, .system), drag: s / 100, pull: s)
        let b = look(new: new, style: .system, overlay: false, band: false, refreshing: holds(.pulling, nil, false, false, .system), drag: s / 100, pull: s)
        show(String(format: "s %3.0f", s), a, b)
    }
    print("-- band .default: the refresh's end at the hold's rest H (refreshing -> spinner retraction)")
    for H: CGFloat in [20, 30, 45, 60] {
        let a = look(new: new, style: .default, overlay: true, band: true, refreshing: true, drag: 1, pull: H, H: H)
        let b = look(new: new, style: .default, overlay: true, band: true, refreshing: holds(.notRefreshing, .spinner, true, true, .default), drag: H / 100, pull: H, H: H)
        show(String(format: "H %3.0f", H), a, b)
    }
    print("-- band .system pull look (finger pull from rest, T 100): centre / drawn / opacity per s")
    var line = ""
    for s: CGFloat in [5, 10, 20, 30, 40, 50, 60, 80, 100, 150] {
        if let a = look(new: new, style: .system, overlay: true, band: true, refreshing: false, drag: min(1, s / 100), pull: s) {
            line += String(format: " s%.0f:%.0f/%.0f/%.2f", s, a.c, a.drawn, a.op)
        }
    }
    print(line)
}

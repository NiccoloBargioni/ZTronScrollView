import sys
T=sys.argv[1]
p=f"{T}/Sources/ZTronScrollView/Gesture/UIKit/ControlClaim.swift"; s=open(p).read()
old='''        ZT99.log("CHECK frame'''
new='''        if let sheet = SheetSceneWalk.foregroundScenes().flatMap(\\.windows).compactMap(\\.rootViewController)
            .flatMap({ SheetDetector.presentationChain(from: $0) }).last as? UIViewController, sheet.presentingViewController != nil, !zt99Probed {
            zt99Probed = true
            zt99Hit(sheet, r, "at-check")
            RunLoop.main.perform(inModes: [.common]) { MainActor.assumeIsolated { zt99Hit(sheet, r, "next-perform") } }
            DispatchQueue.main.async { zt99Hit(sheet, r, "next-main") }
            for d in [0.02, 0.05, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.8, 1.2] {
                DispatchQueue.main.asyncAfter(deadline: .now() + d) { zt99Hit(sheet, r, "after-\\(Int(d * 1000))") }
            }
        }
        ZT99.log("CHECK frame'''
assert old in s; s=s.replace(old,new,1)
old='''    static func zt99(_ r: ControlClaimRoute, _ a: SheetAttribution?) {'''
new='''    nonisolated(unsafe) static var zt99Probed = false
    static func zt99Hit(_ vc: UIViewController, _ r: ControlClaimRoute, _ tag: String) {
        guard let v = vc.viewIfLoaded, let w = v.window else { ZT99.log("HIT \\(tag) no view"); return }
        let c = CGPoint(x: r.global.midX, y: r.global.midY)
        let local = v.convert(c, from: w)
        func d(_ x: UIView) -> String { "\\(String(describing: type(of: x)).prefix(26))(\\(Int(x.frame.minY)),h\\(Int(x.bounds.height)) ui\\(x.isUserInteractionEnabled ? 1 : 0) a\\(String(format: "%.1f", x.alpha)) hid\\(x.isHidden ? 1 : 0) in\\(x.point(inside: x.convert(c, from: w), with: nil) ? 1 : 0) hit\\(x.hitTest(x.convert(c, from: w), with: nil) == nil ? 0 : 1))" }
        var up: [String] = []; var s = v.superview; while let x = s, x !== w, up.count < 4 { up.append(d(x)); s = x.superview }
        let hit = v.hitTest(local, with: nil)
        ZT99.log("HIT \\(tag) local=\\(Int(local.y)) being=\\(vc.isBeingPresented) -> \\(hit.map { String(describing: type(of: $0)) } ?? "nil") self=\\(d(v)) subs=\\(v.subviews.prefix(4).map(d).joined(separator: ";")) up=\\(up.joined(separator: ";"))")
    }

    static func zt99(_ r: ControlClaimRoute, _ a: SheetAttribution?) {'''
assert old in s; s=s.replace(old,new,1)
open(p,'w').write(s); print('patched b')

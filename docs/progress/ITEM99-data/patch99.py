import sys,re
T=sys.argv[1]
def sub(path,old,new,count=1):
    p=f"{T}/{path}"; s=open(p).read()
    assert s.count(old)>=1,(path,old[:60]); s=s.replace(old,new,count); open(p,'w').write(s)
st='Sources/ZTronScrollView/State/ScrollStateTypes.swift'
sub(st,'    public static func event(_ s: String) {\n        eventSeq += 1','    public static func event(_ s: String) {\n        ZT99.log("st " + s)\n        eventSeq += 1')
s=open(f"{T}/{st}").read()
s+='''
#if DEBUG
public enum ZT99 {
    nonisolated(unsafe) static var loop = 0
    nonisolated(unsafe) static var installed = false
    nonisolated(unsafe) static var t0 = CFAbsoluteTimeGetCurrent()
    public static func log(_ s: String) {
        if !installed {
            installed = true; t0 = CFAbsoluteTimeGetCurrent()
            let o = CFRunLoopObserverCreateWithHandler(nil, CFRunLoopActivity.beforeTimers.rawValue, true, 0) { _, _ in ZT99.loop += 1 }
            CFRunLoopAddObserver(CFRunLoopGetMain(), o, .commonModes)
        }
        NSLog("ZT99 L%d +%.0fms %@", loop, (CFAbsoluteTimeGetCurrent() - t0) * 1000, s)
    }
}
#endif
'''
open(f"{T}/{st}",'w').write(s)
cs='Sources/ZTronScrollView/State/ZTronScrollState.swift'
sub(cs,'''            resizeOpenedThisTurn = true
            scheduleTurnHop()
            if insetsChanged { notifyAdjustedInsetChange() }''','''            resizeOpenedThisTurn = true
            scheduleTurnHop()
            ZT99.log("CENTRE-RULE \\(f(old.viewportSize))->\\(f(size)) offset \\(f(offset))->\\(f(r.offset)) anchor:\\(effectiveSizeChangesAnchor == nil ? "centre" : "dev")")
            if insetsChanged { notifyAdjustedInsetChange() }''')
cc='Sources/ZTronScrollView/Gesture/UIKit/ControlClaim.swift'
sub(cc,'''    func note(_ frame: CGRect) {
        global = frame''','''    func note(_ frame: CGRect) {
        if placement != nil { ZT99.log("note y=\\(Int(frame.minY))..\\(Int(frame.maxY)) appeared=\\(appeared) unplaced=\\(isUnplaced) settledOutside=\\(settledOutside)") }
        global = frame''')
sub(cc,'''        settledOutside = walked.attribution?.outcome == .outside && walked.attribution?.sheetBelow == false''','''        settledOutside = walked.attribution?.outcome == .outside && walked.attribution?.sheetBelow == false
        if placement != nil { Self.zt99(self, walked.attribution) }''')
sub(cc,'''    func locate(_ touch: UITouch) -> (local: CGPoint, inViewport: Bool) {
        ControlClaimCore.locate(windowPoint: touch.location(in: nil), frame: global)''','''    static func zt99(_ r: ControlClaimRoute, _ a: SheetAttribution?) {
        let c = CGPoint(x: r.global.midX, y: r.global.midY)
        var chain = ""
        for s in SheetSceneWalk.foregroundScenes() { for w in s.windows { if let root = w.rootViewController {
            for n in SheetDetector.presentationChain(from: root) { if let vc = n as? UIViewController, let v = vc.viewIfLoaded {
                let m = v.convert(v.bounds, to: nil)
                let p = v.layer.presentation().map { "\\(Int($0.frame.minY))" } ?? "-"
                chain += " [\\(String(describing: type(of: vc)).prefix(14)) y=\\(Int(m.minY))..\\(Int(m.maxY)) win=\\(v.window != nil) pres=\\(p) hit=\\(SheetSceneWalk.hitTests(n, at: c)) sheet=\\(n.sheetNodePresentation.isSheet) being=\\(vc.isBeingPresented) ui=\\(v.isUserInteractionEnabled)/\\(v.superview?.isUserInteractionEnabled ?? true)]"
            } } } } }
        ZT99.log("CHECK frame y=\\(Int(r.global.minY))..\\(Int(r.global.maxY)) centre=\\(Int(c.y)) outcome=\\(a.map { "\\($0.outcome)" } ?? "nil") placed=\\(r.placement?.isPlaced == true) settledOutside=\\(r.settledOutside) chain:\\(chain)")
    }

    func locate(_ touch: UITouch) -> (local: CGPoint, inViewport: Bool) {
        ControlClaimCore.locate(windowPoint: touch.location(in: nil), frame: global)''')
sub(cc,'''        appeared = true
        settledOutside = false
        scheduleCheck()''','''        appeared = true
        settledOutside = false
        if placement != nil { ZT99.log("appear frame y=\\(Int(global.minY))..\\(Int(global.maxY))") }
        scheduleCheck()''')
sc='Demo/ZTronScrollViewDemo/SheetScreen.swift'
sub(sc,'''        presented = true
    }
}''','''        ZT99.log("present start=\\(SheetArgs.start)")
        presented = true
        if ProcessInfo.processInfo.arguments.contains("-ZT99Expand") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) { ZT99.log("expand to large"); detent = "large" }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { ZT99.log("END \\(SheetProbe.shared.summary.prefix(120))") }
    }
}''')
print('patched')

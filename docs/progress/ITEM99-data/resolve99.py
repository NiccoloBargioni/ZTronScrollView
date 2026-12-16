import sys,re
T=sys.argv[1]
p=f"{T}/Sources/ZTronScrollView/Position/PositionDriver.swift"; s=open(p).read()
s=re.sub(r'<<<<<<< ours\n.*?=======\n.*?>>>>>>> theirs\n','''        if o != state.peek.presentationOffset { state.placeInitialOffset(o) }
        initialAnchorHeld = true                             // after the write: setting the offset is an intervention
''',s,count=1,flags=re.S); open(p,'w').write(s)
p=f"{T}/Sources/ZTronScrollView/State/ZTronScrollState.swift"; s=open(p).read()
s=re.sub(r'<<<<<<< ours\n(.*?)=======\n(.*?)>>>>>>> theirs\n',r'\1\2',s,count=1,flags=re.S)
assert '<<<<<<<' not in s
old='        if isInFirstLayoutTurn, !isResizeOpen {'
assert s.count(old)==1; s=s.replace(old,'        if isInFirstLayoutTurn, !isResizeOpen, ZT99.fix1 {'); open(p,'w').write(s)
p=f"{T}/Sources/ZTronScrollView/State/ScrollStateTypes.swift"; s=open(p).read()
s=s.replace('public enum ZT99 {','''public enum ZT99 {
    static let fix1 = ProcessInfo.processInfo.arguments.contains("-ZT99Fix1")
    static let fix2 = ProcessInfo.processInfo.arguments.contains("-ZT99Fix2")''',1); open(p,'w').write(s)
p=f"{T}/Sources/ZTronScrollView/Gesture/UIKit/ControlClaim.swift"; s=open(p).read()
old="        if placement != nil { Self.zt99(self, walked.attribution) }"
assert s.count(old)==1
s=s.replace(old,old+'''
        if ZT99.fix2, walked.attribution?.outcome == .outside,
           let presenting = SheetSceneWalk.foregroundScenes().flatMap(\\.windows).compactMap(\\.rootViewController)
            .flatMap({ SheetDetector.presentationChain(from: $0) }).compactMap({ $0 as? UIViewController }).first(where: { $0.isBeingPresented }) {
            settledOutside = false
            ZT99.log("FIX2 waits for the presentation, coordinator=\\(presenting.transitionCoordinator != nil)")
            presenting.transitionCoordinator?.animate(alongsideTransition: nil) { [weak self] _ in ZT99.log("FIX2 presentation ended"); self?.scheduleCheck() }
        }'''); open(p,'w').write(s)
print('resolved')

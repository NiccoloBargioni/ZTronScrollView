# How the temporary UIKit probe is hooked in (DBG-s4; never committed)

1. Copy `DiagProbe.swift.txt` to `Demo/ZTronScrollViewDemo/DiagProbe.swift`. The log path inside (`Diag.path`) is hard-coded to the session
   scratchpad: change it. The probe is demo-only UIKit (the library scope gate does not look at `Demo/`).
2. `Demo/ZTronScrollViewDemo/UIKitControlsScreen.swift`, last lines of `UIKitControlsScreen.body`:
       .padding(8)
       .background(DiagProbe())          // added
3. `Demo/ZTronScrollViewDemoUITests/UIKitControlsUITests.swift`, `launch()`: add the launch argument when the env var is set
       + (ProcessInfo.processInfo.environment["ZS_DIAG"] == "1" ? ["-ZTronDiag"] : [])
4. Run with `TEST_RUNNER_ZS_DIAG=1 ZS_DIAG=1` (lane-diag.sh does; it builds a scratch copy of the tree so the real tree stays clean).

What it logs: `WIN touch began|moved|ended|cancelled` for the first touch of every sequence from a passive window recognizer (hit view class + every
non-system gesture recognizer of the touch with its state and cancelsTouchesInView), and `CTRL <UIControl subclass> event touchDown|upInside|
touchCancel|valueChanged|primary` for every UIControl found in the window (UIAction handlers added by a display-link scan).

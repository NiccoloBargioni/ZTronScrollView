# UIKITPAN-s3 → SHEET S3 hand-over (D95) · 2026-11-08

Branch `claude/uikitpan-u3-u5-dcb75f`: S2 (e7c060e) merged at 98ebadc, U3 at 0efa652. Handoff: `docs/progress/UIKITPAN-s3.md`.

Where S3 plugs in:
- `ZTronDragPathSelector.select` (`Gesture/UIKit/UIKitPanPath.swift`) runs `SheetPathSelector.select` first and maps `.proxy(r)` →
  `ZTronDragPath.sheetProxy(r)`. The adapter (`PanGestureAdapter.body`) builds `ZTronDragPathInput`, but sets only
  `sheet.yieldsToSheet`, `sheet.scenarios` (latched) and `sheet.osMajor`. `sheet.attribution` stays `.unresolved` and
  `sheet.sceneSource` keeps its default, so `.sheetProxy` never happens yet. S3: fill those from `SheetDetector`, then branch on
  `path` in the adapter (today `.sheetProxy` falls through to the SwiftUI attach, because only `path.usesUIKitPan` is read).
- `coordinator.dragPath` holds the live path, and `coordinator.sequenceUsesUIKitPan` is latched at the touch-down. The pinch is
  recognition-only while that latch is true. S3 can widen it (e.g. `dragPath != .swiftUI`) if the proxy also takes the pinch values
  from the observer.
- `ZTronDragPathState` (`@StateObject` in the adapter) is the latch box and the N detector flag. Its `uikitShell` slot is
  AnyObject; give the proxy shell its own slot.
- `GestureAttach.uikitPan` disables SwiftUI's pan and observer (18+ arm). S3 needs a twin input for the proxy on ≤ 17
  (`GestureMask`), or a generalised name.
- `UIKitObserverAttach.anchorForm` keeps the D31 anchor in the background for N-latched views (structure-stable flips). Sheet views
  will want the same, because the proxy is on by default.

Changes to S2's files: only `ZTronUIKitPanOptIn.swift` changed (`.inNativeScrollView = 1 << 0`, with D91's warning in its doc).
No `Sheet*.swift` file and no Sheet test changed.

The files are free for S3 once U4 is done with them (U4 touches the demo and scripts, not these sources, unless a lane finds a
bug). Message the UIKITPAN U3–U5 session (branch `claude/uikitpan-u3-u5-dcb75f`, via the parent `local_f8af3d20…`) before editing them while U4 runs.

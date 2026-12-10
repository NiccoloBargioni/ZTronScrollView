---
name: swiftui-175-pager-sheet-large-only
description: "SwiftUI 17.5: a sheet whose TabView(.page) page holds ANY UIKit view (even an inert UIViewRepresentable) opens large-only; repeating .presentationDetents inside the page avoids it; later insert / removal does not help (SHEET-s4, 2026-11-08)"
metadata:
  node_type: memory
  type: project
  originSessionId: bbfce098-96ae-4e5a-a1bc-b2c7c5868285
  modified: 2026-11-17T18:05:03.177Z
---

Measured in SHEET-s4 (branch `claude/sheet-s4-parity`, `docs/design/SHEET-parity.md` §3 (d) P2, §5 item 10) on 17.5, with a sheet
(detents medium + large) holding a `TabView(.page)` of SwiftUI's own `ScrollView`s:
- an inert `UIViewRepresentable` (no recognizer, no code) in each page's background → the sheet's `detents` read `[large]` and it opens
  large (P2: top 69 instead of 399). The proxy (d) and the UIKit pan (c) probes do the same; moving or not moving a recognizer is irrelevant;
- inserting the view 1 s after the page appears switches the open sheet to large; removing it 1 s after does not bring medium back;
- repeating `.presentationDetents([.medium, .large])` inside the page keeps both detents (P2 = native);
- 18.0, 18.5, 18.6, 26.5, 27.0 keep both detents; a representable at the sheet root (outside the pager) is harmless on 17.5.

**Why:** a page that has held a platform view publishes its own detents (default `[large]`) over the sheet's; any library UIKit anchor
in a ZTron view inside a pager page in a sheet trips it.

**Solved by S1's hit route (SHEET-s5, 2026-11-08, branch `claude/silly-poitras-7287e7`, design §5 items 3 and 10):** no UIKit view
enters SwiftUI's content. A SwiftUI leaf reports the viewport's `.global` frame (window space in a sheet on 17.5 / 18.5 / 27.0); one
main-queue hop later a scene walk finds the topmost sheet, hit-tests its root view at the viewport's centre, and the proxy goes into the
deepest UIKit view holding the viewport (in a pager: the page cell's hosting view). Detents and the app's `selection` binding survive.
Rejected: re-declaring the detents or restoring UIKit's (the app's `selection` binding goes stale), the proxy on the root view (the sheet
tracks it instead of the pager). 27.0 aborts on a hosting-view hit test inside SwiftUI's graph update: all UIKit work runs one hop later.

**How to apply:** never put a platform view inside a ZTron view's content or background where it can sit in a pager page (D60's shell,
D31's observer on 16, an occlusion mark on ≤ 17 all reopen this); host UIKit outside SwiftUI's content via the hit route. Any UIKit route
needs a P2-style row on 17.5 (pager in a medium sheet: detents, top, selection), and on 16 via the M1 lane.
**Native too, and D101's claim (UIKITPAN-s5, 2026-11-17):** on 17.5 a SwiftUI `Slider` or `Toggle` (UISlider / UISwitch there) in
the page makes the native pager sheet large-only as well (P2 top 69, detents `[large]`). The control claim's representable anchor
did it to a page without controls (`docs/design/UIKIT-control-claim.md` §8).
**Fixed for the claim on `claude/uikitpan-u3-u5-dcb75f` (D102 969b38d, D103 3d394b3; design §9.3, §10.7):**
- On 17.x a pure SwiftUI leaf stores the viewport's `.global` frame and reads `@Environment(\.undoManager)`.
- That value is the hosting window's own `NSUndoManager`: distinct per window, and the same through sheets, pager pages and
  covers. A sheet's root content first reads nil, then gets the change 5–12 ms later.
- The recognizer goes on the window whose undo manager matches. No UIKit view enters the content, and D88's picker probe goes
  on that window too.
- P2 on 17.5 reads 399 with medium + large in 16 / 16 launches (the claim, the picker opt-in, both, and each with a key overlay
  window), as native.
- D103's 4-OS matrix was paused on 2026-11-17: [[uikitpan-s5-gate-kit]].
See [[sheet-drag-sharing-on-18x]] and [[feedback-parity-without-appeal]].

# SHEET-s6 handoff · 2026-11-08 · Opus 5.5 · S2 "core" of `docs/design/SHEET-parity.md` §10 (D87, D89)
Status: done. The pure, UIKit-free core of the sheet drag source, with unit suites. No shell, no proxy, no wiring (S3); nothing pushed or
merged.

Branch: `claude/sheet-s2-core`, cut from `claude/silly-poitras-7287e7` at 9c32495 (D89).

Changed:
- `Sources/ZTronScrollView/Gesture/UIKit/SheetDetector.swift` (new, §5 item 1):
  - `SheetPresentationNode`: the protocol a view controller adapts to (presented, parent, presentation kind, being dismissed);
  - `SheetPresentationKind`: sheet, adapted popover (counts while in effect), popover, other, not presented;
  - `SheetDetector.attribute(roots:contains:)`: the hit route's scene walk. Windows front to back, each presentation chain top-down; the
    first node whose root view hit-tests the viewport decides: `.dismissing` if it or a presenter below it is being dismissed, else
    `.sheet` / `.outside`; nothing → `.unresolved` (today's path until the next appearance);
  - `attribute(viewControllerChainFrom:)`: the representable route's chain walk (18+ fallback);
  - `needsRebuild(from:to:)`: re-attribution;
  - `SheetSceneSource`: the extension-safe window source (D91).
- `.../Gesture/UIKit/ZTronUIKitPanOptIn.swift` (new): public `ZTronUIKitPan` (`.inSheet`, `.standard = [.inSheet]`), the environment
  value and `ztronScrollUIKitPan(_:)`. D60's `.inNativeScrollView` is left to U3 (raw value 1 << 0 kept free).
- `.../Gesture/UIKit/SheetProxyCore.swift` (new):
  - path selection (`SheetPathSelector`: yield → opt-out → sheet → today; the hit route needs a window source; the representable
    route only from 18 and only when preferred);
  - mirroring (`SheetProxyMirror`, item 2): the proxy's UIKit bounds equal our `PanEnvironment` bounds, the refresher's hold left to
    the control; bounce flags per axis; one touch while zoom is on;
  - idle sync (`SheetProxySync`, item 6), the catch at touch-down;
  - R2 (`SheetRelease`, `SheetMoveWatch`, item 5);
  - the tree route's placement (`SheetNestPlacement`, item 7);
  - the cancel rule and the touch-down mark (`SheetTouchGate`, `SheetMarkSource`, items 8 and 9).
- `.../Gesture/UIKit/SheetRefreshBridge.swift` (new, item 11): the control owns the top pull of a vertical view, other edges stay ours;
  the begin / end hand-off; the mirrored hold.
- `Gesture/PanSession.swift`, `Gesture/ReleasePipeline.swift`: `ReleaseRequest.springBackVelocity` (nil = unchanged behaviour), so R2
  seeds the spring-back with the pan's velocity as UIKit and S1's probe do.
- `scripts/check-uikit-scope.sh`: §7 C1's move. `UIScrollView` goes from FORBIDDEN to SCOPED; `UIScrollViewDelegate`,
  `UISheetPresentationController`, `UIPresentationController` and `UIViewController` join SCOPED; 14 fixture lines check both patterns
  before every scan.
- `scripts/coverage-uikit.sh`: the four new suites join `--run`'s unit run.
- Tests (new): `SheetDetectorTests`, `SheetPathTests`, `SheetProxyCoreTests`, `SheetRefreshBridgeTests`.

Decisions (D91, recorded in `Orchestration.md`; D90 is FIRSTLAYOUT-s2's, on 2e4cbc5):
- **Opt-out shape: §4's first option, no reason against it found.** `ztronScrollUIKitPan(_:)` with `.inSheet` in the default set.
  S5's SPEC text must warn about one trap: the set names every scenario, so an app that writes `.ztronScrollUIKitPan(.inNativeScrollView)`
  (after U3) turns the sheet path off below it; the docs show `[.inSheet, .inNativeScrollView]`.
- **Scene source:** in an app, `UIApplication.shared.connectedScenes`. In an app extension (`Bundle.main` is an `.appex`), the last window
  `UIWindow.didBecomeKeyNotification` reported. With neither, the path is unavailable and the view keeps today's path. The
  representable route needs no scene source. S3 must check whether naming `UIApplication.shared` in the package breaks an extension
  build (`APPLICATION_EXTENSION_API_ONLY`); if it does, the notification source is used everywhere.
- **Idle sync while the control refreshes:** the inset and our offset are not written (the control holds both); size, bounces and the
  other fields are, so content that grows during a refresh can be reached. UIKit also owns the offset during the control's inset
  animation (`isAnimatingRefreshInset`), not only while tracking, dragging or decelerating.
- **The attribution order is top-down.** A root view under a sheet that overlaps it is attributed to the sheet. That is harmless because
  the pan needs the mark (item 9), but it is unconfirmed on ≤ 17, where there is no mark.
- **The mark matches by touch-down time** (UIKit gives both recognizers the same touch-down event; 0.1 ms tolerance), so a stale mark never
  confirms a later touch.
- **The nested frame is written only while the outer proxy is idle**: it is constant under scrolling.

Open (S3 unless noted):
- Everything in the shell: the reporter, the scene walk's UIKit side, host placement and re-validation, the proxy, the `repr` mark, the
  refresh-control bridge, the adapter switch and its latch, the `PanCoordinator` / `ReleasePipeline` hooks, DEBUG counters, and
  §5's open rows (K2, K13, K16, nz G1 / G4, zn G4, the mark on ≤ 17, the refresh trigger at large).
- `bouncesHorizontally` / `bouncesVertically` are iOS 17.4+. `SheetProxyMirror.needsPerAxisBounce` names the geometries that 15.0–17.3
  cannot express (one axis scrolls without bouncing beside one that bounces); S3 measures whether that matters.
- R2's catch velocity (`caughtAt` / `caughtVelocity`): the shell must read our motion's velocity at the touch-down `SheetProxySync.catches`
  reports.

Next:
1. S3: the shell, built on these types. The proxy subclass answers `touchesShouldCancel` with `SheetTouchGate.touchesShouldCancel`; its
   pan's `shouldBegin` asks `SheetTouchGate.shouldBegin`; `didScroll` → `SheetProxySync.acceptsDidScroll`; every frame →
   `SheetProxySync.write`; `willEndDragging` → `SheetRelease.request` into `endDrag` with an empty tracker.
2. S4: the UI matrix. S5: SPEC S2 / S12 / S14, CLAUDE.md, and the opt-out trap above.

Tests (iOS 27.0, private `simctl clone`, deleted after; the coverage lane under `ztron-ui-lane.lock`):
- Unit: 123 tests in 9 suites green (the four new suites plus the existing `Gesture/UIKit/` ones). Regression for the `endDrag` change:
  ReleasePipeline, DelegateOrder, DelegateModifier, PanSession, ContentOverlay, UIKitPanSession, UIKitPanDecline, RefreshLift,
  HeaderState: 119 tests green.
- `scripts/build.sh` green. `scripts/check-uikit-scope.sh`: 14 fixtures pass, 0 violations.
- `scripts/coverage-uikit.sh --run`: PASS, 100 % lines in every file under `Gesture/UIKit/` (unit run + UIKitObserverUITests preferred and
  forced, 8 tests each, 1 skipped, 0 failures).
- Fixed on the way: `needsPerAxisBounce` flagged an axis that does not scroll (now asks `bounds(of:).isScrollable`); `#expect` Int-literal
  sum and mutating-call-in-macro gotchas in the new suites.

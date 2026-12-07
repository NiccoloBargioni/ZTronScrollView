# SHEET-s6 (S2 core): 2026-11-08

- Branch `claude/sheet-s2-core`, cut from `claude/silly-poitras-7287e7` 9c32495 (D89). Not pushed, not merged.
- Pure, UIKit-free core in `Sources/ZTronScrollView/Gesture/UIKit/`: SheetDetector.swift, SheetProxyCore.swift,
  SheetRefreshBridge.swift, ZTronUIKitPanOptIn.swift (public `ZTronUIKitPan`, `.standard = [.inSheet]`, `ztronScrollUIKitPan(_:)`).
- `ReleaseRequest.springBackVelocity` (nil = old behaviour) for R2's spring-back seed.
- Scope gate: UIScrollView moved FORBIDDEN → SCOPED, plus UIScrollViewDelegate / UISheetPresentationController /
  UIPresentationController / UIViewController; 14 fixture lines self-check.
- D90 is FIRSTLAYOUT-s2's (2e4cbc5). S2's decisions = D91. Next free D92.
- Handoff: docs/progress/SHEET-s6.md. S3 entry points listed there under "Next".

## Debug: SheetYieldTests.flippingTheFlagCostsTheContent… on 26.5 (2026-11-08)
- Pre-existing, not S2. Fails at main 426cb4d (5 of 6 fresh processes), e7c060e (3/3), U3 merge 98ebadc (2/3); always the `preferred` case.
- Cause: SwiftUI's first-use window (D43). A per-flip trace: early in the process every flip re-runs the content once for the flag AND the
  unrelated key (host=2, [3..8] both); a few seconds in both go quiet (host=1, [1,1,...]). The test failed when the unrelated-key run fell
  after the window. With the knobs (no isEnabled flip / no adapter re-read / no onChange) a warm process gave 0 in every mode.
- Fix: branch `claude/sheetyield-first-use` (from main 426cb4d), commit 7524b9f, test only: `FirstUseContent<Tag>` per case + warm-up
  until a round costs 0; assertion unchanged. 26.5: 3/3 alone, 3/3 in suite; 17.5 / 18.5 / 27.0 suite + alone green.

# UIKITPAN-s5 handoff · 2026-11-09 → 2026-11-16 · Opus 5.5 (side session; U5 of docs/design/UIKIT-pan.md + open item 47)
Status: partial. U5 docs done; open item 47 (option B, user 2026-11-09) designed and measured on 17.5 / 18.5, **waiting for the
user**: the S2 text (`docs/design/UIKIT-control-claim.md` §5) and the §7 choice. Nothing of the claim is in `Sources/`. Branch
`claude/uikitpan-u3-u5-dcb75f`; nothing pushed or merged into main.

Changed:
- deddd74: SPEC S2 / S12 and CLAUDE.md text for D60 N (user-accepted 2026-11-09, "approvato").
- fbce9da: U5 docs: parity row 64 (26+ opt-in), STATE rows, NESTED §6.1, ZTRONPAGES §5 items 3–4, SHEET-spike, Orchestration
  items 13 (a) / 14 / 47, the D47 note (SHEET-s3's branch-local "D47" is a different, refused proposal; nothing renumbered).
- ca8b44a: demo `NativeScrollProbe.page()`: in `nativePage` the old reader returned the page offset as 0 by construction (the page
  holds the wheel picker, so it was taken for the inner scroll view); U4's "the page does not scroll" checks held regardless. New
  sanity row `UIKitPanUITests.testPageDragScrollsThePage`.
- 7586821, 61a34cc: `docs/design/UIKIT-control-claim.md` (item 47 option B: route, measurements, S2 draft, options).
- Orchestration: item 47 state, new open item 66 (below).

Decisions (measured, proposed in the design; the user decides §5 / §7):
- Claim after 4 pt of mostly horizontal travel, not at touch-down: touch-down also took a 60° diagonal (17.5: slider 23 where
  native and today scroll, y 120 / 121).
- Prevent only recognizers on vertical-only `UIScrollView`s: preventing everything stops the switch's own pan / long press
  (17.5 slow Toggle drag T 0); the page-pan wait (`shouldBeRequiredToFail(by:)`) changed nothing.
- Walk up to four superviews for `UISwitch` (the hit view is three levels inside it on 17.5 and 18.5).
- Host stop (B2): the 17.5 fast Toggle flick fails because SwiftUI's hosting-view recognizer begins before the switch's pan;
  stopping it for claimed switch drags fixes it (2 / 2).
- Trade-off: with an app drag gesture above the page, native gives that gesture the drag and the control does not move; the claim
  does the reverse. One SwiftUI recognizer per hosting view carries every gesture, so no measured rule keeps both setups native.
  Recommendation: B2 + an opt-out for apps with such a gesture (S11 member, name open).

Open:
- Item 47: the user's answer to §5 / §7. Then implement per design §4 (core + shell + unit + UI rows + the full demo suite on
  17.5 / 18.5 / 26.5 / 27.0 + coverage + scope gates), the strict XFAIL of `testSliderDragMovesOnlyTheSlider` becomes a pass.
- Open item 66 (new): a vertical drag that starts on a Slider's thumb (17.5, 18.5) or a Toggle (17.5) does not scroll a plain
  ZTron view (native scrolls; 150 ms content delay). Owner open.
- Pre-existing on main, not this branch's: wheel `Picker` rows of `UIKitControlsUITests` on 27.0 / 26.5 / 18.5; 18.5 `SheetUITests`
  Y rows (open item 10).
- 15.x / 16.x not runnable on this Mac (M1 lane pending).

Next:
1. Wait for the user's §5 / §7 answer (asked 2026-11-16).
2. On approval: build from design §4 on this branch (spike code on local `claude/uikitpan-claim-wip`, measurement only, never
   merged; `ClaimDiagUITests` holds the diag cells).
3. Then the final UIKITPAN report to the parent session.

Tests:
- `UIKitPanUITests` controls rows + sanity row (5) at ca8b44a: 5 / 5 on 17.5, 18.5, 26.5, 27.0 (preferred).
- Spike rounds (`ClaimDiagUITests` on the WIP branch, 17.5 + 18.5): 121 cells / OS (rules), Toggle walk, fast flick, page wait,
  recognizer-state probe, host stop, page cells with the fixed reader, app-gesture cells; tables in design §3.
- Private clones u5-175, u5-185, u5-265, u5-27; one demo UI lane machine-wide under the lock.

Usage: not tracked this session.

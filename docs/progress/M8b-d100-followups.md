# M8b-d100-followups handoff · 2026-12-07 · Opus 5.5 (written at the machine move from the orchestrator's notes)
Status: partial. The workflow `d100-followups` (run wf_2255827f-f84, launched 2026-11-17 13:15 from d41c843) ran three
tracks in scratch worktrees, and `item68-rest-expanded` (run wf_bab5b5b5-e2a, 15:10) was queued behind them. None of them
closed: their agents never wrote a handoff, and a reboot cleared the scratch folder. Only commits survive:
- header-first-use (items 64, 65 and 70; items 87–92 and D106–D107 reserved): this branch. f2dea10 fixes item 65
  (`HeaderFittingContentTests.motion` counts drawn display frames; test-side). 07b9775 fixes item 64 (a `scroll(to:)` or
  `setContentOffset` made in `onAppear`, before the viewport's first report, survives the first layout: `FirstLayoutMotion`
  in `ZTronScrollState`, demo `-ZTronSeamAppearScroll`). Their commit messages list the targeted hosted suites they ran.
  Item 70 (the first drag after hosting draws the header one frame ahead on the preferred path) was work in progress on top
  of 07b9775 and is lost; its last hosted runs, fix70-27 and fix70-175 (78 tests in 6 suites), had 6 and 4 issues, not
  analysed.
- d100-seams (`claude/d100-seams` = d41c843; items 67 and 71–75; items 81–86 and D104–D105 reserved): probes for items 67
  and 71–74 (`SeamProbeTests`) and fixes behind a DEBUG switch. Nothing was committed; the work is lost. The probes ran each
  case with the fixes off and on, so their red rows on 27.0, 17.5, 18.6 and 26.5 were partly expected; a full hosted run of
  the work in progress on 27.0 had 42 issues (11 known).
- d100-cost69 (`claude/d100-cost69` = d41c843; item 69: replicate, attribute, cut; items 78–80): a first cut
  (`c69-cut1.patch`) was built and installed; its measurements were not read. Nothing was committed. This track had
  reserved D103, which UIKITPAN-s5 has since used for its own decision (2026-11-17): take a new number.
- item68-rest-expanded (`claude/d100-rest-expanded` = d41c843; D108, items 93–96): only its brief exists,
  `m8b-s8-resume/d100/rest-expanded.md`. G0b (UIKit's large title by content length) was waiting for the UI lane. Not started.

Changed: f2dea10 and 07b9775 (above); 2026-12-07: `docs/design/M8b-s8-d76-magnified.md` now holds §17, §18 and the user's
ruling §18.11; the Next lines of `docs/progress/M8b-d100.md`.
Decisions: none new. The user's ruling of 2026-11-17 ("Accetto tutte", §18.11) is recorded in the design doc above.
Open: 07b9775 and f2dea10 were not reviewed and not run in a full suite (the orchestrator's integ-7 and verify never ran);
items 67, 69, 70 and 71–75 stay open; item 68 is still to build.
Next:
1. Review 07b9775 and f2dea10; run FirstUseWarmTests, HeaderFittingContentTests, ScrollToTests, TargetPresentation,
   LayoutHost and HeaderSafeAreaInset hosted on 27.0 and 17.5, then SeamLabUITests.testAppear.
2. Redo the lost tracks: d100-cost69 first (D100 waits on item 69's cut), then d100-seams and item 70, then item 68's
   builder from its brief. Re-check D-numbers and item numbers from main and `git log --all` before using any.
3. integ-7: merge the follow-ups, then fold D100 onto the HT6 fold (`claude/m8b-fold-ht6`, once
   `claude/cool-stonebraker-0015c9` has fast-forwarded to it).
Tests: the tracks' runs are logged in `m8b-s8-resume/d100/PROGRESS.md` on the branch `archive/notes-2026-12-07`. They ran on
trees with uncommitted work (`d41c843+wip`, `07b9775+wip`), so none of them tests a committed sha.
Usage: n/a.

## Review of 07b9775 and f2dea10 (Next 1) · 2026-12-07 · Fable 5.1 on the new Mac (Xcode 26.4.1, iOS 26.4.1 / 18.2 only; `docs/progress/MACHINE-SETUP-2026-12-07.md` on main)
Both commits read in full against this branch (b5838d4) and the state code they lean on. **No blocking defect in either.**
Findings, heaviest first.

f2dea10 (item 65, `HeaderFittingContentTests.motion`, test-side only):
1. `Motion.maxStepFraction` changed meaning for every caller (per display frame of the step's interval, not per sample).
   `HeaderFittingScrollHostedTests` (D100) calls `F.motion` and asserts `maxStepFraction <= 0.25` in three rows (l. 203,
   353, 355) and inherits the looser judge without a word in the commit, which names only HeaderFittingContentTests. The
   rows are on-curve checks, so the new meaning is the right one for them too, but that suite belongs in item 65's re-run
   list (run below). `FirstUseWarmTests` (07b9775) uses the new judge knowingly.
2. A step under half the change is excused whatever a sampler stall's length (`span = own` once `own > stallFrames`): a
   45 % step over a 4-frame stall passes at 11 % per frame. The doc comment says so; it is the design's trade-off. Read a
   pass under heavy load with its `worst` tuple (the description prints it), not as a smooth curve.
3. `frameCount` assumes 60 Hz (`* 60`), like `HeaderSafeAreaInsetTests`: right on the simulators, to revisit on a 120 Hz device.
4. `aStalledSamplerJudgesThePinnedCurve` stalls with `Thread.sleep` inside the display-link tick: deterministic and cheap.
   `Sampler.ticks` is never reset between grow and shrink (harmless: modulo).

07b9775 (item 64, library + tests + demo):
1. Token guards. `firstLayoutOffset` and `resumeFirstLayoutMotion` require `held.token == transactionToken`. For
   `setContentOffset` the held token is nil and `cancelMotion()` (in its batch) nils `transactionToken`, so the guard holds;
   for `scroll(to:)` the token is the fresh generation. Checked at `cancelMotion`, `finishTransactionMotion`,
   `beginIntervention`. One edge: a pre-layout `scroll(to:)` whose SwiftUI completion fires before the first layout
   (`finishTransactionMotion` nils the token: only when the layout takes longer than the animation) drops the held command,
   i.e. the old behaviour. Acceptable.
2. The first layout's `applyViewport` branch returns early inside the batch when the insets did not change (`guard
   insetsChanged`), so `firstLayoutOffset` is skipped there. Covered anyway: `resumeFirstLayoutMotion` after the batch
   writes an unanimated `scroll(to:)`'s target, and an unanimated `setContentOffset` was never re-based in that case.
3. The laid-out predicate `viewportSize.width > 0 && viewportSize.height > 0` is spelled four times (ZTronScrollState ×2
   plus `hadViewport`, ContentTransform, HeaderLift). A `ScrollMetrics.isLaidOut` helper would keep them in step. Style;
   not changed here.
4. `TransformHost` draws `offset = .zero` before the first layout and animates only the spare scalar `w` (= the token). At
   the layout `w` returns to 0 in an unanimated write while the app's 1.2 s animation on it may still run: drawn nowhere,
   but on 17.x (which keeps residuals) the effect keeps evaluating until that animation ends. A question for the next full
   17.x run, not a finding: the commit reports the hosted rows (curve per frame, end state) green on 17.5.
5. `noteAnimatedTransaction` tells the warm's transaction apart by `animation != FirstUseWarm.animation`: an app's own
   `.linear(duration: 0)` is taken for the warm (equivalent to unanimated, so no effect).
6. The new `FirstUseWarmTests` rows are timing-based (`maxStepFraction <= 0.05` on the linear path is 3.5 frames' worth):
   expect load flakes on an 8 GB host; re-run alone before blaming the change.
7. **Xcode 26.4.1 (Swift 6.3.1) did not compile this branch's test target** (the library compiles, with the two concurrency
   warnings main's 9110936 removes: `ViewportSpaces.swift:74`, `ScrollObservers.swift:264`):
   `HeaderFadeMathTests.swift:305` "unable to type-check this expression in reasonable time" (an array literal of
   `Color.red.opacity(_)` inside `#expect`; typed `let expected: [Color]` first) and `ContentAnimationTickTests.swift:148`
   "closure captures 'probe' before it is declared" (`Host.body` used the `probe` property in the `base` closure and then
   shadowed it with `let probe = probe`; the closure now says `self.probe`). Both fixed test-side in this session's commit
   on this branch; neither file exists on main. Swift 6.4 (Xcode 27) accepted both. Every other error in that build log
   ("'@const' value should be initialized with a compile-time value", "@section attribute") was the macro expansion's
   cascade from those two and went away with them.

### Runs on this Mac (b5838d4 + the two test-side fixes)
- iOS 26.4.1, iPhone 17 Pro (stock device, one lane, host otherwise idle): the handoff's six suites plus
  HeaderFittingScrollHostedTests, `scripts/test.sh -only-testing:…` ×7 → **88 tests in 7 suites passed** in 722 s, no
  Observation feedback-loop warning; per suite: HeaderSafeAreaInsetTests (40.682 s); FirstUseWarmTests (104.073 s); LayoutHostTests (122.894 s); TargetPresentationTests (145.365 s); ScrollToTests (199.444 s); HeaderFittingScrollHostedTests (586.506 s); HeaderFittingContentTests (721.769 s); .
  This is not the handoff's 27.0 / 17.5 pair (not on this Mac): those lanes are still owed by a machine that has them.
- iOS 18.2, iPhone 16 Pro (stock, one lane): the same seven suites → **88 tests in 7 suites passed** in 721 s.
- Demo UI, iOS 26.4.1: `scripts/test-demo-ui.sh … -only-testing:ZTronScrollViewDemoUITests/SeamLabUITests/testAppear` →
  **passed** (13.6 s; the demo project builds on Xcode 26.4.1, about 5 min cold). The UI test target prints 1239 warnings on
  this SDK (XCUITest's `XCUIElement` / `XCUIApplication` members are main-actor isolated in the 26.4 SDK and the tests call
  them from nonisolated contexts; 483 in HeaderUITests, 212 ShortCollapseUITests, 181 SeamLabUITests, 155 RefreshUITests,
  145 PanUITests): noise on every demo lane here, not fixed.
- Host (Swift 6.3.1): `scripts/test-physics.sh` 119/119, `scripts/test-arbitration.sh` 39/39 (run on main 4bff281; the
  packages are the same here).
Next 1 is done except the 27.0 / 17.5 lanes themselves, which no machine in reach has. Next 2 and 3 are untouched.

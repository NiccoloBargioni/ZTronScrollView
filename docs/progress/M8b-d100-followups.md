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

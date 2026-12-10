# M8b-d100-pause handoff · 2026-12-10 · Opus 5.5 · xhigh
Status: paused by the user after item 68, to be resumed the following week from a new session on another computer and another account.
Changed: no library code in this commit. It adds this handoff, the script for the remaining tracks (`docs/progress/d100-workflow/`), a new RESUME HERE entry in Orchestration.md and a STATE row.
Decisions: none new. The rulings in force are listed below.
Open: item 83 (a)/(c), item 78, the fold-candidate verify and its check, then the fold.
Next: follow "Resume on a new machine" below.
Tests: none run for this commit (docs only). The finished tracks' results are listed under "Done", and their handoffs hold the evidence.

## Where things stand

The D100 follow-ups ran as one workflow (`d100-followups-r2`, run wf_ff83dfc0-d73), one track at a time, each track building on the previous track's branch head. The user paused it at the end of item 68. The tracks below are done. Their commits form a linear chain from `claude/m8b-integ-7` (9fe6e3a), and this commit sits on its head.

| Track | Branch | Head | What it did |
|---|---|---|---|
| d100-cost69 | claude/d100-cost69 | 35c4c64 | Item 69 replicated and bounded. The residual is item 78 (open): +0.15 ms on the start row at n (27.0 preferred), +9 % forced n p95. Items 79 and 80 were opened. Docs only. |
| d100-seams | claude/d100-seams | b4eebd7 | Items 67, 71–74 fixed at the cause. Item 75's row now measures the catch. Items 81–86 opened. |
| d100-seams2 | claude/d100-seams2 | b8aafda | Items 83 (b), 84 and 85 fixed, plus the item 81 edge. 83 (a)/(c) are blockers that need a design (items 116–119). |
| d100-first-use | claude/d100-first-use | f1c19fb | Items 87, 89 and 90 fixed; 88 and 92 closed. Item 70 is not reproduced (item 91: S4's dropFirst(2) kept). Items 64 and 65 reviewed. |
| d100-rest-expanded | claude/d100-rest-expanded | f6f4e7d | Item 68, `.collapse(rest: .expanded)`: built as D108. The UIKit large-title reference (G0b, 27.0 and 17.5) changed the design: content that fits rests expanded, content that overflows by less than the travel snaps to the nearer end (as `.nearestEnd`), long content is untouched. Items 93–96 opened. The functional suites are green except load flakes (first-use class on 17.5); demo UI 58/58 on 3 lanes. Cost: the strict rule is not passed (see below). |

Only `claude/d100-pause` carries the chain. The branch names in the table are labels: on origin those branches are missing, or stale at d41c843 (claude/d100-cost69, -seams, -rest-expanded, claude/m8b-integ-6), so refer to the heads by sha and never check them out by name. `claude/m8b-integ-7` (9fe6e3a) is not on origin; the verify creates it at 9fe6e3a if it is missing.

Code branch to resume from: **`claude/d100-pause`** = f6f4e7d (the rest-expanded head) plus the commit that adds this file.
Notes archive: **`claude/ztron-notes-archive`**, an orphan branch with no code (see "Notes archive" below).
The tip: `claude/cool-stonebraker-0015c9` = ef9bf89 (pushed). It is an ancestor of the chain, so the fold is a fast-forward.

## What is left (in order)

The script `docs/progress/d100-workflow/d100-remaining.js` runs steps 1–4; step 5 is done by hand, after reading its result. It is the original script's remaining tracks, verbatim; the finished tracks' results are embedded and the machine paths are arguments.

1. **Item 83 (a)/(c)**, the user's ruling of 2026-12-09 ("Sì, prima del fold"): fixed before the fold, in three tracks.
   - **d100-resize83-design**: reproduce on the chain head and on the tip; trace frame by frame; enumerate the family; write `docs/design/M8b-d100-resize83.md`; commit docs only on `claude/d100-resize83`.
   - **d100-resize83-design-check**: an adversarial review of the design before any code.
   - **d100-resize83-build**: code with the check's must-fix amendments. The 83 (a)/(c) withKnownIssue rows become plain rows, with a probe row for each case; reverts show the rows go red. Suites: hosted 27.0/17.5, SeamProbe on 18.6/26.5, UI HeaderUITests, ShortCollapseUITests, SeamLabUITests and RefreshUITests on 27.0, 17.5 and 27.0 forced; A2 against the chain head. Items 120–125; D114 only if a decision is needed, and it goes to the user.
2. **Item 78**, the user's ruling of 2026-12-09 ("Tagliarlo prima del fold"): cut before the fold.
   - **d100-cost78** on `claude/d100-cost78`:
     - re-baseline;
     - deterministic attribution: per-frame counts, xctrace, thread CPU time, then a bisect;
     - cut at the cause;
     - prove the cut: the instrument shows D equal to T, a scratch revert brings the difference back, then timing on forced ×2 pooled, preferred ×2 pooled, 17.5 and Release.
     Stop rule: two instruments with no cause → stop and report. Items 110–113; D112 only if a decision is needed.
   - **d100-cost78-check** (adversarial), then **d100-cost78-fix** only if the check finds a must-fix.
3. **d100-integ7-verify.** Move `claude/m8b-integ-7` to the chain head (a fast-forward), then:
   - the gates;
   - full hosted 27.0/17.5;
   - full demo UI on 27.0 preferred, 17.5 and 27.0 forced, plus ShortCollapseUITests on 18.6/26.5;
   - cost: preferred ×2, forced ×2, 17.5 ×1, with item 78's pooled rows not dearer than the tip, then C2;
   - S4 and A2;
   - docs, with handoff `docs/progress/M8b-integ-7.md`.
4. **d100-integ7-check** (adversarial). On a must-fix: one fix round, then verify2 and check2.
5. **The fold**, after go from the verify (or verify2) and the check (or check2):
   - in a checkout of `claude/cool-stonebraker-0015c9`, confirm that ef9bf89 is an ancestor of the integ-7 head;
   - run `git merge --ff-only <integ-7 head>`;
   - `git push origin claude/cool-stonebraker-0015c9`. The user has allowed pushing this branch only, never main.
   On no-go, report the reds to the user with options.

Estimate made before the pause: about 2.5–3.5 days of wall clock for steps 1–4, on a machine where the lanes have the simulators to themselves.

## Waiting for the user (from item 68, raised by d100-rest-expanded)

Put these to the user when resuming. The workflow's agents are told not to change them.

1. **Item 94: long content.** UIKit's large title snaps to an end at a slow lift (20 pt back to expanded, 40 pt to collapsed), while `.expanded` leaves the header where it was released, as `.bounce` does. Options:
   - (A) document the pairing `.collapse(rest: .expanded)` + `snap: .immediately(at: [0, 1])`;
   - (B) make `.expanded` imply the two-end snap over long content.
   The agent named both options without a preference.
2. **Item 96.** `.bounce → .collapse(...)` switched at runtime away from rest now keeps `.bounce`'s picture until the rest. This fixes a one-frame 57 pt step but changes a non-default path; every other path draws as on f1c19fb (0 px). Accept or revert?
3. **Item 68's cost batch**: 27.0 preferred Debug, short content, 16 pairs per speed. It does not pass the strict rule.
   - `.bounce` on f6f4e7d against f1c19fb, the chain head before item 68 (the default path): frame median +14 % at n (10/16, p .23), +6 % at f; p95 and the start row equal. No sign test reaches significance, but equality was not shown.
   - `.expanded` against `.collapse`: n median +23 % (13/16, p .011). `.expanded` animates the spring-back inside the release window while `.collapse` rests; against `.bounce`, which runs the same motion, it is not dearer.
   - d100-cost78 re-baselines the default path on the final code and the verify judges it against the tip. The user can wait for that judgement or accept now. Data: `notes/m8b-s8-resume/d100/rex-cost-verdict.txt`.
4. **Item 93**, for the record: a slow short release settles in 0.41 s against UIKit's 0.13–0.18 s. **Item 95**: rows that were not run. See `docs/progress/M8b-rest-expanded.md`.

## User rulings in force (keep)

- D75, D76 (the crisp header through a scoped UIKit raster; `.stretch` content defaults to `.keepTextMagnified`), D77′, §16.11; D100 "Accept all twelve"; §17.7; round 6 "OK (a)".
- 2026-11-17 "Accetto tutte" (d76-magnified §18.11): D100 folds after item 69 is cut, together with item 68 (`.collapse(rest: .expanded)`; `.bounce` stays the default). Timing criteria: A9 (b′) with §17.7 and §18.7 items 1–4 (the tip as a config in every batch, one discarded warm-up rep, A3 against the tip, start-row p95 pooled over two batches).
- 2026-12-09 D109: the async-renderer lead is dropped and E is kept; the alternative is documented in d76-magnified §19.9.
- 2026-12-09: cut item 78 before the fold; fix item 83 (a) and (c) before the fold.
- 2026-12-10: pause after item 68 (this handoff).
- The bar, which applies always:
  - every animation is seamless, with no one-frame jump and no "known limits";
  - iOS 15–16 look differences are defects;
  - total main-thread cost per frame is at most native's, and the default path is never dearer than the tip;
  - S4 (no content body re-runs) and S7 (rotation keeps the visible center).
- Parity:
  - never fix one native behaviour by losing another;
  - scoped UIKit, Introspect or reflection only at 100 % coverage;
  - a contested behaviour becomes an API option with the recommended default;
  - a look change becomes an option, with the old look as the default.
- Permissions the user gave the previous session: push `claude/cool-stonebraker-0015c9` only (plus, at the pause, the two new branches `claude/d100-pause` and `claude/ztron-notes-archive`); never merge into main; ask before deleting anything to free disk space. A new session asks again before any push, and the fold's push needs the new account's write access to the GitHub repository.

## Resume on a new machine

1. **Repository.**
   - `git clone` origin and `git checkout claude/d100-pause` in that clone. It must be a normal clone, not a worktree: the script's default UI lane lock is `<repo>/.git/ztron-ui-lane.lock`. Otherwise pass `uiLock`. Agents create their own worktrees from it.
   - Optional: `git branch claude/m8b-integ-7 9fe6e3a` (the verify does it if missing).
   - Check out the notes branch in a separate worktree, outside the repository's working tree: `git worktree add ../ztron-notes claude/ztron-notes-archive`. Its `notes/m8b-s8-resume` folder is the workflow's `notes` argument.
2. **Toolchain.**
   - Xcode with the iOS 27.0 SDK.
   - Simulator runtimes iOS 27.0 (iPhone 18 Pro), 17.5 (iPhone 15 Pro), 18.6 and 26.5.
   - The project's scripts (`scripts/build.sh`, `scripts/test.sh`, `scripts/test-demo-ui.sh`, `scripts/test-physics.sh`, `scripts/check-uikit-scope.sh`) only; never raw xcodebuild.
   - Real iOS 15.0/16.0 runtimes need Xcode 26.x on macOS ≤ 14 (see the memory note `m1-mac-ios15-16-lane`).
3. **Memory.** The previous account's Claude memory is in the archive under `memory/` (MEMORY.md is the index). Either have the new session read `memory/MEMORY.md` and the linked files from the archive worktree, or copy them into the new account's memory folder for the project: `~/.claude/projects/<the repo's absolute path with every / replaced by ->/memory/`. Old-Mac paths inside them (side-session-notes, scratchpad) are historical: the archive's `notes/` replaces the old notes folder. They hold the harness gotchas: simulators, locks, workflow resume, cost harness and others.
4. **Lane scripts and the timing harness.**
   - The archived scripts (`notes/m8b-s8-resume/d100/bin2`, `cost69/bin`, `rex-bin`, …) hardcode the old Mac's paths. `notes/m8b-s8-resume/d100/relocate.sh` copies them and rewrites those paths: notes, scratch, repo, UI lock and worktrees. It also relinks the `lib.sh` they source and lists any line left to fix by hand. The script's agents are told to use it.
   - The timing harness is not in the repo. In a scratch worktree, apply `d100/cost2/d100-cost-harness.patch` (clean on f6f4e7d), overlay `d100/cost69/ShortCostUITests.swift` and drive it with `d100/cost69/bin/costlane3.sh`. Never commit it.
   - The lane scripts' gates (`lib.sh`: processes < 3300, 1-min load < 300 before a boot or build, 8 GB free; timing runs void above load 30) were set for the old Mac. Adjust them to the new machine where needed.
5. **Disk.** Agents stop below the floor (default 8 GB free). They keep one DerivedData folder and delete their devices and worktrees at the end.
6. **Run the remaining tracks.** In the new session (the user opts into workflows with `ultracode` or by asking for a workflow):
   `Workflow({ scriptPath: "<repo>/docs/progress/d100-workflow/d100-remaining.js", args: { repo: "<main clone path>", notes: "<archive worktree>/notes/m8b-s8-resume", scratch: "<an empty scratch folder>" } })`
   - Optional args: `uiLock` (needed if repo is a worktree), `from` (default `claude/d100-pause`), `coauthor` (the commit trailer per the new session's attribution rule; default `Claude Opus 5.5 <noreply@anthropic.com>`), `diskFloorGB` (default 8).
   - The workflow takes a few days; keep the machine awake (caffeinate).
   - To change the plan mid-run, edit the script after the finished calls and resume with the same run id. The cache is positional: see the memory note `workflow-resume-cache-facts`.
7. **Results.** Each track writes its notes and progress lines into the archive folder (`d100/<label>.md`, `d100/PROGRESS.md`) and commits its handoff in the repository. Commit the archive's new notes on `claude/ztron-notes-archive` when the run ends, so they survive the next move.

8. **Numbers.** Free on this branch: items 106–115 and 120–125, D112–D114. Used: items up to 105 and 116–119, D108 and D109; D110 and D111 belong to other branches. The old Mac's unpushed `main` may use higher numbers (item 97 already collided once). Before the fold, ask the user for main's highest item and D-number, or renumber.

A prompt to paste into the new session:
> Riprendi ZTronScrollView dal handoff docs/progress/M8b-d100-pause.md sul branch claude/d100-pause (archivio note: branch claude/ztron-notes-archive). Segui "Resume on a new machine", poi lancia d100-remaining.js. ultracode

## Not carried over (stays on the old Mac only)

- Raw measurement data: per-frame `.vf` files, `.busy` traces, logs over 256 KB, the `s11` scratch worktrees, DerivedData. The tracks' reports quote the numbers, and the stop rules say to re-measure where needed. Absolute paths inside archived summaries are historical.
- The workflow run's cache. The new run starts fresh from `d100-remaining.js`, whose finished-track results are embedded.
- Other work on that Mac, not part of D100 and not pushed at the pause:
  - local `main`, 71 commits ahead of `origin/main` (UIKITPAN-s5 / item 47 / item 97 and others, by other sessions);
  - `claude/d76-engine-s9` (engine track E, item 105);
  - `claude/spike-async-engine` (D109, dropped).
  Pushing them is the user's call.

## After the fold (the user decides)

- The engine track E (item 105, 18.5 step 5 rows, the engine fold with renumbering).
- Item 60's start-frame cut on 27.0 f D.
- Real iOS 15/16 checks on the M1 lane (cost6-H §3 items 1–7).
- Open item 97 on main (review findings of item 47).

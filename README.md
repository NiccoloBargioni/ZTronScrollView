# ZTronScrollView · session notes archive (snapshot 2026-12-07)

This orphan branch holds a snapshot of the Claude desktop app's side-session notes for this project, taken when the work
moved to another machine. On the old Mac they live at `~/Library/Application Support/Claude/side-session-notes/`, outside
the repo. The repo's handoffs (on `main` and on each work branch) cite these notes by paths such as
`side-session-notes/local_f8af3d20-…/UIKITPAN-s5-gate/`; here the same paths start at `side-session-notes/`.

Read first: `docs/progress/MACHINE-MOVE-2026-12-07.md` on `main`.

## What is in it and what is not

- In it: every file of the 27 ZTronScrollView session folders, up to 1 MiB each: notes (`.md`), scripts (`.sh`, `.py`,
  `.js`), patches, and small results (`.txt`, `.csv`, `.json`, logs ≤ 1 MiB). 2,446 files, about 41 MB.
- Not in it: images and videos (`.png`, `.mov`), `.pyc`, and the files over 1 MiB (raw xcodebuild logs, four data `.tgz`
  bundles). 253 files, 386 MB. `EXCLUDED.tsv` lists each one with its size. They stay only on the old Mac; copy them by hand
  if a measurement has to be re-read from raw data.
- Two folders of other projects (ZTronTheme, ZTronDataModel) were left out.

## How to use it

- Get it: `git fetch origin archive/notes-2026-12-07`, then `git worktree add ../ztron-notes archive/notes-2026-12-07`
  (any folder outside the repo's worktrees).
- Treat it as read-only evidence. Copy a script into a scratch folder before running it, never run it here: the gate
  scripts write outputs (several GB) next to themselves.
- The scripts hard-code the old Mac's paths (`/Users/admin/Documents/ZTronScrollView`, its `.git/ztron-ui-lane.lock`, a
  `/private/tmp/claude-501/…/scratchpad` folder) and its simulator clone UDIDs (`*.env`, `*.sh`). Find them with
  `grep -rn '/Users/admin\|/private/tmp\|[0-9A-F]\{8\}-[0-9A-F]\{4\}-' <script>`, then point them at your own paths and
  clones (`xcrun simctl clone <device> <name>`).
- Workflow run ids (`wf_…`), task ids and session ids in the notes belong to the old machine's app and cannot be resumed.

## The notes that matter for resuming

All under `side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/` (the orchestrator session, which its side
sessions also wrote to):
- `m8b-s8-resume/QUEUE.md`: the orchestrator's queue and log for the M8b line (scaling header, D76 crisp text, cost
  rounds, D100 `fittingScroll`), with every user ruling quoted. Last entry 2026-11-17 15:10.
- `m8b-s8-resume/d100/PROGRESS.md` and `m8b-s8-resume/d76-cost6/PROGRESS.md`: lane-by-lane logs of the last workflows
  (D100 build and review, the d100 follow-up tracks, round 6, the HT6 fold's verification). Last entries 2026-11-17/18.
- `m8b-s8-resume/d76-magnified.md`: the D76 design with cost rounds 1–6 and the user's ruling §18.11. Copied into the repo
  as `docs/design/M8b-s8-d76-magnified.md` on `claude/m8b-fold-ht6` and `claude/header-first-use` on 2026-12-07.
- `m8b-s8-resume/d100/rest-expanded.md`: the brief for item 68, `.collapse(rest: .expanded)` (D108), accepted by the user,
  never started.
- `m8b-s8-resume/collapse-fitting/draft.md`: D100's draft with the user's decision ("Accept all twelve").
- `m8b-s8-resume/integ-close/`: D100's integration lanes (`results.md`; the `.tgz` lane bundles are in this branch when
  ≤ 1 MiB, else listed in `EXCLUDED.tsv`).
- `UIKITPAN-s5-gate/README.md` and its scripts (`finalgate103.sh`, `matrix103.sh`, `route103.sh`, `unit103.sh`,
  `unit3.sh`, `uilane.sh`, `w103.sh`) and `results/`: the paused D103 gate of open item 47. Resume steps are in that README
  and in `docs/progress/UIKITPAN-s5.md` (Resume) on `claude/uikitpan-u3-u5-dcb75f`.
- `UIKITPAN-s5-D103.md`, `UIKITPAN-item47-optionB-design.md`, `UIKITPAN-item47-probes.md`, `UIKITPAN-s5-spec-draft.md`,
  `UIKITPAN-s3-handover.md`: item 47's design history (the repo's `docs/design/UIKIT-control-claim.md` is the current text).
- `SHEET-s4-resume.md` and `SHEET-s4-data/`: the sheet parity (D87) evaluation.
- `M8-5-SPEC-S2-amendment-draft.md`, `M8-5-edge-effects-options.md`, `M8-6-Q4-close-on-scroll-evidence.md`: the M8-2…7
  chrome slice's drafts and evidence (branch `claude/m8-2-7-chrome-763730`).
- `INTEG-s1-wave1.md`, `INTEG-s2-wave2.md`: the integration waves' notes.

## Session folders

| Folder | Session title | Session folder on the old Mac | Last activity |
|---|---|---|---|
| `local_35d0e747-9fb1-4640-b6b4-a00a5fb53e77` | scrollDisabled in a sheet fails on iOS 18.5 (main) | `<repo>/.claude/worktrees/suspicious-elbakyan-3d1622` | 2026-10-21 |
| `local_3996481a-dcf8-4132-8672-2451d8fcdd7d` | Pinch-release animation (criterion C), Orchestration step 2 | `<repo>` | 2026-10-20 |
| `local_40aafa88-29de-4195-a25e-93123e66c0df` | Integration wave 1: merge the confirmed branches | `<repo>/.claude/worktrees/integ-wave-1-60dda2` | 2026-11-07 |
| `local_41b91f04-6a69-4771-9e76-57ff34f46e37` | Debug: refresher hidden after a fling reversed into a pull | `<repo>` | 2026-11-01 |
| `local_4ade3e10-a3c0-48e2-b18e-7680f8ebdc23` | Design: scrollContentIntegralOverlay(anchor:size:) in content space | `<repo>` | 2026-10-25 |
| `local_54de4d86-f3e8-40f2-9da2-cae3d2325e16` | M8b-3: scaling / stretching header (withScalingHeader, D26) | `<repo>/.claude/worktrees/m8-2-7-chrome-763730` | 2026-11-17 |
| `local_596f62b3-e15c-4189-b807-22342177f597` | 17.5: drag from a Button scrolls 56 pt, no fling | `<repo>/.claude/worktrees/compassionate-newton-8100c1` | 2026-10-25 |
| `local_64c5ed82-fd3a-4325-bd7e-bc21ffd18942` | Spike: ZTronScrollView page under the Q3 cancel rule | `<repo>/.claude/worktrees/intelligent-williamson-0ad6d9` | 2026-10-25 |
| `local_66821da8-0fe0-4e50-a064-8f101104d1ef` | UIKit controls under the 26+ raw-touch observer | `<repo>/.claude/worktrees/competent-engelbart-ce0375` | 2026-10-21 |
| `local_686010bb-b0c4-4e35-874a-a89300920857` | SHEET S1: spike the open rows of option (d) | `<repo>/.claude/worktrees/silly-poitras-7287e7` | 2026-11-08 |
| `local_6d4b2ab7-85f3-494d-87b6-e7d5481f9b5c` | Design: ZTronPages integration with ScrollArbitration (D50) | `<repo>/.claude/worktrees/dazzling-kare-cd4452` | 2026-10-28 |
| `local_726fc84d-c88c-4990-902a-ac40992225cd` | M8b-1 · refresh engine | `<repo>` | 2026-10-21 |
| `local_7432efd0-6479-4602-ab46-e568675d7e0e` | Audit AnyView-erased user views for body re-runs | `<repo>/.claude/worktrees/sharp-neumann-3cdec1` | 2026-10-21 |
| `local_760c0822-69f0-425c-aa91-7017d69f8db7` | iOS 18.x demo UI: slider drag fails on 18.5 | `<repo>/.claude/worktrees/nifty-dubinsky-277c66` | 2026-10-20 |
| `local_846b61c1-e59f-45ca-821e-03b8fde27d61` | Nested ZTronScrollView gesture arbitration API (design) | `<repo>` | 2026-10-20 |
| `local_936c3932-f597-4bc1-8482-7f1e87183247` | Fix 17.5 testControlsUsable regression (8ad77c2) | `<repo>/.claude/worktrees/determined-lederberg-7907ea` | 2026-10-20 |
| `local_9890573b-2b15-4809-ad49-822d4fc15041` | Measure UIKit's release rule after an event-free pause | `<repo>/.claude/worktrees/sweet-payne-efd027` | 2026-10-25 |
| `local_ac32fc28-3ce1-4bc8-8552-e8e4ae585bdc` | Spike: iOS 17.5 pager simultaneity fix (Q3) | `<repo>/.claude/worktrees/strange-mahavira-b20fed` | 2026-10-25 |
| `local_b0d6e7ac-d22d-4a44-82b3-c8c51fca4a64` | Multi-view ZTronScrollView content: SwiftUI parity | `<repo>/.claude/worktrees/m9-a1-lazy-layout-315971` | 2026-10-25 |
| `local_bf82be1b-b1d3-4b9a-b65d-11865df0008b` | Demo UI full suite with the chrome overlay | `<repo>/.claude/worktrees/awesome-stonebraker-4fe43f` | 2026-10-20 |
| `local_c43e4fd2-102e-4938-aa1a-85b26234f249` | SHEET-s4: sheet parity with ScrollView, TabView untouched | `<repo>` | 2026-11-08 |
| `local_cbf0b406-f0b6-4356-9f8e-d3df3547aff5` | Parity vs native: scroll positions and scrollTo (M6 s3 leftovers) | `<repo>/.claude/worktrees/elastic-kirch-23bf73` | 2026-10-26 |
| `local_d5a1d274-8269-4907-8245-eefe86a5d706` | Spec amendment: refresher + scaling header + delegate modifiers | `<repo>` | 2026-10-20 |
| `local_ea8014a6-49ef-44e3-bdef-5dcc99be3bbc` | Spike: ZTronScrollView inside a resizable sheet (detents) | `<repo>` | 2026-10-21 |
| `local_f8af3d20-fa63-46a8-9079-ddf859cc4879` | Orchestration.md ultracode effort | `<repo>` | 2026-11-10 |
| `local_fa03abce-5cfc-4799-be32-d3ec28f6cd4c` | M8-1 · ChromeLeaf + indicators exemplar | `<repo>` | 2026-10-20 |
| `local_fd7eeb70-cef8-4557-bac5-ae8edd2d6acf` | Wheel-picker drag also scrolls ZTronScrollView (DBG-s4 Open 3) | `<repo>/.claude/worktrees/sharp-banach-dadf23` | 2026-10-21 |

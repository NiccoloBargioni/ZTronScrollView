# MACHINE-MOVE handoff · 2026-12-07 · Opus 5.5 (save every work package, push, resume on another machine and account)
Status: done. Every work package is committed and pushed to `origin`. No session was running at the move. The only work lost
is listed in section 5; it was lost before this session started.
Changed:
- Pushed every local branch that had commits of its own (section 6), plus `main` and the new `archive/notes-2026-12-07`.
- `claude/m8b-fold-ht6` 9dae514 and `claude/header-first-use` b5838d4 (docs only): the user's 2026-11-17 ruling and cost
  rounds 5–6 (d76-magnified §17, §18, §18.11) were only in the orchestrator's notes. They are now in
  `docs/design/M8b-s8-d76-magnified.md`, together with the HT6 fold's verification totals and the state of the d100 follow-up
  tracks (`docs/progress/M8b-d100-followups.md`).
- `archive/notes-2026-12-07` (orphan branch): the Claude app's side-session notes for this project, which lived outside the
  repo (`~/Library/Application Support/Claude/side-session-notes/`). Files up to 1 MiB, no images or videos. Its
  `README.md` names the notes that matter.
- `docs/claude-memory/` (main): the old account's Claude memory files (31) with a README that installs them.
- `Orchestration.md`, `docs/progress/STATE.md` and `CLAUDE.md` point here.
Decisions: none on the product. Process: branches keep their names on `origin`. The notes went to an orphan branch so that
`main` stays small. Branches already merged into `main` (no commits of their own) were not pushed.

## 1. Read order on the new machine
1. This file.
2. `Orchestration.md` on `main`: decisions D1–D88, open items 1–41, cost notes, environment. Its State table and Next steps
   stop at 2026-11-08. Each line's newer state is on its branch: that branch's `Orchestration.md` and the handoff named in
   section 3.
3. The handoff of the line you resume (section 3).
4. `docs/claude-memory/`: install it first (section 2). Handoffs cite its files by name ("memory …"): simulator traps,
   gesture facts, the user's rulings on how to work. `user-italian-ultracode-resume.md` describes how the user works.

## 2. Set up the machine
Done on 2026-12-07 on the new Mac (Xcode 26.4.1, iOS 18.2 + 26.4.1 only, 8 GB): `docs/progress/MACHINE-SETUP-2026-12-07.md`
has its facts, destinations and the D3 result. The lines below are the old Mac's setup, kept for reference.
- Clone `https://github.com/NiccoloBargioni/ZTronScrollView.git`; the new account needs access to that GitHub repo. Every
  branch named here is on `origin`. Each line gets its own git-ignored worktree, for example
  `git worktree add .claude/worktrees/uikitpan-u3-u5 claude/uikitpan-u3-u5-dcb75f`. That creates the local branch from
  `origin`.
- Toolchain of the old Mac: macOS 27, Xcode 27.0 (27A266a), Swift 6.4, 8 cores / 24 GB (at most 2 simulators at once),
  `jq`; no `gh`, xcodegen or tuist.
- Simulator runtimes: iOS 17.5, 18.0–18.6, 26.0–26.5 and 27.0.
- Lane devices: iPhone 15 Pro (17.5), iPhone 16 Pro (18.5), iPhone 17 Pro (26.5) and iPhone 18 Pro (27.0).
- `scripts/test.sh` reads `ZS_DEST` from `.claude/settings.json` (iPhone 18 Pro, OS=27.0). Change that line if your device
  names differ.
- Never run raw `xcodebuild`. The commands are in `CLAUDE.md`, and `scripts/test-demo-ui.sh <destination> [--forced]
  [--uikit]` runs the demo UI suite.
- iOS 15.0 / 16.0 do not run on macOS 27; the 15.0 simulator needs macOS 14 or older. The planned lane is the user's M1
  Mac (memory `m1-mac-ios15-16-lane`). A build with Xcode 26.x relies on D3 (newer-SDK symbols behind `#if compiler`), which
  nobody has tried yet.
- Install the Claude memory: `docs/claude-memory/README.md`.
- Get the notes: `git worktree add ../ztron-notes archive/notes-2026-12-07`, then read its `README.md`. The scripts there
  carry the old Mac's paths and simulator UDIDs.
- Machine rules from memory (`shared-simulators-use-private-clones`):
  - One demo UI lane per machine, under the lock `mkdir <main checkout>/.git/ztron-ui-lane.lock`. The workflows took a
    `unit.lock` for hosted runs the same way.
  - Each lane gets its own simulator, made with `xcrun simctl clone`. Stagger lane starts. Never run `simctl shutdown all`.
  - Watch the per-user process limit, and run long gates under `caffeinate -i -s`.
- The repo already carries the agents (`.claude/agents/`), the build-output hook and the settings.

## 3. Work packages (state on 2026-12-07)
No line is merged into `main`. Each was based on a different `main`, so each merge is its own integration step
(`docs/design/INTEGRATION-plan.md` is how waves 1 and 2 were done).

### 3.1 M8b: scaling header, D76 crisp text, cost rounds, D100 `fittingScroll:` (the largest line)
It forked from `main` at 9e60063 (2026-10-27); `main` has 106 commits it lacks. Last activity 2026-11-18.

| Branch | Tip | What it is | Read |
|---|---|---|---|
| `claude/cool-stonebraker-0015c9` | 9cf8553 | The line's published tip: M8b-s3…s8 and the cost fold. On `origin` since 2026-11-02 | `docs/progress/M8b-s8.md`, `M8b-cost-fold.md` |
| `claude/m8b-fold-ht6` | 9dae514 | Candidate to fold HT6 (round 6's drawn feed) alone, as option (b) of design §18.5; a fast-forward of cool-stonebraker. Verified, except the 27.0 forced demo UI lane | `docs/progress/M8b-cost6-ht6.md` |
| `claude/m8b-integ-6` | d41c843 | D100 `fittingScroll:` with its review fixes and HT6, integrated. Folds after item 69 is cut | `docs/progress/M8b-d100.md` |
| `claude/header-first-use` | b5838d4 | m8b-integ-6, plus fixes for items 64 and 65 (not yet reviewed), plus the record of the follow-up tracks | `docs/progress/M8b-d100-followups.md` |
| `claude/d100-cost69`, `claude/d100-seams`, `claude/d100-rest-expanded` | d41c843 | Starting points of three tracks whose work was lost (section 5); no commits of their own | same |
| `claude/d76-cost6-engine` | 8dbc5a7 | Round 6's engine track (cost6-E, verdict "partly") | design §18; notes `m8b-s8-resume/d76-cost6/cost6-E.md` |
| `claude/distracted-hofstadter-30bf67` | 59ea02c | REFDELAY-s1: `refreshActionDelay` (D92) and the 15–16 refresh feedback (D93). User-accepted and done; based on cool-stonebraker ce73fa1 | `docs/progress/REFDELAY-s1.md` |
| `claude/d76-cost6-ht6` (90f87bf), `claude/d76-cost6-ht6-on-0d796b1` (1965a41), `claude/d100-fitting-scroll` (bd6d30b) | | Reference: HT6 (part of the fold), HT6 before its rebase, D100 before integration (part of m8b-integ-6) | |

Not acted on yet: the user's ruling of 2026-11-17, "Accetto tutte" (design §18.11):
- the fold is option (b);
- the §18.7 criteria 1–4 are accepted;
- `.screen` joins §5.3's scope gate;
- the engine on SwiftUI's asynchronous renderer gets a spike only, never folded;
- item 68 is accepted: `.collapse(rest: .expanded)`, with `.bounce` staying the default.

Next, in order. This is the orchestrator's queue (notes `m8b-s8-resume/QUEUE.md`, last entry 2026-11-17 15:10):
1. Finish the fold:
   - Run the 27.0 forced demo UI lane again on `claude/m8b-fold-ht6`; only docs changed since 90280dc.
   - Judge its failures against the known list in `M8b-cost6-ht6.md`.
   - Fast-forward `claude/cool-stonebraker-0015c9` to the fold and push.
2. Redo the lost follow-up tracks (`M8b-d100-followups.md` Next):
   - d100-cost69: cut item 69 (D100's default-path drag cost) first, because D100 waits on it.
   - d100-seams: items 67 and 71–75.
   - Item 70.
   - Review the item 64 / 65 commits.
   - Then integ-7, and fold D100 onto the folded tip.
3. Build item 68 from its brief: notes `m8b-s8-resume/d100/rest-expanded.md`, D108.
4. The engine track:
   - Rebase onto the folded tip.
   - Design §18.5 steps 2–4, which include the `.screen` token.
   - Then the async-renderer spike (§18.11).
   - Item 60 stays open for the 15–16 start frame only.
5. The M1 lane's real 15.0 / 16.0 checks: the lists in `M8b-d100.md`, `M8b-cost6-ht6.md` and `M8b-s8.md`.
6. The line's own list in its `Orchestration.md` (on `claude/header-first-use`, "Next, in order"):
   - the fix batch for items 49–52, 46, 48, 42, 43, 45, 15 (c) and 35 (all FIX by the user's no-skip rule), with tests
     44, 53 and 54;
   - full suites;
   - batch M8b-s9: D76's crisp `.keepTextMagnified` path, and D77 (item 29);
   - the naming questions, then the merge.
7. REFDELAY merges with or after cool-stonebraker, never straight into main. Its D92 / D93 collide (section 4).
8. Integrate the line into `main`.

### 3.2 UIKit pan, control claim and sheet parity
It forked from `main` at 426cb4d, the parent of `main`'s last commit. Last activity 2026-11-17.

| Branch | Tip | What it is | Read |
|---|---|---|---|
| `claude/uikitpan-u3-u5-dcb75f` | 175a409 | UIKITPAN-s3…s5: D60's U3–U5, and open item 47's control claim (B2 with an opt-out D101, route A in sheets D102, the window found by `undoManager` D103). **Paused by the user on 2026-11-17** ("pause and persist what's needed for reuse"). **Resumed, gated and landed on main 2026-12-08** (fast-forward after the integration review; its minor findings are Orchestration open item 97). Contains SHEET-s4 (D87), SHEET-s5 (D89), SHEET-s6 (D91) | `docs/progress/UIKITPAN-s5.md`, section Resume; notes `UIKITPAN-s5-gate/README.md` |
| `claude/practical-maxwell-f7f562` | 68e0822 | HDRSHEET-s1: D94, `ztronScrollHeaderSwallowsSheetDrag(_:)`. FIRSTLAYOUT-s2 (D90) and the S2 core are merged in. The core is done; the live path arrives with D87's S3 | `docs/progress/HDRSHEET-s1.md` |
| `claude/sheet-s2-core` (e7c060e), `claude/silly-poitras-7287e7` (9c32495), `claude/sheet-s4-parity` (8a3b2f8), `claude/sheetyield-first-use` (7524b9f) | | Contained in the heads above (SHEET-s6, s5, s4, and a SHEET-s6 debug commit) | `SHEET-s4/5/6.md` |
| `claude/uikitpan-claim-wip` (6e39aca), `claude/uikitpan-claim-route-wip` = `claude/uikitpan-claim-perf-wip` (19eb3dd) | | Spikes that never landed. Delete them, locally and on `origin`, after D103's gate (UIKITPAN-s5 Next 5) | |

Next, in order:
1. Run D103's gate: `finalgate103.sh` on a detached worktree at 3d394b3.
   - The kit and its steps are in the notes, `UIKITPAN-s5-gate/`.
   - Make new private clones for 17.5, 18.5, 26.5 and 27.0, and put their UDIDs and your paths into the scripts.
   - Expect about 11 h of UI lanes under the lock.
2. Judge the failures against the known ones: the wheel `Picker` rows of `UIKitControlsUITests` on 27.0, 26.5 and 18.5,
   and the 18.5 `SheetUITests` Y rows. Then read the coverage and scope gates.
3. Fix residue 2, which the user approved on 2026-11-17 ("Yes, after matrix"): handoff Next 3.
4. D87's S3, the shell. It also wires HDRSHEET-s1's `SheetHeaderRoom` and push gate. S4 adds rows W1–W5 on 6 runtimes and
   S5 writes the SPEC text (HDRSHEET-s1 Next).
5. Open item 66: a drag that starts on a Slider thumb (17.5, 18.5) or a Toggle (17.5) does not scroll a plain ZTron view.
   Nobody owns it yet.
6. Integrate into `main`. HDRSHEET and UIKITPAN share the sheet commits, so merge them together.

### 3.3 M8-2…7 chrome slice
`claude/m8-2-7-chrome-763730`, a5761e5, forked from `main` at 426cb4d. Last activity 2026-11-09.
- Done: M8-s2…s7 (margins, keyboard, sticky and parallax helpers, scroll edge effects with a scoped 26+ UIKit pocket mirror
  (D97, D98), swipe actions and reorder (D99: the user chose ours on every OS), system hooks and ChromeScreen). Unit 880/880
  on 18.5, 26.5 and 27.0.
- Open, waiting for the user: large title and status-bar tap (`docs/progress/M8-s7.md`, Open 1: options (a), (b) or (c)).
- Open (pre-existing): the content's accessibility frames do not follow the render-time offset (Open 2).
- Next: the user's decision, then the merge into `main`.

### 3.4 Waiting for integration: wave 3 of `docs/design/INTEGRATION-plan.md`
- Row 12: `claude/dbg-refresh-reversal` (4f33cdc: DBG-s10, and DBG-s12's D71) and `claude/unruffled-hopper-8214fb`
  (fd1b079: DBG-s11's D67, with DBG-s10 merged in): the refresher after a scroll, the pull and trigger versus
  `UIRefreshControl`, and the hold at both edges.
- Row 14: `claude/wonderful-clarke-c88ce4` (ERASE-s1 + s2, D42 / D43); it contains `claude/beautiful-dubinsky-9c14c5`.
- Row 15: `claude/unruffled-tesla-e0c4b5` (MULTIVIEW-s1, D44 / D45).
- Row 17: `claude/dreamy-gagarin-5b45a9` (FIRSTLAYOUT-s1, D48).
- Row 18: `claude/laughing-archimedes-87d9f9` (PARITY-s2, D56).
- Row 19: `claude/intelligent-williamson-0ad6d9` (the Q3-s2 spike).
- Row 20: `claude/nervous-fermi-60dcbf` (its BottomSheet demo part).
- Row 9: `claude/sharp-banach-dadf23` (stage B, D40). Accepted as D84, but not the 26+ default (D86); it is the reference
  for items 37–39.
- `claude/integ-wave-1-60dda2` keeps D85's fix-ups (bde9dd7) out of `main`.
- `claude/m9-a1-lazy-layout-315971` (bf6f816, M9-s1, D82) is done. It takes open item 40 when it merges, after waves 2–3.
  M9 (a2) waits on cool-stonebraker, dbg-refresh-reversal, unruffled-hopper and unruffled-tesla, possibly
  laughing-archimedes, and keen-lichterman's U3 (never in parallel). The user still has to decide Q1 and item 36
  (`docs/progress/M9-s1.md` Next).
- `claude/elastic-austin-482e46` holds M9-s0's design refresh (one docs commit).
- Refused: `claude/sweet-payne-efd027` (SHEET-s3, D74).
- Absorbed, superseded or reference only: `claude/confident-babbage-6acfe7` (DBG-s8, cherry-picked in wave 2),
  `claude/determined-lederberg-7907ea`, `claude/spike-q3-descendant-simultaneous`, `spike/seam-a-layout-header`,
  `spike/seam-b-render-mask`, `spike/seam-c-rigid-group` and `probe/seam-mechanics-4f3-2` (never merge).

## 4. Numbers (re-check before you use one: memory `decision-numbers-collide-across-sessions`)
- D-numbers used: up to D99 on the M8 slice, D100 on M8b, D101–D103 on UIKITPAN. The lost M8b tracks had reserved D103
  (d100-cost69), D104–D105 (d100-seams), D106–D107 (header-first-use) and D108 (item 68). Next free: **D109**.
- Collisions:
  - D103: UIKITPAN-s5 used it for the user's "Option 1". d100-cost69 must take a new number.
  - D92 / D93: REFDELAY-s1 (`claude/distracted-hofstadter-30bf67`) and the sheet line both used them. REFDELAY's
    Orchestration says HDRSHEET-s1 was told to renumber (it shipped as D94). Re-check both branches before merging.
- Open items:
  - The M8b line holds items 1–76 (76 is on `claude/m8b-fold-ht6`); items 78–96 were reserved by the lost tracks.
  - UIKITPAN uses item 66.
  - On `main`, item 40 is reserved for M9-s1.
  - Next free: **97**.
- Run `git log --all --format=%B | grep -oE '\bD1[0-9]{2}\b' | sort -uV` and grep every branch's `Orchestration.md`.

## 5. Not carried over
- Lost before this session: a reboot cleared `/private/tmp`, and with it the d100 follow-up tracks' uncommitted work
  (item 70, d100-seams, d100-cost69's first cut). Their last log lines are from 2026-11-18 00:49. The details and what to
  redo are in `M8b-d100-followups.md`.
- Every other worktree was clean, and every commit is on a pushed branch.
- On the old Mac only:
  - 253 notes files, 386 MB: screenshots, videos, raw logs and data `.tgz` over 1 MiB, listed in `EXCLUDED.tsv` on the
    archive branch;
  - the Claude session transcripts;
  - simulator clones and DerivedData;
  - the `.claude/worktrees/*` checkouts. They are clean and their branches are pushed; make new ones as needed.
- Workflow run ids (`wf_…`) and session ids in the notes cannot be resumed on another machine. Start the work fresh from
  the handoffs.
- The same notes folder also holds two other projects' notes (ZTronTheme, ZTronDataModel). They are not in this repo.

## 6. Pushed refs
- `main`, `archive/notes-2026-12-07`, and the 43 branches with commits of their own: every branch named in sections 3.1–3.4,
  plus `claude/uikitpan-claim-*`.
- `git ls-remote origin` must show each one at the tip given here (the tips of `claude/m8b-fold-ht6` and
  `claude/header-first-use` include this move's docs commits).
- Not pushed, because they have no commits of their own (merged into `main`): 31 local branches, `worktree-wf_*` among
  them. They are safe to ignore.

Tests: none run. This session changed docs and refs only.
Usage: not tracked.

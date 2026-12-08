# M8b-s9-async-spike handoff · 2026-12-09 · Opus 5.5 · workflow subagent (d109-write; run wf_fd6f8187-d5a: engine base, spike, check)
Status: done, engine fold open. The async-renderer lead is dropped by the user (D109); E stays. Docs only, on `claude/d109-docs` (9dae514 + one commit); not merged, not pushed.

Changed:
- `docs/design/M8b-s8-d76-magnified.md`: §19 (spike check: verdict, five needs, cost tables, A1-A10, deltas as obeyed, decision, risks 98-104) appended, plus §19.8 (the ruling) and §19.9 (guide for reopening). Equals the master copy in the side-session notes folder (`m8b-s8-resume/d76-magnified.md`).
- `docs/design/spikes/d76-async-renderer-spike.patch` (`git diff --binary c842d8b 426f6a6`, 10 files) and `docs/design/spikes/README.md` (base sha, how to apply, the 10 commits).
- `Orchestration.md`: D109, items 98-104 (parked) and 105 (open), the engine-track status in item 60, session-log row. `docs/progress/STATE.md`: one row.
- No file under Sources/, Tests/, Demo/ or scripts/.

Decisions: D109 = drop the lead, keep E (option 1 of §19.6). Why: the rule as written writes to dead layers (182 of 184 frames blurred), the working variant leaves stale frames (text appears 191, text changes 230; E 0) and the 15-16 lane never leaves the main thread; the only gain is the sustained main-thread load (12 s pull: main busy A 5.5 %, off 3.9 %, E 43 %), and the start frame is dearer than E's (5.5 vs 3.9 ms). §5.2 / §5.3 stay as written; no §19.5 delta adopted.

Open:
- Item 105 (engine track, before the fold): make `ZTronGapADebug` internal or DEBUG-only; clear the demo VerifyLab's old gap-A / gap-C / E4 flags.
- Item 97 and the engine base live on `claude/d76-engine-s9` = c842d8b (local, not pushed). The unfolded HT6 port 4c59f99 is not in it.
- 18.5 step 5 for E is not run: start row, fast p95, 27.0 f, 17.5, Release, A5 on 17.5. Cost6-E's record stands (E fails the start row at n, f, L and fast p95 on 27.0 p D).
- Items 98-104: parked with the lead (§19.7); alive only if §19.9 reopens it.
- Local only: `claude/spike-async-engine` = 426f6a6 (scratch; the patch is the durable copy). Notes in the side-session notes folder, `m8b-s8-resume/d76-spike/`.

Next:
1. Item 105 on the engine base.
2. 18.5 step 5 rows for E: start row, fast p95, 27.0 f, 17.5, Release, A5 on 17.5.
3. Fold the engine base (c842d8b plus item 105) into the integration branch.

Tests: none run (docs only). Checks: master and repo copy of d76-magnified.md byte-equal; patch applies on c842d8b (`git apply --check`); patch and committed files scanned for absolute user paths and addresses.
Usage: weekly not read · cache hit not read

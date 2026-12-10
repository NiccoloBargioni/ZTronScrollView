---
name: uikitpan-s5-gate-kit
description: "Where UIKITPAN-s5's gate kit lives (finalgate103, matrix, route rows, gate-r2 with per-lane coverage profiles, the lock-taking uilane.sh); D103's gate and residue 2 finished 2026-12-08"
metadata:
  node_type: memory
  type: reference
  originSessionId: 34c1f1b4-8fac-4854-ba61-c95c1266c2b5
  modified: 2026-11-17T18:05:21.516Z
---

The kit is at `/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/UIKITPAN-s5-gate/`,
outside the repo. Its `README.md` holds the state, the resume steps, the clone UDIDs (u5-175, u5-185, u5-265, u5-27), the
script and result indexes, and the traps.

- Gate scripts: `finalgate103.sh`, `matrix103.sh`, `route103.sh`, `unit103.sh`, `unit3.sh`, and `uilane.sh`, which runs one demo
  UI lane under the lock.
- `w103.sh`: the `simctl` P2 rows ([[simctl-launch-measurement-facts]]).
- `results/`: the small outputs.

The gate scripts locate their own folder from `$0`. Copy them into a scratchpad and run them from there, never from the notes
folder: its path has a space, and the outputs are several GB.

**Why:** the user paused UIKITPAN-s5 on 2026-11-17 and resumed it on 2026-12-08. D103's gate then ran in full. Residue 2 and
the coverage fixes landed at 5060209, and their delta gate (`gate-r2.sh`, `router2.sh`, which keep one coverage profile per
lane, [[coverage-profdata-one-per-run]]) is green with 100 % coverage. The clones u5-* are deleted; make new ones.

**How to apply:** reuse `uilane.sh`, the `*103` layout and `gate-r2.sh` for other branches' gates (fresh clones, fresh derived
data, one profile per lane). Item 47 landed on local `main` on 2026-12-08 (69e0eab, fast-forward, user "Ok with integration
review and merge"; not pushed). Its review's minor findings are Orchestration open item 97. Handoff: `docs/progress/UIKITPAN-s5.md`.
Related: [[shared-simulators-use-private-clones]].

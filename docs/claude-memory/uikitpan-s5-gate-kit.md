---
name: uikitpan-s5-gate-kit
description: "Where UIKITPAN-s5's gate kit lives (finalgate103, matrix, route rows, unit-coverage lanes, the lock-taking uilane.sh) and how to resume D103's paused gate (2026-11-17)"
metadata:
  node_type: memory
  type: reference
  originSessionId: 34c1f1b4-8fac-4854-ba61-c95c1266c2b5
  modified: 2026-11-17T18:05:21.516Z
---

The kit is at `/Users/admin/Library/Application Support/Claude/side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/UIKITPAN-s5-gate/`,
outside the repo.
On another machine (since 2026-12-07): the same folder is on the git branch `archive/notes-2026-12-07`, under
`side-session-notes/local_f8af3d20-fa63-46a8-9079-ddf859cc4879/UIKITPAN-s5-gate/`; its scripts carry the old Mac's paths and clone UDIDs. Its `README.md` holds the state, the resume steps, the clone UDIDs (u5-175, u5-185, u5-265, u5-27), the
script and result indexes, and the traps.

- Gate scripts: `finalgate103.sh`, `matrix103.sh`, `route103.sh`, `unit103.sh`, `unit3.sh`, and `uilane.sh`, which runs one demo
  UI lane under the lock.
- `w103.sh`: the `simctl` P2 rows ([[simctl-launch-measurement-facts]]).
- `results/`: the small outputs.

The gate scripts locate their own folder from `$0`. Copy them into a scratchpad and run them from there, never from the notes
folder: its path has a space, and the outputs are several GB.

**Why:** the user paused UIKITPAN-s5 on 2026-11-17 ("pause and persist what's needed for reuse"). D103's gate at 3d394b3 passed its
unit coverage lanes (252 / 252 on 17.5 / 18.5 / 27.0). Its XCUI rows, the 4-OS matrix, and the coverage and scope gates have not run.

**How to apply:** to resume item 47, read the Resume section of the handoff `docs/progress/UIKITPAN-s5.md` on
`claude/uikitpan-u3-u5-dcb75f`, then the kit's README. After the gate: residue 2's fix ("Yes, after matrix", handoff Next 3).
Reuse `uilane.sh` and the `*103` gate layout for other branches' gates. Related: [[shared-simulators-use-private-clones]].

---
name: decision-numbers-collide-across-sessions
description: Orchestration.md D-numbers are claimed by concurrent sessions and branches; pick the next free one from main AND `git log --all`, not from main alone
metadata:
  type: project
---

On 2026-10-21 main jumped D36 (SHEET) -> D38 (DBG-s6) because D34 and D37 live on DBG-s5's unmerged branch (`db10891` renumbered DBG-s4's D36 to D37). A session told "D35 is the last on main" had to take D39.

**Why:** several side sessions write Orchestration.md decisions in parallel worktrees; the numbers are reserved by branches, not only by main.

**How to apply:** before writing a D-number run `git log --all --oneline | grep -o 'D[0-9][0-9]'` (or grep the branch tips) and re-check main right before the commit; also check `docs/progress/` of all branches for the next handoff number (`git log --all --name-only | grep progress/`). Mention any skipped numbers in the entry, as D38 does.

2026-11-08: HDRSHEET-s1 committed D92 at 13:52 although REFDELAY-s1 had committed "D92, D93 proposed" on its branch at 13:41, so it was renumbered to D94 (f12c0d9). A proposal commit reserves its numbers too. Re-run the `git log --all` grep right before every commit that writes a D-number, not only at session start. Don't write "next free Dn" into Orchestration's status line: it is stale on arrival.

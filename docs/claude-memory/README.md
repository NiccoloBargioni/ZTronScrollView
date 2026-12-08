# Claude memory export (2026-12-07)

These are the Claude Code auto-memory files of the account that worked on this repo until 2026-12-07. Each file holds one
fact. `MEMORY.md` is the index that Claude loads at the start of every session. The facts are the hard-won ones: SwiftUI
gesture priorities, simulator and XCUITest traps, harness gotchas, and the user's rulings on how to work. Handoffs cite them
by file name ("memory …").

Install them on a new machine or account, from the repo root:

```bash
slug=$(pwd | sed 's#[^A-Za-z0-9]#-#g')   # e.g. /Users/me/Documents/ZTronScrollView -> -Users-me-Documents-ZTronScrollView
mkdir -p ~/.claude/projects/$slug/memory
cp docs/claude-memory/*.md ~/.claude/projects/$slug/memory/
rm ~/.claude/projects/$slug/memory/README.md
```

After the first Claude session in the repo, check that `ls ~/.claude/projects` shows the same folder name. Claude Code names
the folder after the repo's absolute path.

Some paths in these files are the old Mac's: `/Users/admin/...`, the notes folder
`~/Library/Application Support/Claude/side-session-notes/...`, simulator UDIDs and the lock path. The notes are on the
branch `archive/notes-2026-12-07`, under `side-session-notes/` with the same relative paths
(`docs/progress/MACHINE-MOVE-2026-12-07.md`). This folder is a snapshot; the live copy is the one under `~/.claude`.

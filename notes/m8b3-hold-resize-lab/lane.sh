#!/bin/bash
# fu: lane.sh <label> <udid> <dd> <scenario...>   (source = keen-lichterman worktree)
FU=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/fu
SRC=/Users/admin/Documents/ZTronScrollView/.claude/worktrees/keen-lichterman-cfa1e6
label="$1"; udid="$2"; dd="$3"; shift 3
out="$FU/seam/$label"; mkdir -p "$out"
echo "LANE START $(date +%H:%M:%S) $label"
ZS_SEAM_DD="$dd" "$SRC/scripts/seam/baseline.sh" "$udid" "$out" "$@"
echo "LANE DONE $(date +%H:%M:%S) $label"
echo "[fu] $(date +%H:%M) lane $label done" >> "$FU/PROGRESS.md"

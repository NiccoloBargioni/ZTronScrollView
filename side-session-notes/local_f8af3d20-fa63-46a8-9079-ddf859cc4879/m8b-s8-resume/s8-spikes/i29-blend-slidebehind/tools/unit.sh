#!/bin/bash
# usage: unit.sh <udid> <log> <xcodebuild args...>  (takes the session's unit lock)
L=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/unit.lock
udid="$1"; log="$2"; shift 2
until mkdir "$L" 2>/dev/null; do sleep 75; done
trap 'rm -rf "$L"' EXIT INT TERM
echo "i29 unit $udid $(date)" > "$L/owner"
cd /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/i29-blend-slidebehind/wt && ZS_DEST="id=$udid" scripts/test.sh -derivedDataPath /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/i29-blend-slidebehind/ddu "$@" > "$log" 2>&1
echo "rc=$?" >> "$log"

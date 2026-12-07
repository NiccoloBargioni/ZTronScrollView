#!/bin/bash
# usage: unit.sh <name> <udid> <dd> [extra xcodebuild args]  -- full ZTronScrollView unit suite in the worktree
SP=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-nifty-dubinsky-277c66/c09224b1-dfc7-4493-9d2b-64c2ae10a05b/scratchpad
WT=/Users/admin/Documents/ZTronScrollView/.claude/worktrees/nifty-dubinsky-277c66
name="$1"; udid="$2"; dd="$3"; shift 3
cd "$WT" || exit 1
mkdir -p "$SP/out"
ZS_DEST="platform=iOS Simulator,id=$udid" scripts/test.sh -derivedDataPath "$dd" -collect-test-diagnostics never "$@" > "$SP/out/$name.out" 2>&1
full=$(sed -n 's/.*full log: //p' "$SP/out/$name.out" | tail -1)
{
echo "$(date +%T) UNIT $name log=$full"
grep -E "Test run with [0-9]+ tests? .*(passed|failed)|Executed [0-9]+ tests?, with|\*\* TEST (SUCCEEDED|FAILED) \*\*|✘ " "$full" | sort | uniq | head -20
} | tee -a "$SP/results.txt"

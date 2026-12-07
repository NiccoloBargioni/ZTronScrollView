#!/bin/bash
# usage: unit.sh <label> <base-udid> <dd-name> [extra xcodebuild args]  -- full ZTronScrollView unit suite on a private clone of <base-udid>
SP=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-competent-engelbart-ce0375/37cb43c2-d4c2-4e6b-94d0-75b8f5e3dbc4/scratchpad
WT=${WT:-/Users/admin/Documents/ZTronScrollView/.claude/worktrees/competent-engelbart-ce0375}
label="$1"; base="$2"; dd="$SP/$3"; shift 3
c=$(xcrun simctl clone "$base" "s4-unit-$label") || { echo "clone failed unit-$label"; exit 1; }
cd "$WT" || exit 1
ZS_DEST="platform=iOS Simulator,id=$c" scripts/test.sh -derivedDataPath "$dd" -collect-test-diagnostics never "$@" > "$SP/out/unit-$label.out" 2>&1
full=$(sed -n 's/.*full log: //p' "$SP/out/unit-$label.out" | tail -1)
{
echo "$(date +%T) UNIT $label load=$(uptime | sed 's/.*load averages: //') log=$full"
grep -E "Test run with [0-9]+ tests?|Executed [0-9]+ tests?, with|\*\* TEST (SUCCEEDED|FAILED) \*\*|✘ " "$full" | sort | uniq | head -20
} | tee -a "$SP/results.txt"
xcrun simctl shutdown "$c" 2>/dev/null; xcrun simctl delete "$c"

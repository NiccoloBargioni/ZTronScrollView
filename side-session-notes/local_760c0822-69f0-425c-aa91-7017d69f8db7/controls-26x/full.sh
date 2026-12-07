#!/bin/bash
# usage: full.sh <label> <base-udid> <dd-name> <mode: preferred|forced|uikit|forced+uikit>   -- the whole demo UI suite on a private clone; summary to results.txt
SP=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-competent-engelbart-ce0375/37cb43c2-d4c2-4e6b-94d0-75b8f5e3dbc4/scratchpad
WT=${WT:-/Users/admin/Documents/ZTronScrollView/.claude/worktrees/competent-engelbart-ce0375}
label="$1"; base="$2"; dd="$SP/$3"; mode="${4:-preferred}"
flags=""; case "$mode" in forced) flags="--forced";; uikit) flags="--uikit";; forced+uikit) flags="--forced --uikit";; esac
name="full-$label-$mode"
c=$(xcrun simctl clone "$base" "s4-$name") || { echo "clone failed $name" | tee -a $SP/results.txt; exit 1; }
cd "$WT" || exit 1
scripts/test-demo-ui.sh "platform=iOS Simulator,id=$c" $flags -derivedDataPath "$dd" -collect-test-diagnostics never > "$SP/out/$name.out" 2>&1
full=$(sed -n 's/.*full log: //p' "$SP/out/$name.out" | tail -1)
{
echo "$(date +%T) FULL $name load=$(uptime | sed 's/.*load averages: //') log=$full"
grep -E "Executed [0-9]+ tests?, with" "$full" | tail -1
grep -E "^Test Case .* (failed|skipped)" "$full" | sed -E "s/Test Case .-\[ZTronScrollViewDemoUITests\.//; s/\]. (failed|skipped) \(([0-9.]+) seconds\)\./ \1/" | sort | uniq
grep -hE ' error: ' "$full" | sed -E 's/^.*ZTronScrollViewDemoUITests\///' | cut -c1-260 | sort | uniq | head -12
} | tee -a "$SP/results.txt"
xcrun simctl shutdown "$c" 2>/dev/null; xcrun simctl delete "$c"

#!/bin/bash
# usage: full.sh <name> <udid> <wt> <dd> <preferred|forced|uikit>  -- whole demo UI suite on one device, summary to results.txt
SP=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-nifty-dubinsky-277c66/c09224b1-dfc7-4493-9d2b-64c2ae10a05b/scratchpad
name="$1"; udid="$2"; wt="$3"; dd="$4"; mode="${5:-preferred}"
flags=""; case "$mode" in forced) flags="--forced";; uikit) flags="--uikit";; forced+uikit) flags="--forced --uikit";; esac
cd "$wt" || exit 1
mkdir -p "$SP/out"
scripts/test-demo-ui.sh "platform=iOS Simulator,id=$udid" $flags -derivedDataPath "$dd" -collect-test-diagnostics never $EXTRA > "$SP/out/$name.out" 2>&1
full=$(sed -n 's/.*full log: //p' "$SP/out/$name.out" | tail -1)
{
echo "$(date +%T) FULL $name mode=$mode log=$full"
grep -E "^Test Suite 'Selected tests'|Executed [0-9]+ tests?, with" "$full" | tail -2
grep -E "^Test Case .* (failed|skipped)" "$full" | sed 's/Test Case .-\[ZTronScrollViewDemoUITests\./  /' | sort | uniq
} | tee -a "$SP/results.txt"

#!/bin/bash
# usage: lane-diag.sh <label> <base-udid> <mode: preferred|forced> <only-testing target...>    (scratch tree $SP/diagtree with the UIKit probe; log -> diag-<label>-<mode>.log)
SP=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-competent-engelbart-ce0375/37cb43c2-d4c2-4e6b-94d0-75b8f5e3dbc4/scratchpad
WT=$SP/diagtree
label="$1"; base="$2"; mode="$3"; shift 3
flags=""; [ "$mode" = forced ] && flags="--forced"
only=(); for t in "$@"; do only+=("-only-testing:ZTronScrollViewDemoUITests/$t"); done
name="diag-$label-$mode"
c=$(xcrun simctl clone "$base" "s4-$name") || { echo "clone failed $name"; exit 1; }
rm -f $SP/diag.log
cd "$WT" || exit 1
TEST_RUNNER_ZS_DIAG=1 ZS_DIAG=1 ZS_NATIVE=${NATIVE:-0} TEST_RUNNER_ZS_NATIVE=${NATIVE:-0} scripts/test-demo-ui.sh "platform=iOS Simulator,id=$c" $flags -derivedDataPath "$SP/${DD:-ddD}" -collect-test-diagnostics never "${only[@]}" > "$SP/out/$name.out" 2>&1
full=$(sed -n 's/.*full log: //p' "$SP/out/$name.out" | tail -1)
cp $SP/diag.log "$SP/$name.log" 2>/dev/null
{
echo "$(date +%T) $name load=$(uptime | sed 's/.*load averages: //') log=$full diag=$SP/$name.log"
grep -E "Executed [0-9]+ tests?, with" "$full" | tail -1
grep -E "^Test Case .* (passed|failed|skipped)" "$full" | sed -E "s/Test Case .-\[ZTronScrollViewDemoUITests\.//; s/\]. (passed|failed|skipped) \(([0-9.]+) seconds\)\./ \1 \2s/" | sort | uniq -c
grep -hE ' error: ' "$full" | sed -E 's/^.*ZTronScrollViewDemoUITests\///' | cut -c1-300 | sort | uniq -c | head -8
} | tee -a "$SP/results.txt"
xcrun simctl shutdown "$c" 2>/dev/null; xcrun simctl delete "$c"

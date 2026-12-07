#!/bin/bash
# usage: lane.sh <label> <base-udid> <dd-name> <mode: preferred|forced> <only-testing target, e.g. ControlsUITests or ControlsUITests/testX> [more -only-testing targets]
# env: NATIVE=1 (native ScrollView baseline: ZS_NATIVE), ITERS=n (-test-iterations), KEEP=1 (keep the clone), EXTRA="..." (more xcodebuild args)
# clones <base-udid> to a private device, runs the Demo UI tests with its own derived data, deletes the clone, appends a summary to results.txt
SP=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-competent-engelbart-ce0375/37cb43c2-d4c2-4e6b-94d0-75b8f5e3dbc4/scratchpad
WT=/Users/admin/Documents/ZTronScrollView/.claude/worktrees/competent-engelbart-ce0375
label="$1"; base="$2"; dd="$SP/$3"; mode="$4"; shift 4
flags=""; case "$mode" in forced) flags="--forced";; uikit) flags="--uikit";; forced+uikit) flags="--forced --uikit";; esac
only=(); for t in "$@"; do only+=("-only-testing:ZTronScrollViewDemoUITests/$t"); done
it="${ITERS:-1}"; iterflag=(); [ "$it" != 1 ] && iterflag=(-test-iterations "$it")
[ -n "$NATIVE" ] && flags="$flags --native"
name="$label-$mode${NATIVE:+-native}"
c=$(xcrun simctl clone "$base" "s4-$name") || { echo "clone failed $name" | tee -a $SP/results.txt; exit 1; }
cd "$WT" || exit 1
ZS_NATIVE=${NATIVE:-0} TEST_RUNNER_ZS_NATIVE=${NATIVE:-0} scripts/test-demo-ui.sh "platform=iOS Simulator,id=$c" $flags -derivedDataPath "$dd" -collect-test-diagnostics never \
  "${only[@]}" "${iterflag[@]}" $EXTRA > "$SP/out/$name.out" 2>&1
full=$(sed -n 's/.*full log: //p' "$SP/out/$name.out" | tail -1)
{
echo "$(date +%T) $name mode=$mode native=${NATIVE:-0} load=$(uptime | sed 's/.*load averages: //') log=$full"
grep -E "Executed [0-9]+ tests?, with" "$full" | tail -1
grep -E "^Test Case .* (passed|failed|skipped)" "$full" | sed -E "s/Test Case .-\[ZTronScrollViewDemoUITests\.//; s/\]. (passed|failed|skipped) \(([0-9.]+) seconds\)\./ \1 \2s/" | sort | uniq -c
grep -hE ' error: ' "$full" | sed -E 's/^.*ZTronScrollViewDemoUITests\///' | cut -c1-300 | sort | uniq -c | head -8
grep -hE '^CTL ' "$full" | head -20
} | tee -a "$SP/results.txt"
[ -z "$KEEP" ] && { xcrun simctl shutdown "$c" 2>/dev/null; xcrun simctl delete "$c"; } || echo "kept clone $c"

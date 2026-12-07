#!/bin/bash
# usage: lane.sh <label> <base-udid> <dd-name> <preferred|forced|uikit|forced+uikit> [<only-testing target, e.g. UIKitControlsUITests>]...
# env: PAN=<mode> (TEST_RUNNER_ZS_PAN_MODE), NATIVE=1, ITERS=n, KEEP=1, EXTRA="...", WT=<tree to test>
# clones <base-udid> to a private device, runs the demo UI tests with its own derived data, deletes the clone, appends a summary to results.txt
SP=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-sharp-banach-dadf23/e38f44ae-2249-4580-846c-96f5c5be9943/scratchpad
WT=${WT:-$SP/wt}
label="$1"; base="$2"; dd="$SP/$3"; mode="$4"; shift 4
flags=""; case "$mode" in forced) flags="--forced";; uikit) flags="--uikit";; forced+uikit) flags="--forced --uikit";; esac
only=(); for t in "$@"; do only+=("-only-testing:ZTronScrollViewDemoUITests/$t"); done
it="${ITERS:-1}"; iterflag=(); [ "$it" != 1 ] && iterflag=(-test-iterations "$it")
[ -n "$NATIVE" ] && flags="$flags --native"
name="$label-$mode${PAN:+-$PAN}${NATIVE:+-native}"
c=$(xcrun simctl clone "$base" "s5-$name") || { echo "clone failed $name" | tee -a $SP/results.txt; exit 1; }
cd "$WT" || exit 1
TEST_RUNNER_ZS_PAN_MODE=${PAN:-} ZS_PAN_MODE=${PAN:-} scripts/test-demo-ui.sh "platform=iOS Simulator,id=$c" $flags -derivedDataPath "$dd" -collect-test-diagnostics never \
  "${only[@]}" "${iterflag[@]}" $EXTRA > "$SP/out/$name.out" 2>&1
full=$(sed -n 's/.*full log: //p' "$SP/out/$name.out" | tail -1)
{
echo "$(date +%T) $name mode=$mode pan=${PAN:-default} native=${NATIVE:-0} head=$(git -C $WT rev-parse --short HEAD) load=$(uptime | sed 's/.*load averages: //') log=$full"
grep -E "Executed [0-9]+ tests?, with" "$full" | tail -1
grep -E "^Test Case .* (passed|failed|skipped)" "$full" | sed -E "s/Test Case .-\[ZTronScrollViewDemoUITests\.//; s/\]. (passed|failed|skipped) \(([0-9.]+) seconds\)\./ \1 \2s/" | sort | uniq -c
grep -hE ' error: ' "$full" | sed -E 's/^.*ZTronScrollViewDemoUITests\///' | cut -c1-300 | sort | uniq -c | head -12
grep -hE "^(UICTL|CTL|MODEPROBE|MIXEDPROBE|LMPROBE|FLINGPROBE|CATCHDRAG|MIXED) " "$full" | head -40
} | tee -a "$SP/results.txt"
[ -z "$KEEP" ] && { xcrun simctl shutdown "$c" 2>/dev/null; xcrun simctl delete "$c"; } || echo "kept clone $c"

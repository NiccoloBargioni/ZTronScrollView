#!/bin/bash
# usage: run.sh <label> <preferred|forced|uikit> <udid> <dd-name> <test-id>...   env: GATE (variant), WRAP, ITERS, WT
# test-id: Suite/testName relative to ZTronScrollViewDemoUITests. One xcodebuild, summarised.
S=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-ecstatic-ramanujan-bd7af2/3841191a-d6c3-4d45-9d60-c646beb09b07/scratchpad
label="$1"; mode="$2"; udid="$3"; ddn="$4"; shift 4
WT="${WT:-/Users/admin/Documents/ZTronScrollView/.claude/worktrees/ecstatic-ramanujan-bd7af2}"
DD="$S/dd-$ddn"
flag=""; [ "$mode" = forced ] && flag="--forced"; [ "$mode" = uikit ] && flag="--uikit"
args=(); for t in "$@"; do args+=("-only-testing:ZTronScrollViewDemoUITests/$t"); done
iterflag=""; [ -n "$ITERS" ] && iterflag="-test-iterations $ITERS"
cd "$WT" || exit 1
export TEST_RUNNER_ZS_GATE="$GATE" ZS_GATE="$GATE" TEST_RUNNER_ZS_CTL_WRAP="$WRAP" ZS_CTL_WRAP="$WRAP" TEST_RUNNER_ZS_PAN_MODE="$PANMODE" ZS_PAN_MODE="$PANMODE" TEST_RUNNER_ZS_STATIC_LOCK="$STATICLOCK" ZS_STATIC_LOCK="$STATICLOCK"
scripts/test-demo-ui.sh "platform=iOS Simulator,id=$udid" $flag -derivedDataPath "$DD" "${args[@]}" $iterflag -collect-test-diagnostics never > "$S/out/$label.out" 2>&1
rc=$?
full=$(sed -n 's/.*full log: //p' "$S/out/$label.out" | tail -1)
p=$(grep -c "^Test Case '.*' passed" "$full"); f=$(grep -c "^Test Case '.*' failed" "$full"); s=$(grep -c "^Test Case '.*' skipped" "$full")
b=$(grep -c "error:.*\.swift\|\*\* BUILD FAILED" "$full")
echo "$(date +%T) $label $mode gate=${GATE:-base} pan=${PANMODE:-default} wrap=${WRAP:-none} rc=$rc passed=$p failed=$f skipped=$s builderr=$b log=$full"
grep "^Test Case '.*' failed" "$full" | sed "s/Test Case '//; s/' failed.*//" | sort | uniq -c | sed 's/^/   FAILED: /'
grep -h "^ZZ \|^PAN \|^CTL " "$full" | head -${SHOW:-0}

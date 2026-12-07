#!/bin/bash
# usage: suite.sh <name> <preferred|forced> <udid> <test-id>...     (env WT, DD, ITERS)
# test-id: Suite or Suite/testName (relative to ZTronScrollViewDemoUITests). One xcodebuild invocation, summarised.
S=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-determined-lederberg-7907ea/4ef0bef2-387e-4391-824b-7b1473ff9118/scratchpad
name="$1"; mode="$2"; udid="$3"; shift 3
WT="${WT:-/Users/admin/Documents/ZTronScrollView/.claude/worktrees/determined-lederberg-7907ea}"
DD="${DD:-$S/dd-head}"
flag=""; [ "$mode" = forced ] && flag="--forced"
args=(); for t in "$@"; do args+=("-only-testing:ZTronScrollViewDemoUITests/$t"); done
iterflag=""; [ -n "$ITERS" ] && iterflag="-test-iterations $ITERS"
cd "$WT" || exit 1
mkdir -p "$S/out"
scripts/test-demo-ui.sh "platform=iOS Simulator,id=$udid" $flag -derivedDataPath "$DD" "${args[@]}" $iterflag -collect-test-diagnostics never > "$S/out/$name.out" 2>&1
rc=$?
full=$(sed -n 's/.*full log: //p' "$S/out/$name.out" | tail -1)
p=$(grep -c "^Test Case '.*' passed" "$full"); f=$(grep -c "^Test Case '.*' failed" "$full"); s=$(grep -c "^Test Case '.*' skipped" "$full")
restarts=$(grep -c "Restarting after" "$full")
echo "$(date +%T) $name $mode rc=$rc passed=$p failed=$f skipped=$s restarts=$restarts log=$full"
grep "^Test Case '.*' failed" "$full" | sed "s/Test Case '//; s/' failed.*//" | sort -u | sed 's/^/   FAILED: /'

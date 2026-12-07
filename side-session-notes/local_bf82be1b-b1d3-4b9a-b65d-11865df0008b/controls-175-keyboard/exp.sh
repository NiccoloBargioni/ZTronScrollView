#!/bin/bash
# usage: exp.sh <name> [preferred|forced] [udid] [only-testing id]   (env ITERS, WT, DD)
S=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-determined-lederberg-7907ea/4ef0bef2-387e-4391-824b-7b1473ff9118/scratchpad
name="$1"; mode="${2:-preferred}"; udid="${3:-AC045DA6-F92C-47CC-9925-9AE291422F3A}"; test="${4:-PanUITests/testControlsUsable}"
short=${test##*/}
WT="${WT:-/Users/admin/Documents/ZTronScrollView/.claude/worktrees/determined-lederberg-7907ea}"
DD="${DD:-$S/dd-head}"
flag=""; [ "$mode" = forced ] && flag="--forced"
iterflag="-test-iterations ${ITERS:-5}"; [ "${ITERS:-5}" = 1 ] && iterflag=""
cd "$WT" || exit 1
mkdir -p "$S/out"
scripts/test-demo-ui.sh "platform=iOS Simulator,id=$udid" $flag -derivedDataPath "$DD" \
  "-only-testing:ZTronScrollViewDemoUITests/$test" $iterflag -collect-test-diagnostics never > "$S/out/$name.out" 2>&1
full=$(sed -n 's/.*full log: //p' "$S/out/$name.out" | tail -1)
p=$(grep -c "^Test Case '.*$short.*' passed" "$full"); f=$(grep -c "^Test Case '.*$short.*' failed" "$full")
b=$(grep -c "error: .*\*\*\* BUILD\|BUILD FAILED\|error:.*\.swift" "$full")
echo "$(date +%T) $name $mode pass=$p fail=$f builderr=$b log=$full"

#!/bin/bash
# like exp.sh but in an explicit worktree: expwt.sh <wt> <name> <udid> <dd> <mode> <only-testing>
SP=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-nifty-dubinsky-277c66/c09224b1-dfc7-4493-9d2b-64c2ae10a05b/scratchpad
wt="$1"; name="$2"; udid="$3"; dd="$4"; mode="${5:-preferred}"; test="${6:-PanUITests/testControlsUsable}"
flags=""; case "$mode" in forced) flags="--forced";; uikit) flags="--uikit";; forced+uikit) flags="--forced --uikit";; esac
it="${ITERS:-1}"; iterflag="-test-iterations $it"; [ "$it" = 1 ] && iterflag=""
cd "$wt" || exit 1
mkdir -p "$SP/out"
scripts/test-demo-ui.sh "platform=iOS Simulator,id=$udid" $flags -derivedDataPath "$dd" -collect-test-diagnostics never \
  "-only-testing:ZTronScrollViewDemoUITests/$test" $iterflag $EXTRA > "$SP/out/$name.out" 2>&1
full=$(sed -n 's/.*full log: //p' "$SP/out/$name.out" | tail -1)
short=${test##*/}
p=$(grep -c "^Test Case '.*$short.*' passed" "$full"); f=$(grep -c "^Test Case '.*$short.*' failed" "$full")
b=$(grep -cE ' error: .*\.swift|\*\* BUILD FAILED' "$full")
echo "$(date +%T) $name mode=$mode pass=$p fail=$f builderr=$b log=$full" | tee -a "$SP/results.txt"
grep -hE '^CTL ' "$full" | sort | uniq -c | head -5 | tee -a "$SP/results.txt"
grep -hE ' error: ' "$full" | sed 's/^.*PanUITests/PanUITests/' | cut -c1-260 | sort | uniq -c | head -4 | tee -a "$SP/results.txt"

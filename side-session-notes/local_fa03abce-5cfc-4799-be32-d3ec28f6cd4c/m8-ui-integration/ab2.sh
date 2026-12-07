#!/bin/bash
# Bisect helper: one demo UI test (default PanUITests/testControlsUsable) at several commits on ONE simulator,
# through scripts/test-demo-ui.sh only. Worktree $S/wt-<name> and derived data $S/dd-ab-<name> are created/reused per name.
# usage: ab2.sh <udid> <iterations> <preferred|forced> <name=sha>...      (env TEST overrides the test id)
udid="$1"; iters="$2"; mode="$3"; shift 3
test="${TEST:-PanUITests/testControlsUsable}"; short=${test##*/}
S=/private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-awesome-stonebraker-4fe43f/ff3c079d-787c-4ea8-aa7f-66032776c5e4/scratchpad
HEADWT=/Users/admin/Documents/ZTronScrollView/.claude/worktrees/awesome-stonebraker-4fe43f
flag=""; [ "$mode" = forced ] && flag="--forced"
mkdir -p "$S/ab"
for spec in "$@"; do
  name=${spec%%=*}; sha=${spec#*=}
  wt="$S/wt-$name"
  [ -d "$wt" ] || (cd "$HEADWT" && git worktree add --detach "$wt" "$sha" >/dev/null 2>&1)
  cd "$wt" || { echo "no worktree for $name"; continue; }
  log="$S/ab/$mode-$name.out"
  scripts/test-demo-ui.sh "platform=iOS Simulator,id=$udid" $flag -derivedDataPath "$S/dd-ab-$name" \
    "-only-testing:ZTronScrollViewDemoUITests/$test" -test-iterations "$iters" -collect-test-diagnostics never > "$log" 2>&1
  full=$(sed -n 's/.*full log: //p' "$log" | tail -1)
  p=$(grep -c "^Test Case '.*$short.*' passed" "$full"); f=$(grep -c "^Test Case '.*$short.*' failed" "$full")
  echo "$(date +%T) $mode variant=$name ($(git rev-parse --short HEAD)) test=$short pass=$p fail=$f log=$full"
done
echo "$(date +%T) ab2 done"

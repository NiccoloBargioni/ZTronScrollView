#!/bin/bash
# uilane99.sh <name> <udid> <extra launch args> : Y1 Y4 Y5 C2 M2 on the scratch build, under the machine-wide UI lock
SCR=/private/tmp/claude-501/s/777179534631/scratchpad; T=$SCR/wt99; L=/Users/admin/Documents/ZTronScrollView/.git/ztron-ui-lane.lock
name=$1; id=$2; args=$3
n=0; until mkdir "$L" 2>/dev/null; do sleep 30; n=$((n+1)); [ $n -gt 100 ] && { echo "blocked: lock" > $SCR/ui99-$name.out; exit 9; }; done
trap 'rm -rf "$L"' EXIT
printf 'session item-99 diagnosis\nlane %s\nstart %s\npid %s\n' "$name" "$(date '+%F %T')" "$$" > "$L/owner"
cd "$T" || exit 1
export ZS_EXTRA_ARGS="$args" TEST_RUNNER_ZS_EXTRA_ARGS="$args"
C=ZTronScrollViewDemoUITests/SheetUITests
scripts/test-demo-ui.sh "platform=iOS Simulator,id=$id" -derivedDataPath "$SCR/dd99" -collect-test-diagnostics never \
  -only-testing:$C/testY1_mediumUpwardDragExpandsThenTheContentScrolls -only-testing:$C/testY4_equivalentToNativeC1AndC2 \
  -only-testing:$C/testY5_aButtonInTheContentWorksWhileYielding -only-testing:$C/testC2_ours -only-testing:$C/testM2_ours > "$SCR/ui99-$name.out" 2>&1
echo "exit=$?" >> "$SCR/ui99-$name.out"
full=$(grep -o 'full log: [^ ]*' "$SCR/ui99-$name.out" | tail -1 | cut -d' ' -f3); [ -n "$full" ] && cp "$full" "$SCR/ui99-$name.full.log"

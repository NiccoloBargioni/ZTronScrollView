#!/bin/bash
# The item 99 fix's UI lanes (claude/item99-sheet-start): one hold of the machine-wide UI lock, seven short lanes, private clones.
SCR=/private/tmp/claude-501/s/777179534631/scratchpad; N=/Users/admin/Documents/ZTronScrollView/.claude/worktrees/item99-sheet-start
L=/Users/admin/Documents/ZTronScrollView/.git/ztron-ui-lane.lock; source $SCR/ui/ids.env; ST=$SCR/ui/chain.status
echo "waiting for the lock $(date +%T)" >> $ST
n=0; until mkdir "$L" 2>/dev/null; do sleep 20; n=$((n+1)); [ $n -gt 540 ] && { echo "blocked: lock" >> $ST; exit 9; }; done
trap 'rm -rf "$L"' EXIT
printf 'session item-99 fix (claude/item99-sheet-start)\nlanes on185 off185 forced185 off27 on27 off175 on175 (~40 min)\nstart %s\npid %s\n' "$(date '+%F %T')" "$$" > "$L/owner"
echo "lock taken $(date +%T)" >> $ST
lane() { local name=$1 id=$2 gate=$3; shift 3
  xcrun simctl boot $id 2>/dev/null; xcrun simctl bootstatus $id -b >/dev/null 2>&1
  if [ $gate = on ]; then export ZS_EXTRA_ARGS="-ZTronSheetProxy on" TEST_RUNNER_ZS_EXTRA_ARGS="-ZTronSheetProxy on"; else export ZS_EXTRA_ARGS="" TEST_RUNNER_ZS_EXTRA_ARGS=""; fi
  echo "$name start $(date +%T)" >> $ST
  (cd $N && scripts/test-demo-ui.sh "platform=iOS Simulator,id=$id" "$@" -derivedDataPath $SCR/ddui -collect-test-diagnostics never) > $SCR/ui/$name.out 2>&1
  echo "$name exit=$? $(date +%T)" >> $ST
  local full=$(grep -o 'full log: [^ ]*' $SCR/ui/$name.out | tail -1 | cut -d' ' -f3); [ -n "$full" ] && cp "$full" $SCR/ui/$name.full.log
  xcrun simctl shutdown $id 2>/dev/null
}
U=ZTronScrollViewDemoUITests; S=$U/SheetUITests; D=$U/ScrollDisabledUITests
Y="-only-testing:$S/testY1_mediumUpwardDragExpandsThenTheContentScrolls -only-testing:$S/testY4_equivalentToNativeC1AndC2 -only-testing:$S/testY5_aButtonInTheContentWorksWhileYielding"
MED="-only-testing:$S/testA1_ours -only-testing:$S/testC1_ours -only-testing:$S/testC2_ours -only-testing:$S/testM2_ours"
SD="-only-testing:$D/testSheetMediumStartsAtTheTop -only-testing:$D/testSheetMediumInitialBottomStartsAtTheBottomOfTheDetent -only-testing:$D/testSheetMediumDisabledViewFollowsTheViewportNotTheFinger -only-testing:$D/testSheetMediumScrollDisabledStopsTheView"
lane on185 $U185 on -only-testing:$S -only-testing:$D
lane off185 $U185 off -only-testing:$D $Y
lane forced185 $U185 off --forced -only-testing:$D
lane off27 $U27 off -only-testing:$D
lane on27 $U27 on $Y $MED $SD
lane off175 $U175 off -only-testing:$D
lane on175 $U175 on $Y $MED $SD
echo "chain done $(date +%T)" >> $ST

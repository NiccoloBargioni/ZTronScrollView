#!/bin/bash
# cost5-E a2.sh <udid> <tag> <bundleA> <bundleB>: lossless shots A vs B (bundle ids explicit) at rest on 13 screens (cost4-A's set) and in the
# seam lab's 360 pt app-animated pull at hold (3.0 s) and after release (7.5 s) for topAligned / follows / stretch+text, 2 launches;
# seam-lab S4 counters (0.8 s, 6 s) x3 launches each. FORCED=1 adds -ZTronForceAllFallbacks.
source /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost6/cost6-E/env.sh
U=$1; TG=$2; A=$3; Bb=$4; O=$G/out/a2-$TG; mkdir -p $O; FF=(); [ "${FORCED:-0}" = 1 ] && FF=(-ZTronForceAllFallbacks)
for b in $A $Bb; do xcrun simctl get_app_container $U $b >/dev/null 2>&1 || { echo "not installed $b"; exit 3; }; done
xcrun simctl status_bar $U override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3 >/dev/null 2>&1
shot() { # <name> <bundle> <secs...> -- <args>
  local nm=$1 bid=$2; shift 2; local ts=(); while [ "$1" != "--" ]; do ts+=($1); shift; done; shift
  gate; xcrun simctl terminate $U $bid >/dev/null 2>&1
  xcrun simctl launch --terminate-running-process $U $bid -ZTronScreen "$@" "${FF[@]}" >/dev/null 2>&1
  local prev=0; for t in "${ts[@]}"; do sleep $(python3 -c "print(max(0,$t-$prev))"); prev=$t; xcrun simctl io $U screenshot --type=png $O/$nm-$t.png >/dev/null 2>&1; done
  xcrun simctl terminate $U $bid >/dev/null 2>&1
}
i=0
for sc in "proof" "refresh" "profile" "banner" "appbanner" "zoom" "targets" "controls" "shortContent" "seamlab -ZTronHeaderBehavior stretch -ZTronSeamHeaderText 1" "seamlab" "applab -APKind zt -APSecond 0" "applab -APKind zth -APSecond 0"; do
  i=$((i+1)); for s in A B; do b=$A; [ $s = B ] && b=$Bb; shot r$i-$s $b 2.5 -- $sc; done
  echo "rest s$i [$sc] $(python3 -I $G/bin/pxdiff.py $O/r$i-A-2.5.png $O/r$i-B-2.5.png)" >> $O/diff.txt; done
for v in "top:" "fol:-ZTronSeamFitting follows" "str:-ZTronHeaderBehavior stretch -ZTronSeamHeaderText 1"; do
  k=${v%%:*}; ex=(${v#*:})
  for rep in 1 2; do for s in A B; do b=$A; [ $s = B ] && b=$Bb
    shot p$k$rep-$s $b 3.0 7.5 -- seamlab -ZTronVerifyPara 1 -ZTronSpikePull 360 -ZTronSpikePullDur 1 -ZTronSpikePullHold 2 "${ex[@]}"; done
    for t in 3.0 7.5; do echo "pull $k rep$rep t=$t $(python3 -I $G/bin/pxdiff.py $O/p$k$rep-A-$t.png $O/p$k$rep-B-$t.png)" >> $O/diff.txt; done; done; done
echo "sanity hold vs after (A, str1): $(python3 -I $G/bin/pxdiff.py $O/pstr1-A-3.0.png $O/pstr1-A-7.5.png)" >> $O/diff.txt
for rep in 1 2 3; do for s in A B; do b=$A; [ $s = B ] && b=$Bb
  xcrun simctl launch --console-pty --terminate-running-process $U $b -ZTronScreen seamlab -ZTronHeaderBehavior stretch -ZTronSeamHeaderText 1 -ZTronVerifyPara 1 -ZTronSpikePull 360 -ZTronSpikePullDur 1 -ZTronSpikePullHold 1 -ZTronSeamCounters 0.8,6 "${FF[@]}" > $O/counters-$s-$rep.log 2>&1 &
  lp=$!; sleep 7; xcrun simctl terminate $U $b >/dev/null 2>&1; kill $lp 2>/dev/null; wait $lp 2>/dev/null
  echo "$s$rep $(grep -a 'SEAMLAB counters' $O/counters-$s-$rep.log | tr '\n' ' ')" >> $O/counters.txt; done; done
xcrun simctl status_bar $U clear >/dev/null 2>&1
cat $O/diff.txt

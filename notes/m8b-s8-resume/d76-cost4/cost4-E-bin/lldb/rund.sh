#!/bin/bash
# cost4-E lldb/run.sh <label> <udid> [extra launch args]: C3 seam lab (pull at PD s), attach lldb at ATT s, count drawInContext: per engine tick (dc.py)
# (cost3-O's cf.py miss logger on ConformanceState::cacheResult) with MARKs at the engine's apply / observe / KVO callback.
source /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost4/cost4-E/env.sh
L=$1; U=$2; shift 2; O=$G/lldb/$L; rm -rf $O; mkdir -p $O; bid=$BX
xcrun simctl terminate $U $bid >/dev/null 2>&1
xcrun simctl launch --console-pty --terminate-running-process $U $bid -ZTronScreen seamlab "${COM[@]}" -ZTronVerifyPara 1 -ZTronSpikePull 360 -ZTronSpikePullDur ${PDUR:-1} -ZTronSpikePullHold 1 -ZTronSpikePullDelay ${PD:-12} "$@" > $O/app.log 2>&1 &
lp=$!
sleep ${ATT:-5}
pid=$(xcrun simctl spawn $U launchctl list 2>/dev/null | awk -v b="$bid" 'index($3, "UIKitApplication:" b "[") == 1 && $1 != "-" {print $1}' | tail -1)
echo "pid $pid"
cat > $O/cmds.txt <<EOC
process attach --pid $pid
command script import $G/lldb/dc.py
script dc.OUT = '$O/hits.tsv'
br set -n "ZTronScrollView.HeaderRasterEngine.tick(scale: CoreGraphics.CGFloat) -> ()"
br command add -F dc.tick 1
br set -S drawInContext:
br command add -F dc.draw 2
br set -n "ZTronScrollView.HeaderRasterEngine.restore(reason: Swift.String) -> ()"
br command add -F dc.mark 3
continue
EOC
( sleep ${HOLD:-40}; xcrun simctl terminate $U $bid >/dev/null 2>&1 ) &
xcrun lldb --batch -s $O/cmds.txt > $O/lldb.log 2>&1
kill $lp 2>/dev/null; wait $lp 2>/dev/null
echo "hits $(wc -l < $O/hits.tsv 2>/dev/null)"

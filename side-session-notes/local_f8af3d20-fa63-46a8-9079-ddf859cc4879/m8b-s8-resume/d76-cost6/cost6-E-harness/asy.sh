#!/bin/bash
# cost6-E asy.sh <tag> [args]: seam lab 12 s pull, 4 s main-thread sample; prints AsyncRenderer threads + renderOnMainThread / busy main samples
source /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost6/cost6-E/env.sh
T=$1; shift; O=$G/out/sample; mkdir -p $O
pid=$(xcrun simctl launch --terminate-running-process ${UU:-$U27} ${BID:-$BP.ed} -ZTronScreen seamlab "${COM[@]}" -ZTronVerifyPara 1 "$@" -ZTronSpikePull 360 -ZTronSpikePullDur 12 -ZTronSpikePullHold 1 | awk '{print $NF}')
sleep 2.5; sample $pid 4 1 -mayDie -file $O/$T.txt >/dev/null 2>&1; xcrun simctl terminate ${UU:-$U27} ${BID:-$BP.ed}
a=$(grep -c 'Thread_.*AsyncRenderer' $O/$T.txt); m=$(awk '/Thread_/{n++} n==1' $O/$T.txt | grep 'renderOnMainThread' | head -1 | sed 's/^[ +!:|]*//' | awk '{print $1}')
idle=$(awk '/Thread_/{n++} n==1' $O/$T.txt | grep -m1 'mach_msg2_trap' | sed 's/^[ +!:|]*//' | awk '{print $1}'); tot=$(awk '/Thread_/{n++} n==1' $O/$T.txt | grep -m1 'Thread_' | awk '{print $1}')
echo "$T async=$a mainRender=${m:-0} mainBusy=$((tot - ${idle:-0}))/$tot load=$(sysctl -n vm.loadavg | awk '{print $2}')"

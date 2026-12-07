#!/bin/bash
# cost5-E ade.sh <udid> <tag> <reps>: A9 (a) visit+writes per pulled frame (E + GapCCost 1, flush after the release; n and f), (d) store
# bytes vs s^2 x rest (same logs), (e) footprint at 0.8 / 2.5 (held) / 6 / 13 s: E vs off vs N25 (native para grown 2.5). Cost lock.
source /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost6/cost6-E/env.sh
U=$1; TAG=$2; R=$3; O=$G/out/$TAG; mkdir -p $O
trap 'exit 130' INT TERM
until [ $(sysctl -n vm.loadavg | awk '{print int($2)}') -lt 30 ]; do sleep 60; done
lock "$LC" "ade $TAG lane ${LANE:-?}"; trap 'mine "$LC" && rm -rf "$LC"' EXIT; prog "took cost lock ($TAG, lane ${LANE:-?}, load $(load1))"
FF=(); [ "${FORCED:-0}" = 1 ] && FF=(-ZTronForceAllFallbacks)
SA=(seamlab "${COM[@]}" -ZTronVerifyPara 1 -ZTronSpikePull 360 "${FF[@]}")
EF=("${ALL[@]}" "${KF[@]}" "${P2[@]}" "${E3[@]}" "${E4[@]}")
for r in $(seq 1 $R); do
  WAIT=7 bash $G/bin/costrun.sh $U $O a-n-$r ${EB:?} "${SA[@]}" -ZTronSpikePullDur 1 -ZTronSpikePullHold 1 "${EF[@]}" -ZTronGapCCost 1 -ZTronGapCFlushAt 5.5
  WAIT=5.5 bash $G/bin/costrun.sh $U $O a-f-$r ${EB:?} "${SA[@]}" -ZTronSpikePullDur 0.3 -ZTronSpikePullHold 1 "${EF[@]}" -ZTronGapCCost 1 -ZTronGapCFlushAt 4
done
for r in 1 2; do
  WAIT=14 bash $G/bin/costrun.sh $U $O e-N25-$r ${EB:?} seamlab "${COM[@]}" -ZTronGapCNativePara 2.5 -ZTronSpikePullDur 1 -ZTronSpikePullHold 1 -ZTronVerifyMem 0.8,2.5,6,13 "${FF[@]}"
  WAIT=14 bash $G/bin/costrun.sh $U $O e-off-$r ${EB:?} "${SA[@]}" -ZTronSpikePullDur 1 -ZTronSpikePullHold 1 -ZTronVerifyMem 0.8,2.5,6,13
  WAIT=14 bash $G/bin/costrun.sh $U $O e-E-$r ${EB:?} "${SA[@]}" -ZTronSpikePullDur 1 -ZTronSpikePullHold 1 "${EF[@]}" -ZTronVerifyMem 0.8,2.5,6,13
done
prog "released cost lock ($TAG)"; echo "ADE $TAG DONE $(date +%T)"

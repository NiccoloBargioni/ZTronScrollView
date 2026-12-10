#!/bin/bash
# cost5-E ape.sh <udid> <tag> <reps> "<cfgs>": round 3's seam-lab appear frame on the engine app ($EB): off | offK | E (C3 + E4) | C3.
source /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost6/cost6-E/env.sh
U=$1; TAG=$2; R=$3; CF=($4); O=$G/out/$TAG; mkdir -p $O
trap 'exit 130' INT TERM
until [ $(sysctl -n vm.loadavg | awk '{print int($2)}') -lt 30 ]; do sleep 60; done
lock "$LC" "appear $TAG lane ${LANE:-?}"; trap 'mine "$LC" && rm -rf "$LC"' EXIT; prog "took cost lock ($TAG, lane ${LANE:-?}, load $(load1))"
FF=(); [ "${FORCED:-0}" = 1 ] && FF=(-ZTronForceAllFallbacks)
E=(-ZTronScreenDelay 1 -ZTronS2MeterEarly 3 -ZTronSpikePullDelay 4)
SA=(seamlab "${COM[@]}" -ZTronVerifyPara 1 -ZTronSpikePull 360)
K3=("${ALL[@]}" "${KF[@]}" "${P2[@]}" "${E3[@]}")
n=${#CF[@]}
for r in $(seq ${R0:-1} $R); do
  for i in $(seq 0 $((n-1))); do
    c=${CF[$(( (i + r) % n ))]}
    case $c in off) A=() ;; offK) A=("${KF[@]}") ;; C3) A=("${K3[@]}") ;; E) A=("${K3[@]}" "${E4[@]}") ;; esac
    for a in 1 2 3; do
      WAIT=4.5 bash $G/bin/costrun.sh $U $O AP-$c-$r ${EB:?} "${SA[@]}" "${E[@]}" "${A[@]}" "${FF[@]}"
      python3 -I -c "import sys; l=[x for x in open('$O/runs.txt') if x.startswith('AP-$c-$r ')][-1].split(); sys.exit(0 if max(float(l[3]),float(l[5]))<30 else 1)" && break
      echo "AP-$c-$r retake $a" >> $O/retakes.txt
    done
  done
done
prog "released cost lock ($TAG)"; echo "APPEAR $TAG DONE $(date +%T)"

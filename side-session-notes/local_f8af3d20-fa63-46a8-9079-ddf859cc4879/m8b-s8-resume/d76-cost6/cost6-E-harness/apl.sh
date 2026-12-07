#!/bin/bash
# cost5-E apl.sh <udid> <tag> <reps> "<cfgs>": cost4-A's matched appear screens (applab), interleaved, order rotated per rep.
# cfg = <kind><app>: kind nat|nath|zt|zth; app H ($HB, HT4) | 0 ($ZB, clean tip + harness) | T ($TB). Cost lock per batch; load < 30 (retake 3x).
source /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost6/cost6-E/env.sh
U=$1; TAG=$2; R=$3; CF=($4); O=$G/out/$TAG; mkdir -p $O
trap 'exit 130' INT TERM
until [ $(sysctl -n vm.loadavg | awk '{print int($2)}') -lt 30 ]; do sleep 60; done
lock "$LC" "appear $TAG lane ${LANE:-?}"; trap 'mine "$LC" && rm -rf "$LC"' EXIT; prog "took cost lock ($TAG, lane ${LANE:-?}, load $(load1))"
FF=(); [ "${FORCED:-0}" = 1 ] && FF=(-ZTronForceAllFallbacks)
n=${#CF[@]}
for r in $(seq ${R0:-1} $R); do
  for i in $(seq 0 $((n-1))); do
    c=${CF[$(( (i + r) % n ))]}; app=${c: -1}; kind=${c%?}
    case $app in H) bid=$HB ;; 0) bid=$ZB ;; T) bid=$TB ;; esac
    for a in 1 2 3; do
      WAIT=5.6 bash $G/bin/costrun.sh $U $O AP-$c-$r $bid applab -APKind $kind -ZTronScreenDelay 1 -ZTronS2MeterEarly 4.6 "${FF[@]}"
      python3 -I -c "import sys; l=[x for x in open('$O/runs.txt') if x.startswith('AP-$c-$r ')][-1].split(); sys.exit(0 if max(float(l[3]),float(l[5]))<30 else 1)" && break
      echo "AP-$c-$r retake $a" >> $O/retakes.txt
    done
  done
done
prog "released cost lock ($TAG)"; echo "APPEAR $TAG DONE $(date +%T)"

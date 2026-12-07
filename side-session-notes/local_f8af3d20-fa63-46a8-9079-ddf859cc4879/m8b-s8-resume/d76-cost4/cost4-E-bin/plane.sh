#!/bin/bash
# cost4-E plane.sh <udid> <tag> <reps> "<speeds>" "<cfgs>" [extra]: interleaved per rep (cfg order rotated per rep, speeds rotated too).
# Holds the cost lock for this batch only; retakes a run whose start/end 1-min load >= 30 (3 tries).
source /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost4/cost4-E/env.sh
U=$1; TAG=$2; REPS=$3; SPS=($4); CF=($5); shift 5
O=$G/out/$TAG; mkdir -p $O
lock "$LC" "cost $TAG lane ${LANE:-?}"; prog "took cost lock ($TAG, lane ${LANE:-?}, load $(load1))"
trap 'rm -rf "$LC"' EXIT; trap 'exit 130' INT TERM   # cost4-E: only after the lock is ours
n=${#CF[@]}; m=${#SPS[@]}
for r in $(seq ${R0:-1} $REPS); do
  for j in $(seq 0 $((m-1))); do
    sp=${SPS[$(( (j + r) % m ))]}
    for i in $(seq 0 $((n-1))); do
      c=${CF[$(( (i + r) % n ))]}; L=${SC:-P25}-$sp-$c-$r
      for a in 1 2 3; do
        bash $G/bin/vrun.sh $U $O $L "$@"
        python3 -I -c "import sys; p=open('$O/runs.txt').read().split('\n'); l=[x for x in p if x.startswith('$L ')][-1].split(); sys.exit(0 if max(float(l[3]),float(l[5]))<30 else 1)" && break
        echo "$L retake $a" >> $O/retakes.txt
      done
    done
  done
done
prog "released cost lock ($TAG)"
echo "PLANE $TAG DONE $(date +%T)"

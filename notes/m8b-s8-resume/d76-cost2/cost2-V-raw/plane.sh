#!/bin/bash
# cost2-V plane.sh <udid> <tag> <reps> "<speeds>" "<cfgs>" [extra]: interleaved per rep: for each speed, each cfg (rotated per rep), scen P25.
# Holds the cost lock for the whole batch; retakes any run whose start or end 1-min load is >= 30 (up to 3 times).
source /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost2/cost2-V/env.sh
U=$1; TAG=$2; REPS=$3; SPS=($4); CF=($5); shift 5
O=$G/out/$TAG; mkdir -p $O
trap 'rm -rf "$LC"' EXIT; trap 'exit 130' INT TERM
lock "$LC" "cost $TAG"; prog "took cost lock ($TAG, load $(load1))"
n=${#CF[@]}
for r in $(seq ${R0:-1} $REPS); do
  for sp in "${SPS[@]}"; do
    for i in $(seq 0 $((n-1))); do
      c=${CF[$(( (i + r) % n ))]}; L=${SC:-P25}-$sp-$c-$r
      for a in 1 2 3; do
        bash $G/bin/vrun.sh $U $O $L "$@"
        python3 -c "import sys; p=open('$O/runs.txt').read().split('\n'); l=[x for x in p if x.startswith('$L ')][-1].split(); sys.exit(0 if max(float(l[3]),float(l[5]))<30 else 1)" && break
        echo "$L retake $a" >> $O/retakes.txt
      done
    done
  done
done
prog "released cost lock ($TAG)"
echo "PLANE $TAG DONE $(date +%T)"

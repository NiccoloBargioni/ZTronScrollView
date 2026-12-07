#!/bin/bash
# cost5-E tb.sh <udid> <tag> <reps> "<speeds>" "<cfgs>" [extra]: diagnostic trace batch (any load; recorded), E4X=,trace added to E-family
source /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost6/cost6-E/env.sh
U=$1; TAG=$2; REPS=$3; SPS=($4); CF=($5); shift 5
O=$G/out/$TAG; mkdir -p $O
trap 'exit 130' INT TERM
lock "$LC" "cost-trace $TAG"; trap 'mine "$LC" && rm -rf "$LC"' EXIT; prog "took cost lock (trace $TAG, load $(load1))"
n=${#CF[@]}; m=${#SPS[@]}
for r in $(seq 1 $REPS); do for j in $(seq 0 $((m-1))); do sp=${SPS[$(( (j + r) % m ))]}
  for i in $(seq 0 $((n-1))); do c=${CF[$(( (i + r) % n ))]}
    FA=5.5; case $sp in L|M) FA=8.5 ;; esac
    E4X=${E4X:-,trace} COSTMAX=${COSTMAX:-5000} bash $G/bin/vrun.sh $U $O T-$sp-$c-$r -ZTronGapCCost 1 -ZTronGapCFlushAt $FA "$@"
  done; done; done
prog "released cost lock (trace $TAG)"; echo "TB $TAG DONE $(date +%T)"

#!/bin/bash
# cost4-E tb.sh <udid> <tag> <reps> "<speeds>" "<cfgs>": engine-own-time trace batch (E4T, diagnostic: any load, recorded), paired
# and rotated like plane.sh; flush after the release window per speed. Cost lock for the batch.
source /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost4/cost4-E/env.sh
U=$1; TAG=$2; REPS=$3; SPS=($4); CF=($5)
O=$G/out/$TAG; mkdir -p $O
lock "$LC" "cost-trace $TAG lane ${LANE:-?}"; prog "took cost lock (trace $TAG, lane ${LANE:-?}, load $(load1))"
trap 'rm -rf "$LC"' EXIT; trap 'exit 130' INT TERM   # cost4-E: only after the lock is ours (a waiting script killed must not remove the holder's lock)
n=${#CF[@]}; m=${#SPS[@]}
for r in $(seq 1 $REPS); do
  for j in $(seq 0 $((m-1))); do
    sp=${SPS[$(( (j + r) % m ))]}
    case $sp in n) FA=5.2 ;; f) FA=4.0 ;; L) FA=8.5 ;; M) FA=7.0 ;; esac
    for i in $(seq 0 $((n-1))); do
      c=${CF[$(( (i + r) % n ))]}
      COSTMAX=${COSTMAX:-5000} bash $G/bin/vrun.sh $U $O T-$sp-$c-$r -ZTronGapCFlushAt $FA
    done
  done
done
prog "released cost lock (trace $TAG)"; echo "TB $TAG DONE $(date +%T)"

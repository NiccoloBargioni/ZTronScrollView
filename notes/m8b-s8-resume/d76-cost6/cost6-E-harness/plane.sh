#!/bin/bash
# cost6-E plane.sh <udid> <tag> <reps> "<speeds>" "<cfgs>" [extra]: interleaved per rep (cfg order rotated per rep, speeds rotated).
# Cost lock for this batch only; retake a run whose start/end 1-min load >= 30 (3 tries). 17.9 fix: after <reps>, TOP-UP reps
# (up to TOPMAX, default 6) for every speed whose valid pairs (vv5, every comparison in PAIRS="ref:cfg ...") are < 16.
source /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost6/cost6-E/env.sh
U=$1; TAG=$2; REPS=$3; SPS=($4); CF=($5); shift 5
O=$G/out/$TAG; mkdir -p $O
trap 'exit 130' INT TERM
until [ $(sysctl -n vm.loadavg | awk '{print int($2)}') -lt 30 ]; do sleep 60; done
lock "$LC" "cost $TAG lane ${LANE:-?}"; trap 'mine "$LC" && rm -rf "$LC"' EXIT; prog "took cost lock ($TAG, lane ${LANE:-?}, load $(load1))"
n=${#CF[@]}
one() { local r=$1 sp=$2 i c L a
  for i in $(seq 0 $((n-1))); do
    c=${CF[$(( (i + r) % n ))]}; L=${SC:-P25}-$sp-$c-$r
    for a in 1 2 3; do
      bash $G/bin/vrun.sh $U $O $L "$@"
      python3 -I -c "import sys; p=open('$O/runs.txt').read().split('\n'); l=[x for x in p if x.startswith('$L ')][-1].split(); sys.exit(0 if max(float(l[3]),float(l[5]))<30 else 1)" && break
      echo "$L retake $a" >> $O/retakes.txt
    done
  done; }
m=${#SPS[@]}
for r in $(seq ${R0:-1} $REPS); do
  for j in $(seq 0 $((m-1))); do one $r ${SPS[$(( (j + r) % m ))]} "$@"; done
  [ -f $G/stop.$TAG ] && { echo "stopped after rep $r" >> $O/retakes.txt; break; }
done
need() { local s p ref cfg k out=""
  for s in "${SPS[@]}"; do k=99
    for p in ${PAIRS:-}; do ref=${p%%:*}; cfg=${p##*:}
      c=$(python3 -I $G/bin/vv5.py $O $ref $cfg $s 2>/dev/null | grep -o "$s: [0-9]* pairs" | awk '{print $2}'); c=${c:-0}
      [ $c -lt $k ] && k=$c; done
    [ $k -lt 16 ] && out="$out $s"; done; echo $out; }
r=$REPS
while [ -n "${PAIRS:-}" ] && [ $r -lt $((REPS + ${TOPMAX:-6})) ] && [ ! -f $G/stop.$TAG ]; do
  NS=($(need)); [ ${#NS[@]} = 0 ] && break
  r=$((r+1)); echo "topup rep $r speeds ${NS[*]}" >> $O/retakes.txt
  for sp in "${NS[@]}"; do one $r $sp "$@"; done
done
prog "released cost lock ($TAG; reps $r; short: $(need))"
echo "PLANE $TAG DONE $(date +%T)"

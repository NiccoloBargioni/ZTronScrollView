#!/bin/bash
# cost4-E appear.sh <udid> <tag> <reps> [cfgs]: round 3's appear frame (busy meter from a 1 s white screen; S2APPEAR marks the first
# appearance), interleaved with rotated order; pull at 4 s (outside the 3 s meter). One app ($BX), configs by flags:
# off | offK | C3 | C3E (C3 + E4 tokens) | C3EL (C3E + LateProbe). Cost lock for this batch, load < 30 (retake up to 3x).
source /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost4/cost4-E/env.sh
U=$1; TAG=$2; R=$3; CF=(${4:-off offK C3 C3E C3EL}); O=$G/out/$TAG; mkdir -p $O
lock "$LC" "appear $TAG lane ${LANE:-?}"; prog "took cost lock ($TAG, load $(load1))"
trap 'rm -rf "$LC"' EXIT; trap 'exit 130' INT TERM   # cost4-E: only after the lock is ours (a waiting script killed must not remove the holder's lock)
E=(-ZTronScreenDelay 1 -ZTronS2MeterEarly 3 -ZTronSpikePullDelay 4)
SA=(seamlab "${COM[@]}" -ZTronVerifyPara 1 -ZTronSpikePull 360)
TOK=${E4TOK:-fast,restskip,tickcache,bridgewarm,privwarm}
K3=("${ALL[@]}" "${KF[@]}" "${P2[@]}" "${E3[@]}")
n=${#CF[@]}
for r in $(seq ${R0:-1} $R); do
  for i in $(seq 0 $((n-1))); do
    c=${CF[$(( (i + r) % n ))]}
    case $c in
      off) A=() ;; offK) A=("${KF[@]}") ;; C3) A=("${K3[@]}") ;;
      C3E) A=("${K3[@]}" -ZTronE4 $TOK) ;; C3EL) A=("${K3[@]}" -ZTronE4 $TOK -ZTronE4LateProbe ${E4LP:-0.1}) ;;
    esac
    for a in 1 2 3; do
      WAIT=4.5 bash $G/bin/costrun.sh $U $O AP-$c-$r ${APP:-$BX} "${SA[@]}" "${E[@]}" "${A[@]}"
      python3 -I -c "import sys; l=[x for x in open('$O/runs.txt') if x.startswith('AP-$c-$r ')][-1].split(); sys.exit(0 if max(float(l[3]),float(l[5]))<30 else 1)" && break
      echo "AP-$c-$r retake $a" >> $O/retakes.txt
    done
  done
done
prog "released cost lock ($TAG)"; echo "APPEAR $TAG DONE"

#!/bin/bash
# cost5-E (from cost3-V reg.sh) regression rows on the cut build: reg.sh <udid> <tag> [extra launch args, e.g. -ZTronForceAllFallbacks]
# C = combined app + ALL + KF + P2; K = base app (cost-K) + ALL + KF; off = combined app, no engine flags (plain engine-off)
# a1: 12 held sizes C vs K (0 px) + checker (fast / normal P15 / normal P25 x2) on C
# a2: groups A-E after a 120 pt pull + release, and at rest: off vs C (0 px)
# a4: counters rest / h60 / pull / fast / endhold, off and C (1/1/1)
# a5: groups B, C at 60 / 120 pt holds, 4 launches of C (one look) + K x2 (two-look reference)
# a6: field / uilabel / uidraw at 60 / 120 pt: C vs K (0 px) with the checker
# a7: rows at a 120 pt hold with field + label (tick, appear, width, rotate, dark, canvastick): C x1, checker incl. platform + RB
# a8: GapA log over pulls and a hold (C)
# steps: cost2-P's out-of-cycle steps harness (field + label, 60 / 120 Hz): C and K, checker
source /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost6/cost6-E/env.sh
U=$1; TAG=$2; shift 2; X=("$@")   # every shot passes the bundle id: ${BX:?} (one app, configs by flags)
O=$G/out/reg-$TAG; mkdir -p $O/a1 $O/a2 $O/a4 $O/a5 $O/a6 $O/a7 $O/a8 $O/st
S=$G/bin/shot.sh
C=("${COM[@]}" "${X[@]}")
KK=("${ALL[@]}" "${KF[@]}" "${P2[@]}" "${E3[@]}"); CF=("${KK[@]}" -ZTronE4 "${E4TOK:?set E4TOK}" ${E4X:-})   # cost4-E: C = C3 + E4 tokens (candidate), K = C3 (same app)
SECS=${SECS:-a1 a2 a4 a6 a8 a7 a5 st}
grp() { case $1 in A) echo field,toggle,material,symbol,button ;; B) echo blend,gradient,shadow,image,shape,dgtext ;;
                    C) echo uilabel,uidraw,canvas,uiimage,swimage ;; D) echo mtk,matover,field ;; E) echo rot,scaled ;; esac; }
for sec in $SECS; do case $sec in
a1h)
  for s in 1.04 1.08 1.12 1.16 1.20 1.24 1.28 1.32 1.36 1.40 1.44 1.48; do
    h=$(python3 -c "print(round(240*($s-1), 4))")
    $S $U ${BX:?} $O/a1 C-$s 6 "${C[@]}" "${HOLD[@]}" -ZTronSeamHoldHeight $h "${CF[@]}"
    $S $U ${BX:?} $O/a1 K-$s 6 "${C[@]}" "${HOLD[@]}" -ZTronSeamHoldHeight $h "${KK[@]}"
  done ;;
a1)
  for s in 1.04 1.08 1.12 1.16 1.20 1.24 1.28 1.32 1.36 1.40 1.44 1.48; do
    h=$(python3 -c "print(round(240*($s-1), 4))")
    $S $U ${BX:?} $O/a1 C-$s 6 "${C[@]}" "${HOLD[@]}" -ZTronSeamHoldHeight $h "${CF[@]}"
    $S $U ${BX:?} $O/a1 K-$s 6 "${C[@]}" "${HOLD[@]}" -ZTronSeamHoldHeight $h "${KK[@]}"
  done
  for r in 1 2; do
    $S $U ${BX:?} $O/a1 vf-fast-C-$r 5 "${C[@]}" -ZTronSpikePull 120 -ZTronSpikePullDur 0.3 -ZTronSpikePullHold 0.6 "${CF[@]}" -ZTronVerifyFrames 0.5,3.5
    $S $U ${BX:?} $O/a1 vf-norm-C-$r 6 "${C[@]}" -ZTronSpikePull 120 -ZTronSpikePullDur 1 -ZTronSpikePullHold 0.6 "${CF[@]}" -ZTronVerifyFrames 0.5,4.5
    $S $U ${BX:?} $O/a1 vf-norm25-C-$r 6 "${C[@]}" -ZTronSpikePull 360 -ZTronSpikePullDur 1 -ZTronSpikePullHold 0.6 "${CF[@]}" -ZTronVerifyFrames 0.5,4.5
  done ;;
a2)
  for g in A B C D E; do
    XA=(-ZTronSpikeBackdrop 1 -ZTronSeamHeaderExtra $(grp $g))
    $S $U ${BX:?} $O/a2 x$g-off-after 8 "${C[@]}" "${XA[@]}" -ZTronSpikePull 120
    $S $U ${BX:?} $O/a2 x$g-C-after 8 "${C[@]}" "${XA[@]}" -ZTronSpikePull 120 "${CF[@]}"
    $S $U ${BX:?} $O/a2 x$g-C-rest 5 "${C[@]}" "${XA[@]}" "${CF[@]}"
  done ;;
a4)
  export SHOT_TAIL=2.5
  CC=("${C[@]}" -ZTronSeamHeaderExtra field,toggle,button)
  for c in off C; do
    F=(); [ $c = C ] && F=("${CF[@]}")
    $S $U ${BX:?} $O/a4 rest-$c 5 "${CC[@]}" "${F[@]}" -ZTronSpikeCounters 2,5
    $S $U ${BX:?} $O/a4 h60-$c 6 "${CC[@]}" "${HOLD[@]}" -ZTronSeamHoldHeight 60 "${F[@]}" -ZTronSpikeCounters 3,6
    $S $U ${BX:?} $O/a4 pull-$c 7 "${CC[@]}" -ZTronSpikePull 120 "${F[@]}" -ZTronSpikeCounters 0.8,2.5,7
    $S $U ${BX:?} $O/a4 fast-$c 6 "${CC[@]}" -ZTronSpikePull 120 -ZTronSpikePullDur 0.3 -ZTronSpikePullHold 0.6 "${F[@]}" -ZTronSpikeCounters 0.8,6
    $S $U ${BX:?} $O/a4 endhold-$c 9 "${CC[@]}" "${HOLD[@]}" -ZTronSeamHoldHeight 120 -ZTronSeamHoldEnd 2 "${F[@]}" -ZTronSpikeCounters 1.5,9
  done
  unset SHOT_TAIL ;;
a5)
  for r in 1 2 3 4; do for g in B C; do for h in 60 120; do
    $S $U ${BX:?} $O/a5 $g-h$h-C-$r 6 "${C[@]}" -ZTronSeamHeaderExtra $(grp $g) "${HOLD[@]}" -ZTronSeamHoldHeight $h "${CF[@]}"
    [ $r -le 2 ] && $S $U ${BX:?} $O/a5 $g-h$h-K-$r 6 "${C[@]}" -ZTronSeamHeaderExtra $(grp $g) "${HOLD[@]}" -ZTronSeamHoldHeight $h "${KK[@]}"
  done; done; done ;;
a6)
  for e in field uilabel uidraw; do
    for h in 60 120; do
      $S $U ${BX:?} $O/a6 pv-$e-h$h-K 6 "${C[@]}" -ZTronSeamHeaderExtra $e "${HOLD[@]}" -ZTronSeamHoldHeight $h "${KK[@]}"
      $S $U ${BX:?} $O/a6 pv-$e-h$h-C 6 "${C[@]}" -ZTronSeamHeaderExtra $e "${HOLD[@]}" -ZTronSeamHoldHeight $h "${CF[@]}" -ZTronVerifyFrames 4,1
    done
  done ;;
a7)
  H=("${C[@]}" "${HOLD[@]}" -ZTronSeamHoldHeight 120 -ZTronVerifyFrames 0.5,7.5)
  $S $U ${BX:?} $O/a7 tick-C 8.5 "${H[@]}" -ZTronSeamHeaderExtra field,uilabel -ZTronSpikeTextTick 1 "${CF[@]}"
  $S $U ${BX:?} $O/a7 appear-C 8.5 "${H[@]}" -ZTronSeamHeaderExtra field,uilabel -ZTronSpikeTextAppear 1 "${CF[@]}"
  $S $U ${BX:?} $O/a7 width-C 8.5 "${H[@]}" -ZTronSeamHeaderExtra field,uilabel -ZTronSpikeAutoWidth 2 "${CF[@]}"
  $S $U ${BX:?} $O/a7 rotate-C 8.5 "${H[@]}" -ZTronSeamHeaderExtra field,uilabel -ZTronSpikeRotate 2 "${CF[@]}"
  SHOT_PRE='( sleep 0; xcrun simctl ui '$U' appearance dark; sleep 3; xcrun simctl ui '$U' appearance light ) &' SHOT_PRE_AT=3 \
    $S $U ${BX:?} $O/a7 dark-C 8.5 "${H[@]}" -ZTronSeamHeaderExtra field,uilabel "${CF[@]}"
  xcrun simctl ui $U appearance light
  $S $U ${BX:?} $O/a7 ctick-C 8.5 "${H[@]}" -ZTronSeamHeaderExtra field,uilabel,canvastick "${CF[@]}" ;;
a8)
  $S $U ${BX:?} $O/a8 pull-C 7 "${C[@]}" -ZTronSeamHeaderExtra field,toggle,button -ZTronSpikePull 120 "${CF[@]}" -ZTronGapALog 1 -ZTronGapASummary 5.5
  $S $U ${BX:?} $O/a8 h120-C 6 "${C[@]}" "${HOLD[@]}" -ZTronSeamHoldHeight 120 "${CF[@]}" -ZTronGapALog 1 -ZTronGapASummary 5.5
  $S $U ${BX:?} $O/a8 pull25-C 7 "${C[@]}" -ZTronSpikePull 360 "${CF[@]}" -ZTronGapALog 1 -ZTronGapASummary 5.5 ;;
st)
  for st in 15,12,0.0167 15,12,0.0083; do
    $S $U ${BX:?} $O/st C-$st 6 "${C[@]}" -ZTronSeamHeaderExtra field,uilabel "${CF[@]}" -ZTronVerifyFrames 1,4.5 -ZTronP2Steps $st
    $S $U ${BX:?} $O/st Clog-$st 6 "${C[@]}" -ZTronSeamHeaderExtra field,uilabel "${CF[@]}" -ZTronVerifyFrames 1,4.5 -ZTronP2Steps $st -ZTronP2Log 1
  done ;;
esac; done
echo "REG $TAG DONE $(date +%T)"

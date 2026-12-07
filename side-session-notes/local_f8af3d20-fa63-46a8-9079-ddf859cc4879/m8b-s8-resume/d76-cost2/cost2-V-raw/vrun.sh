#!/bin/bash
# cost2-V vrun.sh <udid> <outdir> <label> [extra]: label <scen>-<sp>-<cfg>-<rep>; sp n (1 s pull at 1 s) | f (0.3 s at 1 s) | L (1 s pull at 4 s) | M (0.3 s at 4 s)
# cfg: NT (costnative both texts), N (native paragraph in the seam lab), off (combined app, engine absent, no flags),
#      K (base app = cost-K, ALL+KF), C (combined app, ALL+KF+P2), CnoP (combined, ALL+KF), offK (base app, no flags)
source /private/tmp/claude-501/-Users-admin-Documents-ZTronScrollView--claude-worktrees-keen-lichterman-cfa1e6/d65ceda0-af75-476a-a14f-6da695c85c10/scratchpad/s8/d76-cost2/cost2-V/env.sh
U=$1; O=$2; L=$3; shift 3; X=("$@")
IFS=- read -r sc sp cfg rep <<<"$L"
case $sp in n|L) PA=(-ZTronSpikePullDur 1 -ZTronSpikePullHold 1); W=3.4 ;; *) PA=(-ZTronSpikePullDur 0.3 -ZTronSpikePullHold 1); W=2.0 ;; esac
T0=0.9; WT_=6.5
case $sp in L|M) PA+=(-ZTronSpikePullDelay 4); T0=3.6; WT_=9.5 ;; esac   # cost2-V: T0 3.9 (cost-V) started the meter 18-43 ms AFTER a 4 s pull (its first frames unmeasured)
BW=(-ZTronGapCBusy $T0,$W)
s=${sc#P}; [ "$sc" = "$s" ] && s=25
sc2=$(python3 -c "print(1.5 if '$s'=='15' else 2.5)"); pull=$([ $s = 15 ] && echo 120 || echo 360)
bid=$B
case $cfg in
  NT) A=(costnative -CKNS $sc2 -CKNWhat all "${PA[@]}") ;;
  N) A=(seamlab "${COM[@]}" -ZTronGapCNativePara $sc2 "${PA[@]}" "${X[@]}") ;;
  off) A=(seamlab "${COM[@]}" -ZTronVerifyPara 1 -ZTronSpikePull $pull "${PA[@]}" "${X[@]}") ;;
  offK) bid=$BK; A=(seamlab "${COM[@]}" -ZTronVerifyPara 1 -ZTronSpikePull $pull "${PA[@]}" "${X[@]}") ;;
  K) bid=$BK; A=(seamlab "${COM[@]}" -ZTronVerifyPara 1 -ZTronSpikePull $pull "${PA[@]}" "${ALL[@]}" "${KF[@]}" "${X[@]}") ;;
  C) A=(seamlab "${COM[@]}" -ZTronVerifyPara 1 -ZTronSpikePull $pull "${PA[@]}" "${ALL[@]}" "${KF[@]}" "${P2[@]}" "${X[@]}") ;;
  CnoP) A=(seamlab "${COM[@]}" -ZTronVerifyPara 1 -ZTronSpikePull $pull "${PA[@]}" "${ALL[@]}" "${KF[@]}" "${X[@]}") ;;
esac
WAIT=$WT_ bash $G/bin/costrun.sh $U $O $L $bid "${A[@]}" "${BW[@]}"
